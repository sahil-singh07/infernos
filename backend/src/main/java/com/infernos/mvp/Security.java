package com.infernos.mvp;
import java.nio.charset.StandardCharsets;
import java.time.Instant;
import java.util.List;
import javax.crypto.spec.SecretKeySpec;
import com.nimbusds.jose.jwk.source.ImmutableSecret;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.context.annotation.*;
import org.springframework.security.config.annotation.web.builders.HttpSecurity;
import org.springframework.security.config.http.SessionCreationPolicy;
import org.springframework.security.oauth2.jwt.*;
import org.springframework.security.oauth2.jose.jws.MacAlgorithm;
import org.springframework.security.web.SecurityFilterChain;
import org.springframework.web.cors.*;
import org.springframework.security.crypto.bcrypt.BCryptPasswordEncoder;
import org.springframework.web.bind.annotation.*;
import org.springframework.web.server.ResponseStatusException;
import org.springframework.http.HttpStatus;
@Configuration class Security {
    @Bean SecretKeySpec key(@Value("${app.jwt-secret}") String s){
        if(s.getBytes(StandardCharsets.UTF_8).length<32) throw new IllegalArgumentException(
            "JWT_SECRET must be at least 32 bytes"
        );
        return new SecretKeySpec(s.getBytes(StandardCharsets.UTF_8),"HmacSHA256");
    } @Bean JwtDecoder decoder(SecretKeySpec k){
        return NimbusJwtDecoder.withSecretKey(k).macAlgorithm(MacAlgorithm.HS256).build();
    } @Bean JwtEncoder encoder(SecretKeySpec k){
        return new NimbusJwtEncoder(new ImmutableSecret<>(k));
    } @Bean CorsConfigurationSource cors(@Value("${app.allowed-origin}") String origin){
        var c=new CorsConfiguration();
        c.setAllowedOrigins(
            List.of("https://infernos-mvp-arena.pages.dev",origin.trim().replaceAll("/+$", ""))
        );
        c.setAllowedMethods(List.of("GET","POST","PUT","DELETE","OPTIONS"));
        c.setAllowedHeaders(List.of("Authorization","Content-Type"));
        var s=new UrlBasedCorsConfigurationSource();
        s.registerCorsConfiguration("/**",c);
        return s;
    } @Bean SecurityFilterChain filter(
        HttpSecurity h,
        @org.springframework.beans.factory.annotation.Qualifier("cors") CorsConfigurationSource source
    ) throws Exception {
        return h.csrf(c->c.disable()).cors(c->c.configurationSource(source)).sessionManagement(
            s->s.sessionCreationPolicy(SessionCreationPolicy.STATELESS)
        ).authorizeHttpRequests(
            a->a.requestMatchers(org.springframework.http.HttpMethod.OPTIONS,"/**").permitAll().requestMatchers(
                org.springframework.http.HttpMethod.POST,
                "/api/push/subscribe",
                "/api/push/unsubscribe"
            ).permitAll().requestMatchers("/api/auth/login","/api/health").permitAll().requestMatchers(
                "/api/admin/**"
            ).authenticated().requestMatchers(org.springframework.http.HttpMethod.GET,"/api/**").permitAll(
            ).anyRequest().denyAll()
        ).oauth2ResourceServer(o->o.jwt(j->{})).build();
    }
}
@RestController class Auth {
    private final JwtEncoder encoder;
    private final String user,hash;
    private final BCryptPasswordEncoder bcrypt=new BCryptPasswordEncoder();
    Auth(JwtEncoder e,@Value("${app.admin-user}") String u,@Value("${app.admin-password}") String p){
        if(p.length()<12 || p.getBytes(StandardCharsets.UTF_8).length>72)throw new IllegalArgumentException(
            "ADMIN_PASSWORD must be 12–72 bytes"
        );
        encoder=e;
        user=u;
        hash=bcrypt.encode(p);
    }
    record Login(String username,String password){}
    record Token(String token){}
    @PostMapping("/api/auth/login") Token login(@RequestBody Login l){
        if(
            l.password()==null||l.password().getBytes(StandardCharsets.UTF_8).length>72||!bcrypt.matches(
                l.password(),
                hash
            )||!user.equals(l.username())
        )throw new ResponseStatusException(HttpStatus.UNAUTHORIZED,"Invalid credentials");
        var now=Instant.now();
        return new Token(
            encoder.encode(
                JwtEncoderParameters.from(
                    JwsHeader.with(MacAlgorithm.HS256).build(),
                    JwtClaimsSet.builder().subject(user).issuedAt(now).expiresAt(
                        now.plusSeconds(3600)
                    ).build()
                )
            ).getTokenValue()
        );
    }
}
