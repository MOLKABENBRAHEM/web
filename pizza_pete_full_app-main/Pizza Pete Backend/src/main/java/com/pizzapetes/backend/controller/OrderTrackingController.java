
package com.pizzapetes.backend.controller;

import com.pizzapetes.backend.entity.CustomerOrder;
import com.pizzapetes.backend.entity.DeliveryLocation;
import com.pizzapetes.backend.repository.CustomerOrderRepository;
import com.pizzapetes.backend.repository.DeliveryLocationRepository;

import java.security.Principal;
import java.util.LinkedHashMap;
import java.util.Map;

import org.springframework.http.ResponseEntity;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.web.bind.annotation.*;

@RestController
@RequestMapping("/api/orders")
public class OrderTrackingController {

    private final CustomerOrderRepository orders;
    private final DeliveryLocationRepository locations;

    public OrderTrackingController(
        CustomerOrderRepository orders,
        DeliveryLocationRepository locations
    ) {
        this.orders = orders;
        this.locations = locations;
    }

    @GetMapping("/{id}/tracking")
    @Transactional(readOnly = true)
    public ResponseEntity<?> tracking(
        @PathVariable Long id,
        Principal principal
    ) {
        CustomerOrder order = orders.findById(id).orElse(null);

        if (order == null) {
            return ResponseEntity.notFound().build();
        }

        // Un client ne peut consulter que ses propres commandes.
        if (!order.getUser().getEmail().equalsIgnoreCase(principal.getName())) {
            return ResponseEntity.status(403).body(
                Map.of("message", "Tu n'es pas autorisé à suivre cette commande.")
            );
        }

        Map<String, Object> result = new LinkedHashMap<>();

        result.put("orderId", order.getId());
        result.put("status", order.getStatus());
        result.put(
            "driver",
            order.getDriver() == null ? null : order.getDriver().getFullName()
        );

        DeliveryLocation location = locations
            .findByOrder_Id(id)
            .orElse(null);

        result.put("latitude", location == null ? null : location.getLatitude());
        result.put("longitude", location == null ? null : location.getLongitude());
        result.put("locationUpdatedAt", location == null ? null : location.getUpdatedAt());

        return ResponseEntity.ok(result);
    }
}
