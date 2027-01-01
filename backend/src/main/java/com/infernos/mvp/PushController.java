package com.infernos.mvp;
import java.net.URI;
import java.util.*;
import java.util.concurrent.*;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.web.bind.annotation.*;
import org.springframework.web.server.ResponseStatusException;
import org.springframework.http.HttpStatus;
import org.bouncycastle.jce.provider.BouncyCastleProvider;
import nl.martijndwars.webpush.*;
import jakarta.annotation.PreDestroy;
@RestController @RequestMapping("/api") public class PushController {
    private final JdbcTemplate db;
    private final String pub,priv,subject;
    private final ThreadPoolExecutor executor=new ThreadPoolExecutor(
        1,
        1,
        0,
        TimeUnit.SECONDS,
        new ArrayBlockingQueue<>(10),
        new ThreadPoolExecutor.DiscardPolicy()
    );
    public PushController(
        JdbcTemplate db,
        @Value("${VAPID_PUBLIC_KEY:}") String pub,
        @Value("${VAPID_PRIVATE_KEY:}") String priv,
        @Value("${VAPID_SUBJECT:mailto:admin@example.com}") String subject
    ){
        this.db=db;
        this.pub=pub;
        this.priv=priv;
        this.subject=subject;
        java.security.Security.addProvider(new BouncyCastleProvider());
    }
    @PreDestroy void close(){
        executor.shutdownNow();
    }
    boolean enabled(){
        return !pub.isBlank()&&!priv.isBlank();
    }
    record Subscription(String endpoint,Map<String,String> keys){}
    // Restrict outbound delivery to known browser push providers; no arbitrary URLs.
    static boolean allowed(String endpoint){
        try{
            URI u=URI.create(endpoint);
            String h=u.getHost();
            return endpoint.length()<=2048&&"https".equals(u.getScheme())&&u.getUserInfo()==null&&u.getPort(
            )==-1&&u.getFragment()==null&&h!=null&&(
                h.equals("fcm.googleapis.com")||h.equals("updates.push.services.mozilla.com")||h.equals(
                    "web.push.apple.com"
                )||h.endsWith(".push.apple.com")||h.endsWith(".notify.windows.com")
            );
        }catch(Exception e){
            return false;
        }
    }
    @GetMapping("/push/key") Map<String,String> key(){
        return Map.of("publicKey",enabled()?pub:"");
    }
    @PostMapping("/push/subscribe") synchronized Map<String,Boolean> subscribe(
        @RequestBody Subscription s
    ){
        if(!enabled())throw new ResponseStatusException(
            HttpStatus.SERVICE_UNAVAILABLE,
            "Notifications not configured"
        );
        if(s==null||!allowed(s.endpoint())||s.keys()==null)throw MvpController.bad(
            "Invalid subscription"
        );
        String p=s.keys().get("p256dh"),a=s.keys().get("auth");
        try{
            if(
                Base64.getUrlDecoder().decode(p).length!=65||Base64.getUrlDecoder().decode(a).length!=16
            )throw new IllegalArgumentException();
        }catch(Exception e){
            throw MvpController.bad("Invalid push keys");
        }
        if(
            db.update(
                "UPDATE push_subscriptions SET p256dh=?,auth=? WHERE endpoint=?",
                p,
                a,
                s.endpoint()
            )==0
        ){
            if(db.queryForObject("SELECT COUNT(*) FROM push_subscriptions",Integer.class)>=200)throw new ResponseStatusException(
                HttpStatus.TOO_MANY_REQUESTS,
                "Subscription limit reached"
            );
            db.update("INSERT INTO push_subscriptions VALUES(?,?,?)",s.endpoint(),p,a);
        }
        return Map.of("ok",true);
    }
    @PostMapping("/push/unsubscribe") Map<String,Boolean> unsubscribe(
        @RequestBody Map<String,
        String> s
    ){
        db.update("DELETE FROM push_subscriptions WHERE endpoint=?",s.get("endpoint"));
        return Map.of("ok",true);
    }
    @PostMapping("/admin/push/test") Map<String,Boolean> test(){
        if(!enabled())throw new ResponseStatusException(
            HttpStatus.SERVICE_UNAVAILABLE,
            "Notifications not configured"
        );
        broadcastLater();
        return Map.of("queued",true);
    }
    void broadcastLater(){
        if(enabled())executor.execute(
            ()->{
                try{
                    var service=new PushService(pub,priv,subject);
                    for(var row:db.queryForList("SELECT * FROM push_subscriptions")){
                        String endpoint=(String)row.get("endpoint");
                        if(!allowed(endpoint))continue;
                        try{
                            var n=new Notification(
                                endpoint,
                                (String)row.get("p256dh"),
                                (String)row.get("auth"),
                                "Infernos rankings updated. Open the app for the latest leaderboard."
                            );
                            var future=service.sendAsync(n,Encoding.AES128GCM);
                            int status=future.get(10,TimeUnit.SECONDS).getStatusLine().getStatusCode(
                            );
                            if(status==404||status==410)db.update(
                                "DELETE FROM push_subscriptions WHERE endpoint=?",
                                endpoint
                            );
                        }catch(Exception e){
                            org.slf4j.LoggerFactory.getLogger(getClass()).warn(
                                "Push delivery failed: {}",
                                e.getClass().getSimpleName()
                            );
                        }
                    }
                }catch(Exception e){
                    org.slf4j.LoggerFactory.getLogger(getClass()).warn(
                        "Push setup failed: {}",
                        e.getClass().getSimpleName()
                    );
                }
            }
        );
    }
}
