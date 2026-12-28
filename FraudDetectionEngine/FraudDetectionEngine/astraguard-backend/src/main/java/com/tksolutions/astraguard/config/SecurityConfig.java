//package com.tksolutions.astraguard.config;
//
//import com.tksolutions.astraguard.utils.JwtUtil;
//import org.springframework.context.annotation.Bean;
//import org.springframework.context.annotation.Configuration;
//import org.springframework.security.config.annotation.web.builders.HttpSecurity;
//import org.springframework.security.web.SecurityFilterChain;
//import org.springframework.security.web.authentication.UsernamePasswordAuthenticationFilter;
//
//@Configuration
//public class SecurityConfig {
//
//    private final JwtUtil jwtUtil;
//
//    public SecurityConfig(JwtUtil jwtUtil) {
//        this.jwtUtil = jwtUtil;
//    }
//
//    @Bean
//    public SecurityFilterChain filterChain(HttpSecurity http) throws Exception {
//
//        http
//                .csrf(csrf -> csrf.disable())
//                .authorizeHttpRequests(auth -> auth
//                        // ✅ Public endpoints
//                        .requestMatchers(
//                                "/auth/login",
//                                "/auth/signup",
//
//                                // 🔥 ALLOW WEBSOCKET ENDPOINT
//                                "/ws-fraud-monitor/**"
//                        ).permitAll()
//
//                        // 🔒 Protected auth endpoint
//                        .requestMatchers("/auth/set-pin").authenticated()
//
//                        // 🔒 Everything else
//                        .anyRequest().authenticated()
//                )
//                .addFilterBefore(
//                        new JwtAuthenticationFilter(jwtUtil),
//                        UsernamePasswordAuthenticationFilter.class
//                )
//                .httpBasic(httpBasic -> httpBasic.disable())
//                .formLogin(form -> form.disable());
//
//        return http.build();
//    }
//
//}


package com.tksolutions.astraguard.config;

import com.tksolutions.astraguard.utils.JwtUtil;
import org.springframework.context.annotation.Bean;
import org.springframework.context.annotation.Configuration;
import org.springframework.security.config.annotation.web.builders.HttpSecurity;
import org.springframework.security.web.SecurityFilterChain;
import org.springframework.security.web.authentication.UsernamePasswordAuthenticationFilter;

import org.springframework.web.cors.CorsConfiguration;
import org.springframework.web.cors.UrlBasedCorsConfigurationSource;
import org.springframework.web.cors.CorsConfigurationSource;

import java.util.List;

@Configuration
public class SecurityConfig {

    private final JwtUtil jwtUtil;

    public SecurityConfig(JwtUtil jwtUtil) {
        this.jwtUtil = jwtUtil;
    }

    // 🔥 CORS CONFIGURATION (VERY IMPORTANT)
    @Bean
    public CorsConfigurationSource corsConfigurationSource() {

        CorsConfiguration configuration = new CorsConfiguration();

        configuration.setAllowedOrigins(List.of("http://localhost:5173"));
        configuration.setAllowedMethods(List.of("GET", "POST", "PUT", "DELETE", "OPTIONS"));
        configuration.setAllowedHeaders(List.of("*"));
        configuration.setAllowCredentials(true);

        UrlBasedCorsConfigurationSource source = new UrlBasedCorsConfigurationSource();
        source.registerCorsConfiguration("/**", configuration);

        return source;
    }

    @Bean
    public SecurityFilterChain filterChain(HttpSecurity http) throws Exception {

        http
                // 🔥 Enable CORS
                .cors(cors -> cors.configurationSource(corsConfigurationSource()))

                // Disable CSRF for APIs
                .csrf(csrf -> csrf.disable())

                .authorizeHttpRequests(auth -> auth
                        // ✅ Public endpoints
                        .requestMatchers(
                                "/auth/login",
                                "/auth/signup",

                                // 🔥 Dashboard APIs
                                "/transactions/dashboard/**",
                                "/transactions/review/**",
                                "/transactions/fraud-entry/**",

                                // 🔥 WebSocket endpoint
                                "/ws-fraud-monitor/**",
                                "/ml/transactions/**"
                        ).permitAll()

                        // 🔒 Protected endpoint
                        .requestMatchers("/auth/set-pin").authenticated()

                        // 🔒 Everything else requires auth
                        .anyRequest().authenticated()
                )

                // 🔐 JWT Filter
                .addFilterBefore(
                        new JwtAuthenticationFilter(jwtUtil),
                        UsernamePasswordAuthenticationFilter.class
                )

                .httpBasic(httpBasic -> httpBasic.disable())
                .formLogin(form -> form.disable());

        return http.build();
    }
}
