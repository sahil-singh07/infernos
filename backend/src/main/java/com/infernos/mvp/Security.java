
package com.infernos.mvp;

import java.nio.charset.StandardCharsets;
import java.time.Instant;
import java.util.List;

import javax.crypto.spec.SecretKeySpec;

import com.nimbusds.jose.jwk.source.ImmutableSecret;

import org.springframework.beans.factory.annotation.Value;
import org.springframework.context.annotation.*;
import org.springframework.http.HttpMethod;
import org.springframework.http.HttpStatus;
import org.springframework.security.config.annotation.web.builders.HttpSecurity;
import org.springframework.security.config.http.SessionCreationPolicy;
import org.springframework.security.oauth2.jwt.*;
import org.springframework.security.oauth2.jose.jws.MacAlgorithm;
import org.springframework.security.web.SecurityFilterChain;
import org.springframework.web.cors.*;
import org.springframework.security.crypto.bcrypt.BCryptPasswordEncoder;
import org.springframework.web.bind.annotation.*;
import org.springframework.web.server.ResponseStatusException;

@Configuration
class Security {

    @Bean
    SecretKeySpec key(
            @Value("${app.jwt-secret}") String s) {

        if (s.getBytes(StandardCharsets.UTF_8).length < 32) {
            throw new IllegalArgumentException(
                "JWT_SECRET must be at least 32 bytes"
            );
        }

        return new SecretKeySpec(
            s.getBytes(StandardCharsets.UTF_8),
            "HmacSHA256"
        );
    }

    @Bean
    JwtDecoder decoder(SecretKeySpec k) {
        return NimbusJwtDecoder
            .withSecretKey(k)
            .macAlgorithm(MacAlgorithm.HS256)
            .build();
    }

    @Bean
    JwtEncoder encoder(SecretKeySpec k) {
        return new NimbusJwtEncoder(
            new ImmutableSecret<>(k)
        );
    }

    @Bean
    CorsConfigurationSource cors(
            @Value("${app.allowed-origin}") String origin) {

        CorsConfiguration config =
            new CorsConfiguration();

        config.setAllowedOrigins(List.of(
            "https://infernos-mvp-arena.pages.dev",
            origin.trim().replaceAll("/+$", "")
        ));

        config.setAllowedMethods(List.of(
            "GET",
            "POST",
            "PUT",
            "DELETE",
            "OPTIONS",
            "HEAD"
        ));

        config.setAllowedHeaders(List.of("*"));

        config.setAllowCredentials(false);
        config.setMaxAge(3600L);

        UrlBasedCorsConfigurationSource source =
            new UrlBasedCorsConfigurationSource();

        source.registerCorsConfiguration("/**", config);

        return source;
    }

    @Bean
    SecurityFilterChain filter(
            HttpSecurity h,
            CorsConfigurationSource cors) throws Exception {

        return h
            .csrf(c -> c.disable())

            .cors(c -> c.configurationSource(cors))

            .sessionManagement(s ->
                s.sessionCreationPolicy(
                    SessionCreationPolicy.STATELESS
                )
            )

            .authorizeHttpRequests(a -> a

                .requestMatchers(
                    HttpMethod.OPTIONS, "/**"
                ).permitAll()

                .requestMatchers(
                    "/api/auth/login",
                    "/api/health"
                ).permitAll()

                .requestMatchers(
                    "/api/admin/**"
                ).authenticated()

                .requestMatchers(
                    HttpMethod.GET, "/api/**"
                ).permitAll()

                .requestMatchers(
                    "/api/**"
                ).authenticated()

                .anyRequest().denyAll()
            )

            .oauth2ResourceServer(o ->
                o.jwt(j -> {})
            )

            .build();
    }

} // End of Security class


@RestController
class Auth {

    private final JwtEncoder encoder;
    private final String user;
    private final String hash;

    private final BCryptPasswordEncoder bcrypt =
        new BCryptPasswordEncoder();

    Auth(
        JwtEncoder e,
        @Value("${app.admin-user}") String u,
        @Value("${app.admin-password}") String p
    ) {

        if (p.length() < 12 ||
            p.getBytes(StandardCharsets.UTF_8).length > 72) {

            throw new IllegalArgumentException(
                "ADMIN_PASSWORD must be 12-72 bytes"
            );
        }

        encoder = e;
        user = u;
        hash = bcrypt.encode(p);
    }

    record Login(String username, String password) {}

    record Token(String token) {}

    @PostMapping("/api/auth/login")
    Token login(@RequestBody Login l) {

        if (l.password() == null ||
            l.password().getBytes(StandardCharsets.UTF_8).length > 72 ||
            !bcrypt.matches(l.password(), hash) ||
            !user.equals(l.username())) {

            throw new ResponseStatusException(
                HttpStatus.UNAUTHORIZED,
                "Invalid credentials"
            );
        }

        var now = Instant.now();

        var claims = JwtClaimsSet.builder()
            .subject(user)
            .issuedAt(now)
            .expiresAt(now.plusSeconds(3600))
            .build();

        var header = JwsHeader
            .with(MacAlgorithm.HS256)
            .build();

        var token = encoder.encode(
            JwtEncoderParameters.from(header, claims)
        ).getTokenValue();

        return new Token(token);
    }
}
