package com.pizzapetes.backend.entity;

import jakarta.persistence.*;
import java.math.BigDecimal;

@Entity
@Table(name = "order_lines")
public class OrderLine {
    @Id @GeneratedValue(strategy = GenerationType.IDENTITY)
    private Long id;
    @ManyToOne(fetch = FetchType.LAZY, optional = false)
    @JoinColumn(name = "order_id", nullable = false)
    private CustomerOrder order;
    @ManyToOne(fetch = FetchType.LAZY)
    @JoinColumn(name = "catalog_item_id")
    private CatalogItem catalogItem;
    @Column(name = "item_name", nullable = false, length = 120) private String itemName;
    @Column(nullable = false) private int quantity;
    @Column(name = "unit_price", nullable = false, precision = 10, scale = 2) private BigDecimal unitPrice;
    @Column(length = 500) private String customization;

    protected OrderLine() {}
    public OrderLine(CatalogItem item, String name, int quantity, BigDecimal unitPrice, String customization) {
        this.catalogItem = item; this.itemName = name; this.quantity = quantity; this.unitPrice = unitPrice; this.customization = customization;
    }
    void setOrder(CustomerOrder order) { this.order = order; }
    public Long getId() { return id; }
    public CatalogItem getCatalogItem() { return catalogItem; }
    public String getItemName() { return itemName; }
    public int getQuantity() { return quantity; }
    public BigDecimal getUnitPrice() { return unitPrice; }
    public String getCustomization() { return customization; }
}
