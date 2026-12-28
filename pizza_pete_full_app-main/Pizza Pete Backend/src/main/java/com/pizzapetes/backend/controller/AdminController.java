
package com.pizzapetes.backend.controller;

import com.pizzapetes.backend.entity.CatalogItem;
import com.pizzapetes.backend.entity.CustomerOrder;
import com.pizzapetes.backend.entity.InventoryItem;
import com.pizzapetes.backend.entity.User;
import com.pizzapetes.backend.repository.CatalogItemRepository;
import com.pizzapetes.backend.repository.CustomerOrderRepository;
import com.pizzapetes.backend.repository.InventoryItemRepository;
import com.pizzapetes.backend.repository.UserRepository;
import com.pizzapetes.backend.service.LoyaltyService;

import java.math.BigDecimal;
import java.math.RoundingMode;
import java.time.*;
import java.util.*;
import java.util.stream.Collectors;

import org.springframework.data.domain.Sort;
import org.springframework.http.ResponseEntity;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.web.bind.annotation.*;

@RestController
@RequestMapping("/api/admin")
public class AdminController {

    private static final Set<String> STATUSES = Set.of(
            "PENDING",
            "CONFIRMED",
            "PREPARING",
            "READY",
            "OUT_FOR_DELIVERY",
            "DELIVERED",
            "CANCELLED"
    );

    private final CustomerOrderRepository orders;
    private final UserRepository users;
    private final CatalogItemRepository catalog;
    private final InventoryItemRepository inventory;
    private final LoyaltyService loyaltyService;

    public AdminController(
            CustomerOrderRepository orders,
            UserRepository users,
            CatalogItemRepository catalog,
            InventoryItemRepository inventory,
            LoyaltyService loyaltyService
    ) {
        this.orders = orders;
        this.users = users;
        this.catalog = catalog;
        this.inventory = inventory;
        this.loyaltyService = loyaltyService;
    }

    // =====================================================
    // DASHBOARD
    // =====================================================

    @GetMapping("/dashboard")
    @Transactional(readOnly = true)
    public Map<String, Object> dashboard() {

        List<CustomerOrder> all = orders.findAll();

        List<User> customers =
                users.findByRoleOrderByFullNameAsc("CUSTOMER");

        LocalDate today = LocalDate.now();

        LocalDate weekStart =
                today.with(DayOfWeek.MONDAY);

        LocalDate monthStart =
                today.withDayOfMonth(1);

        BigDecimal revToday = BigDecimal.ZERO;
        BigDecimal revWeek = BigDecimal.ZERO;
        BigDecimal revMonth = BigDecimal.ZERO;

        int countToday = 0;
        int countWeek = 0;
        int countMonth = 0;

        Map<LocalDate, BigDecimal> byDay =
                new LinkedHashMap<>();

        for (int i = 6; i >= 0; i--) {
            byDay.put(today.minusDays(i), BigDecimal.ZERO);
        }

        BigDecimal[][] heat = new BigDecimal[7][24];
        int[][] heatCounts = new int[7][24];

        for (int d = 0; d < 7; d++) {
            for (int h = 0; h < 24; h++) {
                heat[d][h] = BigDecimal.ZERO;
            }
        }

        Map<String, Integer> sold = new HashMap<>();
        Map<String, Integer> soldThisWeek = new HashMap<>();
        Map<String, BigDecimal> soldRevenue = new HashMap<>();

        for (CustomerOrder o : all) {

            LocalDate date = o.getCreatedAt()
                    .atZone(ZoneId.systemDefault())
                    .toLocalDate();

            boolean valid = !"CANCELLED".equals(o.getStatus());

            if (date.equals(today)) {
                countToday++;

                if (valid) {
                    revToday = revToday.add(o.getTotalPrice());
                }
            }

            if (!date.isBefore(weekStart)) {
                countWeek++;

                if (valid) {
                    revWeek = revWeek.add(o.getTotalPrice());
                }
            }

            if (!date.isBefore(monthStart)) {
                countMonth++;

                if (valid) {
                    revMonth = revMonth.add(o.getTotalPrice());
                }
            }

            if (valid && byDay.containsKey(date)) {
                byDay.put(
                        date,
                        byDay.get(date).add(o.getTotalPrice())
                );
            }

            if (valid) {

                LocalDateTime dt = LocalDateTime.ofInstant(
                        o.getCreatedAt(),
                        ZoneId.systemDefault()
                );

                int day = dt.getDayOfWeek().getValue() - 1;
                int hour = dt.getHour();

                heat[day][hour] =
                        heat[day][hour].add(o.getTotalPrice());

                heatCounts[day][hour]++;
            }

            if (valid) {
                o.getItems().forEach(line -> {

                    String n = line.getItemName();

                    if (n != null) {

                        sold.merge(
                                n,
                                line.getQuantity(),
                                Integer::sum
                        );

                        if (!date.isBefore(weekStart)) {
                            soldThisWeek.merge(
                                    n,
                                    line.getQuantity(),
                                    Integer::sum
                            );
                        }

                        soldRevenue.merge(
                                n,
                                line.getUnitPrice().multiply(
                                        BigDecimal.valueOf(line.getQuantity())
                                ),
                                BigDecimal::add
                        );
                    }
                });
            }
        }

        List<Map<String, Object>> sales =
                byDay.entrySet().stream()
                        .map(e -> Map.<String, Object>of(
                                "date", e.getKey().toString(),
                                "revenue", e.getValue()
                        ))
                        .toList();

        Set<String> pizzaNames = catalog.findAll()
                .stream()
                .filter(i ->
                        Set.of("pizza", "pizzas")
                                .contains(i.getCategory().toLowerCase())
                )
                .map(CatalogItem::getName)
                .collect(Collectors.toSet());

        List<Map<String, Object>> top =
                soldThisWeek.entrySet().stream()
                        .filter(e -> pizzaNames.contains(e.getKey()))
                        .sorted(
                                Map.Entry.<String, Integer>
                                                comparingByValue()
                                        .reversed()
                        )
                        .limit(8)
                        .map(e -> Map.<String, Object>of(
                                "name", e.getKey(),
                                "quantity", e.getValue(),
                                "revenue", soldRevenue.getOrDefault(
                                        e.getKey(),
                                        BigDecimal.ZERO
                                )
                        ))
                        .toList();

        List<Map<String, Object>> heatmap =
                new ArrayList<>();

        for (int d = 0; d < 7; d++) {
            for (int h = 0; h < 24; h++) {

                heatmap.add(Map.of(
                        "day", d,
                        "hour", h,
                        "revenue", heat[d][h],
                        "orders", heatCounts[d][h]
                ));
            }
        }

        long pending = all.stream()
                .filter(o ->
                        Set.of("PENDING", "CONFIRMED")
                                .contains(o.getStatus())
                )
                .count();

        Map<String, Object> out = new LinkedHashMap<>();

        out.put("totalOrders", all.size());
        out.put("ordersToday", countToday);
        out.put("ordersThisWeek", countWeek);
        out.put("ordersThisMonth", countMonth);

        out.put(
                "revenue",
                all.stream()
                        .filter(o -> !"CANCELLED".equals(o.getStatus()))
                        .map(CustomerOrder::getTotalPrice)
                        .reduce(BigDecimal.ZERO, BigDecimal::add)
        );

        out.put("revenueToday", revToday);
        out.put("revenueThisWeek", revWeek);
        out.put("revenueThisMonth", revMonth);

        out.put("customers", customers.size());
        out.put("drivers", users.countByRole("DELIVERY"));
        out.put("pendingOrders", pending);

        out.put(
                "inKitchen",
                all.stream()
                        .filter(o ->
                                Set.of("PREPARING", "READY")
                                        .contains(o.getStatus())
                        )
                        .count()
        );

        out.put(
                "onTheRoad",
                all.stream()
                        .filter(o ->
                                "OUT_FOR_DELIVERY".equals(o.getStatus())
                        )
                        .count()
        );

        out.put(
                "averageOrderValue",
                countMonth == 0
                        ? BigDecimal.ZERO
                        : revMonth.divide(
                        BigDecimal.valueOf(countMonth),
                        2,
                        RoundingMode.HALF_UP
                )
        );

        out.put("lastSevenDays", sales);
        out.put("topItems", top);
        out.put("heatmap", heatmap);

        out.put(
                "recentOrders",
                all.stream()
                        .sorted(
                                Comparator.comparing(
                                        CustomerOrder::getCreatedAt
                                ).reversed()
                        )
                        .limit(8)
                        .map(OrderView::toMap)
                        .toList()
        );

        List<Map<String, Object>> controlAlerts =
                alerts(all, top);

        inventory.findAll().stream()
                .filter(i ->
                        i.getQuantity().compareTo(
                                i.getLowStockThreshold()
                        ) <= 0
                )
                .forEach(i ->
                        controlAlerts.add(Map.of(
                                "type", "LOW_STOCK",
                                "title", i.getName() + " stock is low",
                                "detail",
                                i.getQuantity() + " " + i.getUnit()
                                        + " left; threshold "
                                        + i.getLowStockThreshold()
                        ))
                );

        out.put("alerts", controlAlerts);

        Map<String, Long> statuses = new LinkedHashMap<>();

        for (String s : STATUSES) {
            statuses.put(
                    s,
                    all.stream()
                            .filter(o -> s.equals(o.getStatus()))
                            .count()
            );
        }

        out.put("statusCounts", statuses);

        return out;
    }

    // =====================================================
    // DASHBOARD ALERTS
    // =====================================================

    private List<Map<String, Object>> alerts(
            List<CustomerOrder> all,
            List<Map<String, Object>> top
    ) {

        List<Map<String, Object>> a = new ArrayList<>();

        Instant threshold =
                Instant.now().minus(Duration.ofMinutes(30));

        all.stream()
                .filter(o ->
                        "PENDING".equals(o.getStatus())
                                && o.getCreatedAt().isBefore(threshold)
                )
                .limit(5)
                .forEach(o ->
                        a.add(Map.of(
                                "type", "WAITING",
                                "title", "Order #" + o.getId() + " is waiting",
                                "detail", "Pending for over 30 minutes",
                                "orderId", o.getId()
                        ))
                );

        all.stream()
                .filter(o ->
                        o.getCreatedAt().isAfter(
                                Instant.now().minus(Duration.ofMinutes(5))
                        )
                )
                .limit(5)
                .forEach(o ->
                        a.add(Map.of(
                                "type", "NEW_ORDER",
                                "title", "New order #" + o.getId(),
                                "detail", "A new order just arrived",
                                "orderId", o.getId()
                        ))
                );

        top.stream()
                .findFirst()
                .ifPresent(i ->
                        a.add(Map.of(
                                "type", "ANALYSIS",
                                "title", i.get("name") + " is leading",
                                "detail",
                                i.get("quantity")
                                        + " items sold across recorded orders"
                        ))
                );

        return a;
    }

    // =====================================================
    // ORDER MANAGEMENT
    // =====================================================

    @GetMapping("/orders")
    @Transactional(readOnly = true)
    public List<Map<String, Object>> allOrders(
            @RequestParam(required = false) String q
    ) {

        return orders.findAll(
                        Sort.by(Sort.Direction.DESC, "createdAt")
                )
                .stream()
                .filter(o ->
                        q == null
                                || q.isBlank()
                                || String.valueOf(o.getId()).contains(q.trim())
                                || o.getUser().getFullName()
                                .toLowerCase()
                                .contains(q.trim().toLowerCase())
                )
                .map(OrderView::toMap)
                .toList();
    }

    // =====================================================
    // UPDATE ORDER STATUS + LOYALTY POINTS
    // =====================================================

    @PatchMapping("/orders/{id}/status")
    @Transactional
    public ResponseEntity<?> status(
            @PathVariable Long id,
            @RequestBody StatusRequest request
    ) {

        if (request == null
                || request.status() == null
                || !STATUSES.contains(request.status())) {

            return ResponseEntity.badRequest()
                    .body(Map.of(
                            "message",
                            "Unknown order status."
                    ));
        }

        // Verrouille la commande pendant toute la transaction.
        CustomerOrder order =
                orders.findByIdForUpdate(id).orElse(null);

        if (order == null) {
            return ResponseEntity.notFound().build();
        }

        String previousStatus = order.getStatus();

        order.setStatus(request.status());

        CustomerOrder savedOrder = orders.save(order);

        // Attribution des points lors du passage à DELIVERED.
        if (!"DELIVERED".equals(previousStatus)
                && "DELIVERED".equals(request.status())) {

            loyaltyService.awardForDeliveredOrder(savedOrder);
        }

        return ResponseEntity.ok(
                OrderView.toMap(savedOrder)
        );
    }

    // =====================================================
    // DELIVERY DRIVERS
    // =====================================================

    @GetMapping("/drivers")
    public List<Map<String, Object>> drivers() {

        return users.findByRoleOrderByFullNameAsc("DELIVERY")
                .stream()
                .map(AdminController::staffMap)
                .toList();
    }

    @PatchMapping("/orders/{id}/driver")
    @Transactional
    public ResponseEntity<?> assign(
            @PathVariable Long id,
            @RequestBody AssignRequest request
    ) {

        CustomerOrder o =
                orders.findById(id).orElse(null);

        if (o == null) {
            return ResponseEntity.notFound().build();
        }

        if (request == null || request.driverId() == null) {
            return ResponseEntity.badRequest()
                    .body(Map.of(
                            "message",
                            "Choose a delivery account."
                    ));
        }

        User d = users.findById(request.driverId()).orElse(null);

        if (d == null || !"DELIVERY".equals(d.getRole())) {
            return ResponseEntity.badRequest()
                    .body(Map.of(
                            "message",
                            "Choose a delivery account."
                    ));
        }

        o.setDriver(d);

        if (Set.of("PENDING", "CONFIRMED", "READY")
                .contains(o.getStatus())) {

            o.setStatus("READY");
        }

        return ResponseEntity.ok(
                OrderView.toMap(orders.save(o))
        );
    }

    // =====================================================
    // CUSTOMER MANAGEMENT
    // =====================================================

    @GetMapping("/users")
    public List<Map<String, Object>> customers(
            @RequestParam(required = false) String q
    ) {

        String term =
                q == null ? "" : q.trim().toLowerCase();

        return users.findAll()
                .stream()
                .filter(u -> "CUSTOMER".equals(u.getRole()))
                .filter(u ->
                        term.isEmpty()
                                || u.getFullName().toLowerCase().contains(term)
                                || u.getEmail().toLowerCase().contains(term)
                )
                .map(u -> {

                    Map<String, Object> m = staffMap(u);

                    List<CustomerOrder> history =
                            orders.findByUserEmailOrderByCreatedAtDesc(
                                    u.getEmail()
                            );

                    m.put("orderCount", history.size());

                    m.put(
                            "totalSpent",
                            history.stream()
                                    .filter(o ->
                                            !"CANCELLED".equals(o.getStatus())
                                    )
                                    .map(CustomerOrder::getTotalPrice)
                                    .reduce(BigDecimal.ZERO, BigDecimal::add)
                    );

                    m.put(
                            "lastOrderAt",
                            history.isEmpty()
                                    ? null
                                    : history.get(0).getCreatedAt()
                    );

                    return m;
                })
                .toList();
    }

    @GetMapping("/users/{id}/orders")
    @Transactional(readOnly = true)
    public ResponseEntity<?> customerOrders(
            @PathVariable Long id
    ) {

        User u = users.findById(id).orElse(null);

        if (u == null) {
            return ResponseEntity.notFound().build();
        }

        return ResponseEntity.ok(
                orders.findByUserEmailOrderByCreatedAtDesc(
                                u.getEmail()
                        )
                        .stream()
                        .map(OrderView::toMap)
                        .toList()
        );
    }

    // =====================================================
    // CATALOG MANAGEMENT
    // =====================================================

    @GetMapping("/catalog")
    public List<Map<String, Object>> menu() {

        return catalog.findAll(
                        Sort.by("category", "name")
                )
                .stream()
                .map(AdminController::catalogMap)
                .toList();
    }

    @PostMapping("/catalog")
    @Transactional
    public ResponseEntity<?> createItem(
            @RequestBody CatalogRequest r
    ) {

        String error = validate(r);

        if (error != null) {
            return ResponseEntity.badRequest()
                    .body(Map.of("message", error));
        }

        CatalogItem i = new CatalogItem(
                r.name().trim(),
                r.description().trim(),
                r.category().trim().toLowerCase(),
                r.price(),
                r.imageUrl()
        );

        i.setActive(r.active() == null || r.active());

        return ResponseEntity.ok(
                catalogMap(catalog.save(i))
        );
    }

    @PutMapping("/catalog/{id}")
    @Transactional
    public ResponseEntity<?> updateItem(
            @PathVariable Long id,
            @RequestBody CatalogRequest r
    ) {

        CatalogItem i =
                catalog.findById(id).orElse(null);

        if (i == null) {
            return ResponseEntity.notFound().build();
        }

        String error = validate(r);

        if (error != null) {
            return ResponseEntity.badRequest()
                    .body(Map.of("message", error));
        }

        i.setName(r.name().trim());
        i.setDescription(r.description().trim());
        i.setCategory(r.category().trim().toLowerCase());
        i.setPrice(r.price());
        i.setImageUrl(r.imageUrl());
        i.setActive(r.active() == null || r.active());

        return ResponseEntity.ok(
                catalogMap(catalog.save(i))
        );
    }

    @DeleteMapping("/catalog/{id}")
    @Transactional
    public ResponseEntity<?> disableItem(
            @PathVariable Long id
    ) {

        CatalogItem i =
                catalog.findById(id).orElse(null);

        if (i == null) {
            return ResponseEntity.notFound().build();
        }

        i.setActive(false);
        catalog.save(i);

        return ResponseEntity.noContent().build();
    }

    private String validate(CatalogRequest r) {

        if (r == null
                || r.name() == null
                || r.name().isBlank()
                || r.description() == null
                || r.category() == null
                || r.price() == null) {

            return "Name, description, category, and price are required.";
        }

        if (r.price().signum() < 0) {
            return "Price cannot be negative.";
        }

        return null;
    }

    private static Map<String, Object> catalogMap(
            CatalogItem i
    ) {

        Map<String, Object> m = new LinkedHashMap<>();

        m.put("id", i.getId());
        m.put("name", i.getName());
        m.put("description", i.getDescription());
        m.put("category", i.getCategory());
        m.put("price", i.getPrice());
        m.put("imageUrl", i.getImageUrl());
        m.put("active", i.isActive());

        return m;
    }

    // =====================================================
    // INVENTORY MANAGEMENT
    // =====================================================

    @GetMapping("/inventory")
    public List<Map<String, Object>> inventory() {

        return this.inventory.findAll(Sort.by("name"))
                .stream()
                .map(AdminController::inventoryMap)
                .toList();
    }

    @PostMapping("/inventory")
    @Transactional
    public ResponseEntity<?> saveInventory(
            @RequestBody InventoryRequest r
    ) {

        if (r == null
                || r.name() == null
                || r.name().isBlank()
                || r.quantity() == null
                || r.threshold() == null
                || r.unit() == null
                || r.quantity().signum() < 0
                || r.threshold().signum() < 0) {

            return ResponseEntity.badRequest()
                    .body(Map.of(
                            "message",
                            "Enter a name, nonnegative quantity and threshold, and a unit."
                    ));
        }

        InventoryItem i = this.inventory
                .findByNameIgnoreCase(r.name().trim())
                .orElseGet(() ->
                        new InventoryItem(
                                r.name().trim(),
                                r.quantity(),
                                r.unit().trim(),
                                r.threshold()
                        )
                );

        i.setName(r.name().trim());
        i.setQuantity(r.quantity());
        i.setUnit(r.unit().trim());
        i.setLowStockThreshold(r.threshold());

        return ResponseEntity.ok(
                inventoryMap(this.inventory.save(i))
        );
    }

    private static Map<String, Object> inventoryMap(
            InventoryItem i
    ) {

        return Map.of(
                "id", i.getId(),
                "name", i.getName(),
                "quantity", i.getQuantity(),
                "unit", i.getUnit(),
                "threshold", i.getLowStockThreshold()
        );
    }

    // =====================================================
    // STAFF MANAGEMENT
    // =====================================================

    @GetMapping("/users/all")
    public List<Map<String, Object>> staff() {

        return users.findAll()
                .stream()
                .map(AdminController::staffMap)
                .toList();
    }

    @PatchMapping("/users/{id}/role")
    public ResponseEntity<?> changeRole(
            @PathVariable Long id,
            @RequestBody RoleRequest r
    ) {

        if (r == null
                || r.role() == null
                || !Set.of("CUSTOMER", "DELIVERY", "ADMIN")
                .contains(r.role())) {

            return ResponseEntity.badRequest()
                    .body(Map.of(
                            "message",
                            "Choose CUSTOMER, DELIVERY, or ADMIN."
                    ));
        }

        User u = users.findById(id).orElse(null);

        if (u == null) {
            return ResponseEntity.notFound().build();
        }

        u.setRole(r.role());

        return ResponseEntity.ok(
                staffMap(users.save(u))
        );
    }

    static Map<String, Object> staffMap(User u) {

        Map<String, Object> m = new LinkedHashMap<>();

        m.put("id", u.getId());
        m.put("fullName", u.getFullName());
        m.put("email", u.getEmail());
        m.put("role", u.getRole());
        m.put("phone", u.getPhone());

        return m;
    }

    // =====================================================
    // REQUEST RECORDS
    // =====================================================

    public record InventoryRequest(
            String name,
            BigDecimal quantity,
            String unit,
            BigDecimal threshold
    ) {}

    public record StatusRequest(String status) {}

    public record AssignRequest(Long driverId) {}

    public record RoleRequest(String role) {}

    public record CatalogRequest(
            String name,
            String description,
            String category,
            BigDecimal price,
            String imageUrl,
            Boolean active
    ) {}
}
