package com.pizzapetes.backend.entity;

import jakarta.persistence.*;
import java.time.Instant;

@Entity
@Table(name = "api_tokens", indexes = @Index(name = "idx_api_token_hash", columnList = "token_hash", unique = true))
public class ApiToken {
    @Id @GeneratedValue(strategy = GenerationType.IDENTITY)
    private Long id;
    @Column(name = "token_hash", nullable = false, unique = true, length = 64)
    private String tokenHash;
    @ManyToOne(fetch = FetchType.LAZY, optional = false)
    @JoinColumn(name = "user_id", nullable = false)
    private User user;
    @Column(name = "expires_at", nullable = false)
    private Instant expiresAt;

    protected ApiToken() {}
    public ApiToken(String tokenHash, User user, Instant expiresAt) {
        this.tokenHash = tokenHash; this.user = user; this.expiresAt = expiresAt;
    }
    public Long getId() { return id; }
    public String getTokenHash() { return tokenHash; }
    public User getUser() { return user; }
    public Instant getExpiresAt() { return expiresAt; }
}
