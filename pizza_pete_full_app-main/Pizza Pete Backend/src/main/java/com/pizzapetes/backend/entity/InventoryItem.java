package com.pizzapetes.backend.entity;
import jakarta.persistence.*;
import java.math.BigDecimal;
@Entity @Table(name="inventory_items")
public class InventoryItem {
 @Id @GeneratedValue(strategy=GenerationType.IDENTITY) private Long id;
 @Column(nullable=false,unique=true,length=120) private String name;
 @Column(nullable=false,precision=12,scale=2) private BigDecimal quantity;
 @Column(nullable=false,length=24) private String unit;
 @Column(name="low_stock_threshold",nullable=false,precision=12,scale=2) private BigDecimal lowStockThreshold;
 protected InventoryItem(){}
 public InventoryItem(String name,BigDecimal quantity,String unit,BigDecimal threshold){this.name=name;this.quantity=quantity;this.unit=unit;this.lowStockThreshold=threshold;}
 public Long getId(){return id;} public String getName(){return name;} public void setName(String v){name=v;} public BigDecimal getQuantity(){return quantity;} public void setQuantity(BigDecimal v){quantity=v;} public String getUnit(){return unit;} public void setUnit(String v){unit=v;} public BigDecimal getLowStockThreshold(){return lowStockThreshold;} public void setLowStockThreshold(BigDecimal v){lowStockThreshold=v;}
}
