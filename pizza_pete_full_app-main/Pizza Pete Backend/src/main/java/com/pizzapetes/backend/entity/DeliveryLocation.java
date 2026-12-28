
package com.pizzapetes.backend.entity;

import jakarta.persistence.*;
import java.time.Instant;

@Entity
@Table(
    name = "delivery_locations",
    uniqueConstraints = @UniqueConstraint(
        name = "uk_delivery_location_order",
        columnNames = "order_id"
    )
)
public class DeliveryLocation {

    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    private Long id;

    @OneToOne(fetch = FetchType.LAZY, optional = false)
    @JoinColumn(name = "order_id", nullable = false, unique = true)
    private CustomerOrder order;

    @Column(nullable = false)
    private double latitude;

    @Column(nullable = false)
    private double longitude;

    @Column(name = "updated_at", nullable = false)
    private Instant updatedAt;

    protected DeliveryLocation() {}

    public DeliveryLocation(
        CustomerOrder order,
        double latitude,
        double longitude
    ) {
        this.order = order;
        this.latitude = latitude;
        this.longitude = longitude;
    }

    @PrePersist
    @PreUpdate
    protected void updateTimestamp() {
        updatedAt = Instant.now();
    }

    public Long getId() {
        return id;
    }

    public CustomerOrder getOrder() {
        return order;
    }

    public double getLatitude() {
        return latitude;
    }

    public double getLongitude() {
        return longitude;
    }

    public Instant getUpdatedAt() {
        return updatedAt;
    }

    public void updatePosition(double latitude, double longitude) {
        this.latitude = latitude;
        this.longitude = longitude;
        this.updatedAt = Instant.now();
    }
}
