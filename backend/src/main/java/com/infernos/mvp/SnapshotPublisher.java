package com.infernos.mvp;
import com.fasterxml.jackson.databind.ObjectMapper;
import jakarta.annotation.PreDestroy;
import java.net.URI;
import java.net.http.HttpClient;
import java.net.http.HttpRequest;
import java.net.http.HttpResponse;
import java.time.Duration;
import java.util.Map;
import java.util.concurrent.ExecutorService;
import java.util.concurrent.Executors;
import java.util.concurrent.RejectedExecutionException;
import java.util.concurrent.TimeUnit;
import java.util.concurrent.atomic.AtomicBoolean;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.beans.factory.ObjectProvider;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.stereotype.Service;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.ExceptionHandler;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.RestController;
import org.springframework.web.server.ResponseStatusException;
import org.springframework.http.HttpStatus;
/** Publishes only the already-public rankings and match history. Neon remains authoritative. */
@Service public class SnapshotPublisher {
    private static final Logger log = LoggerFactory.getLogger(SnapshotPublisher.class);
    private static final int MAX_BYTES = 5 * 1024 * 1024;
    private final ObjectProvider<MvpController> controller;
    private final ObjectMapper json;
    private final String url, secret;
    private final HttpClient client = HttpClient.newBuilder() .connectTimeout(Duration.ofSeconds(4)) .followRedirects(
        HttpClient.Redirect.NEVER
    ).build();
    private final ExecutorService executor = Executors.newSingleThreadExecutor();
    private final AtomicBoolean queued = new AtomicBoolean();
    private long lastAttemptNanos;
    public SnapshotPublisher(
        ObjectProvider<MvpController> controller,
        ObjectMapper json,
        @Value("${SNAPSHOT_WORKER_URL:}") String url,
        @Value("${SNAPSHOT_PUBLISH_SECRET:}") String secret
    ) {
        this.controller = controller;
        this.json = json;
        this.url = url.trim().replaceAll("/+$", "");
        this.secret = secret;
    }
    boolean enabled() {
        return !url.isBlank() && secret.length() >= 32;
    }
    /** Called after the database commits; never holds a database transaction while publishing. */
    void publishLater() {
        if (!enabled() || !queued.compareAndSet(false, true)) return;
        try {
            executor.execute(
                () -> {
                    queued.set(false);
                    try {
                        publishNow();
                    } catch (Exception e) {
                        log.warn(
                            "Public snapshot publish failed. Use Admin > Publish public rankings. ({})",
                            e.getClass().getSimpleName()
                        );
                    }
                }
            );
        } catch (RejectedExecutionException ignored) {
            queued.set(false);
        }
    }
    /** Serializes writes from automatic and manual publishing on the single Render instance. */
    synchronized void publishNow() {
        if (!enabled()) {
            throw new ResponseStatusException(
                HttpStatus.SERVICE_UNAVAILABLE,
                "Snapshot publishing not configured. Check both SNAPSHOT variables on Render."
            );
        } try {
            URI endpoint = URI.create(url + "/internal/publish");
            String host = endpoint.getHost();
            if (
                !"https".equals(endpoint.getScheme()) || host == null || !host.endsWith(
                    ".workers.dev"
                ) || endpoint.getUserInfo() != null || endpoint.getPort() != -1 || endpoint.getFragment(
                ) != null || endpoint.getQuery() != null || !"/internal/publish".equals(
                    endpoint.getPath()
                )
            ) {
                throw new IllegalArgumentException("Expected a workers.dev HTTPS base URL");
            }
            // KV permits one write per second to a key. Avoid overlapping writes.
            if (lastAttemptNanos != 0) {
                long wait = TimeUnit.MILLISECONDS.toNanos(1200) - (
                    System.nanoTime() - lastAttemptNanos
                );
                if (wait > 0) TimeUnit.NANOSECONDS.sleep(wait);
            }
            // The controller is obtained lazily, through the Spring transactional proxy.
            // Its REPEATABLE_READ snapshot finishes before the outbound request begins.
            byte[] body = json.writeValueAsBytes(controller.getObject().snapshot());
            if (body.length > MAX_BYTES) {
                throw new IllegalStateException("Public snapshot exceeds 5 MiB");
            }
            var request = HttpRequest.newBuilder(endpoint) .timeout(Duration.ofSeconds(10)) .header(
                "Content-Type",
                "application/json"
            ) .header("Authorization", "Bearer " + secret) .POST(
                HttpRequest.BodyPublishers.ofByteArray(body)
            ).build();
            try {
                var response = client.send(request, HttpResponse.BodyHandlers.discarding());
                if (response.statusCode() != 200) {
                    log.warn("Snapshot Worker returned HTTP {}", response.statusCode());
                    throw new IllegalStateException("Worker rejected snapshot");
                }
            } finally {
                lastAttemptNanos = System.nanoTime();
            }
            log.info("Public snapshot published successfully ({} bytes)", body.length);
        } catch (InterruptedException e) {
            Thread.currentThread().interrupt();
            throw unavailable();
        } catch (Exception e) {
            log.warn("Snapshot publishing error: {}", e.getClass().getSimpleName());
            throw unavailable();
        }
    }
    private ResponseStatusException unavailable() {
        return new ResponseStatusException(
            HttpStatus.SERVICE_UNAVAILABLE,
            "Public cache could not be published. Existing match data is safe; retry publishing."
        );
    }
    @PreDestroy void close() {
        executor.shutdownNow();
    }
}
/** Protected by the existing admin API Spring Security JWT rule. */
@RestController class SnapshotCacheController {
    private final SnapshotPublisher publisher;
    SnapshotCacheController(SnapshotPublisher publisher) {
        this.publisher = publisher;
    }
    @PostMapping("/api/admin/cache/publish") Map<String, Boolean> publish() {
        publisher.publishNow();
        return Map.of("published", true);
    }
    @ExceptionHandler(ResponseStatusException.class) ResponseEntity<Map<String, String>> error(
        ResponseStatusException e
    ) {
        return ResponseEntity.status(e.getStatusCode()).body(Map.of("message", e.getReason()));
    }
}
