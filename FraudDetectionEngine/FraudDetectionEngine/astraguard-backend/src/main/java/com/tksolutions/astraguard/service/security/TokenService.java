package com.tksolutions.astraguard.service.security;

import org.springframework.stereotype.Service;

@Service
public class TokenService {

    private static final String PREFIX = "TKN_USER_";

    public String extractSenderId(String token) {

        if (!token.startsWith(PREFIX)) {
            throw new RuntimeException("Invalid sender token");
        }

        return token.replace(PREFIX, "");
    }
}