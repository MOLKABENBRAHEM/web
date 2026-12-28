
package com.pizzapetes.backend.entity;

import jakarta.persistence.*;
import java.time.Instant;

@Entity
@Table(name = "loyalty_accounts")
public class LoyaltyAccount {

    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    private Long id;

    @OneToOne(fetch = FetchType.LAZY)
    @JoinColumn(name = "user_id", nullable = false, unique = true)
    private User user;

    @Column(nullable = false)
    private Integer pointsBalance = 0;

    @Column(nullable = false)
    private Integer lifetimePoints = 0;

    @Column(nullable = false)
    private Instant createdAt;

    @Column(nullable = false)
    private Instant updatedAt;

    protected LoyaltyAccount() {}

    public LoyaltyAccount(User user) {
        this.user = user;
        this.pointsBalance = 0;
        this.lifetimePoints = 0;
    }

    @PrePersist
    protected void onCreate() {
        Instant now = Instant.now();
        createdAt = now;
        updatedAt = now;
    }

    @PreUpdate
    protected void onUpdate() {
        updatedAt = Instant.now();
    }

    public Long getId() {
        return id;
    }

    public User getUser() {
        return user;
    }

    public Integer getPointsBalance() {
        return pointsBalance;
    }

    public Integer getLifetimePoints() {
        return lifetimePoints;
    }

    public Instant getCreatedAt() {
        return createdAt;
    }

    public Instant getUpdatedAt() {
        return updatedAt;
    }

    public void addPoints(int points) {
        if (points <= 0) return;
        pointsBalance += points;
        lifetimePoints += points;
    }

    public void redeemPoints(int points) {
        if (points <= 0 || points > pointsBalance) {
            throw new IllegalArgumentException("Insufficient loyalty points.");
        }
        pointsBalance -= points;
    }
}
