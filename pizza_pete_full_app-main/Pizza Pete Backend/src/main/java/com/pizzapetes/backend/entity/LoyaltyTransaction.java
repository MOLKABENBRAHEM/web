
package com.pizzapetes.backend.entity;

import jakarta.persistence.*;
import java.time.Instant;

@Entity
@Table(
    name = "loyalty_transactions",
    uniqueConstraints = {
        @UniqueConstraint(
            name = "uk_loyalty_order_type",
            columnNames = {"order_id", "type"}
        )
    }
)
public class LoyaltyTransaction {

    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    private Long id;

    @ManyToOne(fetch = FetchType.LAZY)
    @JoinColumn(name = "user_id", nullable = false)
    private User user;

    @Column(name = "order_id")
    private Long orderId;

    @Column(nullable = false, length = 20)
    private String type;

    @Column(nullable = false)
    private Integer points;

    @Column(length = 250)
    private String description;

    @Column(nullable = false)
    private Instant createdAt;

    protected LoyaltyTransaction() {}

    public LoyaltyTransaction(
        User user,
        Long orderId,
        String type,
        Integer points,
        String description
    ) {
        this.user = user;
        this.orderId = orderId;
        this.type = type;
        this.points = points;
        this.description = description;
    }

    @PrePersist
    protected void onCreate() {
        createdAt = Instant.now();
    }

    public Long getId() {
        return id;
    }

    public User getUser() {
        return user;
    }

    public Long getOrderId() {
        return orderId;
    }

    public String getType() {
        return type;
    }

    public Integer getPoints() {
        return points;
    }

    public String getDescription() {
        return description;
    }

    public Instant getCreatedAt() {
        return createdAt;
    }
}
