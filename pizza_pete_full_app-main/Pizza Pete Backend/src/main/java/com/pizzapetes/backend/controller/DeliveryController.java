
package com.pizzapetes.backend.controller;

import com.pizzapetes.backend.entity.CustomerOrder;
import com.pizzapetes.backend.entity.DeliveryLocation;
import com.pizzapetes.backend.entity.User;
import com.pizzapetes.backend.repository.CustomerOrderRepository;
import com.pizzapetes.backend.repository.DeliveryLocationRepository;
import com.pizzapetes.backend.repository.UserRepository;
import com.pizzapetes.backend.service.LoyaltyService;

import jakarta.validation.Valid;
import jakarta.validation.constraints.DecimalMax;
import jakarta.validation.constraints.DecimalMin;

import java.security.Principal;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;

import org.springframework.http.ResponseEntity;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.web.bind.annotation.*;

@RestController
@RequestMapping("/api/delivery")
public class DeliveryController {

    private final CustomerOrderRepository orders;
    private final DeliveryLocationRepository locations;
    private final UserRepository users;
    private final LoyaltyService loyalty;

    public DeliveryController(
        CustomerOrderRepository orders,
        DeliveryLocationRepository locations,
        UserRepository users,
        LoyaltyService loyalty
    ) {
        this.orders = orders;
        this.locations = locations;
        this.users = users;
        this.loyalty = loyalty;
    }

    // Liste des commandes attribuées au livreur connecté.
    @GetMapping("/orders")
    @Transactional(readOnly = true)
    public List<Map<String, Object>> myOrders(Principal principal) {
        return orders
            .findByDriverEmailOrderByCreatedAtDesc(principal.getName())
            .stream()
            .map(this::driverOrderMap)
            .toList();
    }

    // Démarrer une livraison.
    @PatchMapping("/orders/{id}/start")
    @Transactional
    public ResponseEntity<?> start(
        @PathVariable Long id,
        Principal principal
    ) {
        CustomerOrder order = assignedOrder(id, principal.getName());

        if (order == null) {
            return ResponseEntity.notFound().build();
        }

        if (!"READY".equals(order.getStatus())) {
            return ResponseEntity.badRequest().body(
                Map.of("message", "Cette commande n'est pas prête pour la livraison.")
            );
        }

        order.setStatus("OUT_FOR_DELIVERY");
        orders.save(order);

        return ResponseEntity.ok(driverOrderMap(order));
    }

    // Envoyer la position GPS du livreur.
    @PostMapping("/orders/{id}/location")
    @Transactional
    public ResponseEntity<?> updateLocation(
        @PathVariable Long id,
        @Valid @RequestBody LocationRequest request,
        Principal principal
    ) {
        CustomerOrder order = assignedOrder(id, principal.getName());

        if (order == null) {
            return ResponseEntity.notFound().build();
        }

        if (!"OUT_FOR_DELIVERY".equals(order.getStatus())) {
            return ResponseEntity.badRequest().body(
                Map.of("message", "Démarre la livraison avant de partager ta position.")
            );
        }

        DeliveryLocation location = locations
            .findByOrder_Id(id)
            .orElseGet(() -> new DeliveryLocation(
                order,
                request.latitude(),
                request.longitude()
            ));

        location.updatePosition(
            request.latitude(),
            request.longitude()
        );

        locations.save(location);

        return ResponseEntity.ok(
            Map.of(
                "message", "Position mise à jour.",
                "updatedAt", location.getUpdatedAt()
            )
        );
    }

    // Confirmer que la commande a été livrée.
    @PatchMapping("/orders/{id}/complete")
    @Transactional
    public ResponseEntity<?> complete(
        @PathVariable Long id,
        Principal principal
    ) {
        CustomerOrder order = assignedOrder(id, principal.getName());

        if (order == null) {
            return ResponseEntity.notFound().build();
        }

        if (!"OUT_FOR_DELIVERY".equals(order.getStatus())) {
            return ResponseEntity.badRequest().body(
                Map.of("message", "Cette commande n'est pas en cours de livraison.")
            );
        }

        order.setStatus("DELIVERED");
        orders.save(order);

        // Attribuer les points de fidélité une seule fois.
        loyalty.awardForDeliveredOrder(order);

        return ResponseEntity.ok(driverOrderMap(order));
    }

    private CustomerOrder assignedOrder(Long id, String email) {
        CustomerOrder order = orders.findById(id).orElse(null);

        if (order == null
            || order.getDriver() == null
            || !email.equalsIgnoreCase(order.getDriver().getEmail())) {
            return null;
        }

        return order;
    }

    private Map<String, Object> driverOrderMap(CustomerOrder order) {
        Map<String, Object> result = new LinkedHashMap<>();

        result.put("id", order.getId());
        result.put("status", order.getStatus());
        result.put("customer", order.getUser().getFullName());
        result.put("deliveryAddress", order.getDeliveryAddress());
        result.put("deliveryPhone", order.getDeliveryPhone());
        result.put("deliveryInstructions", order.getDeliveryInstructions());
        result.put("totalPrice", order.getTotalPrice());
        result.put("createdAt", order.getCreatedAt());

        return result;
    }

    public record LocationRequest(
        @DecimalMin("-90.0")
        @DecimalMax("90.0")
        double latitude,

        @DecimalMin("-180.0")
        @DecimalMax("180.0")
        double longitude
    ) {}
}
