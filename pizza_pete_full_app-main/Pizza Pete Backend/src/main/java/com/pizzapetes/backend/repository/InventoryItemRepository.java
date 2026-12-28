package com.pizzapetes.backend.repository;
import com.pizzapetes.backend.entity.InventoryItem;
import java.util.Optional;
import org.springframework.data.jpa.repository.JpaRepository;
public interface InventoryItemRepository extends JpaRepository<InventoryItem,Long>{Optional<InventoryItem> findByNameIgnoreCase(String name);}
