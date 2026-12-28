package com.pizzapetes.backend.repository;

import com.pizzapetes.backend.entity.CatalogItem;
import org.springframework.data.jpa.repository.JpaRepository;

public interface CatalogItemRepository extends JpaRepository<CatalogItem, Long> {}
