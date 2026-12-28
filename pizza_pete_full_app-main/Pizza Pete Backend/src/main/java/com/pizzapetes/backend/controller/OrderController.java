package com.pizzapetes.backend.controller;

import com.pizzapetes.backend.entity.CatalogItem;
import com.pizzapetes.backend.entity.CustomerOrder;
import com.pizzapetes.backend.entity.OrderLine;
import com.pizzapetes.backend.entity.User;
import com.pizzapetes.backend.repository.CatalogItemRepository;
import com.pizzapetes.backend.repository.CustomerOrderRepository;
import com.pizzapetes.backend.repository.UserRepository;
import jakarta.validation.Valid;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotEmpty;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Size;
import java.math.BigDecimal;
import java.security.Principal;
import java.util.List;
import java.util.Map;
import org.springframework.http.ResponseEntity;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.web.bind.annotation.*;

@RestController
@RequestMapping("/api/orders")
public class OrderController {
    private final CatalogItemRepository catalog;
    private final CustomerOrderRepository orders;
    private final UserRepository users;
    public OrderController(CatalogItemRepository catalog, CustomerOrderRepository orders, UserRepository users) {
        this.catalog = catalog; this.orders = orders; this.users = users;
    }

    @PostMapping
    @Transactional
    public ResponseEntity<?> place(@Valid @RequestBody PlaceOrderRequest request, Principal principal) {
        User user = users.findByEmail(principal.getName()).orElseThrow();
        CustomerOrder order = new CustomerOrder(user, request.deliveryAddress().trim(), request.deliveryPhone().trim(), clean(request.deliveryInstructions()));
        BigDecimal total = BigDecimal.ZERO;
        for (LineRequest line : request.items()) {
            if (line.quantity() == null || line.quantity() < 1 || line.quantity() > 99) return ResponseEntity.badRequest().body(Map.of("message", "Quantity must be between 1 and 99."));
            CatalogItem item = line.catalogId() == null ? null : catalog.findById(line.catalogId()).orElse(null);
            if (line.catalogId() != null && item == null) return ResponseEntity.badRequest().body(Map.of("message", "A menu item no longer exists."));
            String name = item == null ? clean(line.name()) : item.getName();
            BigDecimal unitPrice = item == null ? line.unitPrice() : item.getPrice();
            if (name == null || unitPrice == null || unitPrice.signum() < 0 || unitPrice.compareTo(new BigDecimal("500")) > 0) return ResponseEntity.badRequest().body(Map.of("message", "The custom item is invalid."));
            String customization = clean(line.customization());
            order.addItem(new OrderLine(item, name, line.quantity(), unitPrice, customization));
            total = total.add(unitPrice.multiply(BigDecimal.valueOf(line.quantity())));
        }
        order.setTotalPrice(total);
        return ResponseEntity.ok(OrderView.toMap(orders.save(order)));
    }

    @GetMapping("/my-orders")
    @Transactional(readOnly = true)
    public List<Map<String, Object>> mine(Principal principal) {
        return orders.findByUserEmailOrderByCreatedAtDesc(principal.getName()).stream().map(OrderView::toMap).toList();
    }

    public record PlaceOrderRequest(@NotEmpty List<@Valid LineRequest> items,
        @NotBlank @Size(max = 240) String deliveryAddress, @NotBlank @Size(max = 32) String deliveryPhone,
        @Size(max = 500) String deliveryInstructions) {}
    public record LineRequest(Long catalogId, String name, @NotNull Integer quantity, BigDecimal unitPrice, String customization) {}
    private static String clean(String value) { return value == null || value.isBlank() ? null : value.trim(); }
}
