package com.pizzapetes.backend.service;

import com.pizzapetes.backend.entity.ApiToken;
import com.pizzapetes.backend.entity.User;
import com.pizzapetes.backend.repository.ApiTokenRepository;
import java.nio.charset.StandardCharsets;
import java.security.MessageDigest;
import java.security.SecureRandom;
import java.time.Instant;
import java.time.temporal.ChronoUnit;
import java.util.Base64;
import java.util.HexFormat;
import java.util.Optional;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

@Service
public class TokenService {
    private final ApiTokenRepository tokens;
    private final SecureRandom random = new SecureRandom();

    public TokenService(ApiTokenRepository tokens) { this.tokens = tokens; }

    @Transactional
    public String issue(User user) {
        byte[] bytes = new byte[32];
        random.nextBytes(bytes);
        String raw = Base64.getUrlEncoder().withoutPadding().encodeToString(bytes);
        tokens.save(new ApiToken(hash(raw), user, Instant.now().plus(30, ChronoUnit.DAYS)));
        return raw;
    }

    @Transactional(readOnly = true)
    public Optional<User> findUser(String raw) {
        if (raw == null || raw.isBlank()) return Optional.empty();
        return tokens.findValidUser(hash(raw), Instant.now());
    }

    @Transactional
    public void revoke(String raw) { if (raw != null && !raw.isBlank()) tokens.deleteByTokenHash(hash(raw)); }

    private String hash(String raw) {
        try { return HexFormat.of().formatHex(MessageDigest.getInstance("SHA-256").digest(raw.getBytes(StandardCharsets.UTF_8))); }
        catch (Exception e) { throw new IllegalStateException("SHA-256 is unavailable", e); }
    }
}
