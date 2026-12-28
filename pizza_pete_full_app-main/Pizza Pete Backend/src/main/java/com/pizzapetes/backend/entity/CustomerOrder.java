package com.pizzapetes.backend.entity;

import jakarta.persistence.*;
import java.math.BigDecimal;
import java.time.Instant;
import java.util.ArrayList;
import java.util.List;

@Entity
@Table(name = "customer_orders", indexes = {
    @Index(name = "idx_orders_created_at", columnList = "created_at"),
    @Index(name = "idx_orders_status", columnList = "status")
})
public class CustomerOrder {
    @Id @GeneratedValue(strategy = GenerationType.IDENTITY)
    private Long id;
    @ManyToOne(fetch = FetchType.LAZY, optional = false)
    @JoinColumn(name = "user_id", nullable = false)
    private User user;
    @ManyToOne(fetch = FetchType.LAZY)
    @JoinColumn(name = "driver_id")
    private User driver;
    @Column(nullable = false, length = 32) private String status = "PENDING";
    @Column(name = "total_price", nullable = false, precision = 10, scale = 2) private BigDecimal totalPrice = BigDecimal.ZERO;
    @Column(name = "delivery_address", nullable = false, length = 240) private String deliveryAddress;
    @Column(name = "delivery_phone", nullable = false, length = 32) private String deliveryPhone;
    @Column(name = "delivery_instructions", length = 500) private String deliveryInstructions;
    @Column(name = "created_at", nullable = false) private Instant createdAt;
    @Column(name = "updated_at", nullable = false) private Instant updatedAt;
    @OneToMany(mappedBy = "order", cascade = CascadeType.ALL, orphanRemoval = true)
    private List<OrderLine> items = new ArrayList<>();

    protected CustomerOrder() {}
    public CustomerOrder(User user, String address, String phone, String instructions) {
        this.user = user; this.deliveryAddress = address; this.deliveryPhone = phone; this.deliveryInstructions = instructions;
    }
    @PrePersist protected void created() { createdAt = Instant.now(); updatedAt = createdAt; }
    @PreUpdate protected void changed() { updatedAt = Instant.now(); }
    public void addItem(OrderLine line) { line.setOrder(this); items.add(line); }
    public Long getId() { return id; }
    public User getUser() { return user; }
    public User getDriver() { return driver; }
    public void setDriver(User driver) { this.driver = driver; }
    public String getStatus() { return status; }
    public void setStatus(String status) { this.status = status; }
    public BigDecimal getTotalPrice() { return totalPrice; }
    public void setTotalPrice(BigDecimal totalPrice) { this.totalPrice = totalPrice; }
    public String getDeliveryAddress() { return deliveryAddress; }
    public String getDeliveryPhone() { return deliveryPhone; }
    public String getDeliveryInstructions() { return deliveryInstructions; }
    public Instant getCreatedAt() { return createdAt; }
    public Instant getUpdatedAt() { return updatedAt; }
    public List<OrderLine> getItems() { return items; }
}
