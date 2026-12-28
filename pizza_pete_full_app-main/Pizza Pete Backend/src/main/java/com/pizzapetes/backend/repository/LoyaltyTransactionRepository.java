
package com.pizzapetes.backend.repository;

import com.pizzapetes.backend.entity.LoyaltyTransaction;
import java.util.List;
import org.springframework.data.jpa.repository.JpaRepository;

public interface LoyaltyTransactionRepository
    extends JpaRepository<LoyaltyTransaction, Long> {

    boolean existsByOrderIdAndType(Long orderId, String type);

    List<LoyaltyTransaction> findByUser_IdOrderByCreatedAtDesc(
        Long userId
    );

    boolean existsByOrderIdAndTypeAndUser_Id(
        Long orderId,
        String type,
        Long userId
    );
}
