package com.pizzapetes.backend.entity;
import jakarta.persistence.*;
import java.math.BigDecimal;
@Entity @Table(name="catalog_items")
public class CatalogItem {
 @Id @GeneratedValue(strategy=GenerationType.IDENTITY) private Long id;
 @Column(nullable=false,length=120) private String name;
 @Column(nullable=false,length=600) private String description;
 @Column(nullable=false,length=24) private String category;
 @Column(nullable=false,precision=10,scale=2) private BigDecimal price;
 @Column(name="image_url",length=300) private String imageUrl;
 @Column(nullable=false,columnDefinition="boolean default true") private boolean active=true;
 protected CatalogItem(){}
 public CatalogItem(String name,String description,String category,BigDecimal price,String imageUrl){this.name=name;this.description=description;this.category=category;this.price=price;this.imageUrl=imageUrl;}
 public Long getId(){return id;} public String getName(){return name;} public void setName(String v){name=v;} public String getDescription(){return description;} public void setDescription(String v){description=v;} public String getCategory(){return category;} public void setCategory(String v){category=v;} public BigDecimal getPrice(){return price;} public void setPrice(BigDecimal v){price=v;} public String getImageUrl(){return imageUrl;} public void setImageUrl(String v){imageUrl=v;} public boolean isActive(){return active;} public void setActive(boolean v){active=v;}
}

