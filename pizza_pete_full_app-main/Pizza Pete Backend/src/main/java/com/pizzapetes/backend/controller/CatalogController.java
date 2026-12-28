package com.pizzapetes.backend.controller;

import com.pizzapetes.backend.entity.CatalogItem;
import com.pizzapetes.backend.repository.CatalogItemRepository;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

@RestController
@RequestMapping("/api/catalog")
public class CatalogController {
    private final CatalogItemRepository catalog;
    public CatalogController(CatalogItemRepository catalog) { this.catalog = catalog; }

    @GetMapping
    public List<Map<String, Object>> catalog() {
        return catalog.findAll().stream().filter(CatalogItem::isActive).map(this::toMap).toList();
    }

    private Map<String, Object> toMap(CatalogItem item) {
        Map<String, Object> value = new LinkedHashMap<>();
        value.put("id", item.getId()); value.put("name", item.getName()); value.put("description", item.getDescription());
        value.put("category", item.getCategory()); value.put("price", item.getPrice()); value.put("imageUrl", item.getImageUrl());
        return value;
    }
}

