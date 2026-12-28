
package com.pizzapetes.backend.repository;

import com.pizzapetes.backend.entity.CustomerOrder;
import jakarta.persistence.LockModeType;
import java.util.List;
import java.util.Optional;

import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Lock;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;

public interface CustomerOrderRepository
    extends JpaRepository<CustomerOrder, Long> {

    List<CustomerOrder> findByUserEmailOrderByCreatedAtDesc(String email);

    List<CustomerOrder> findByDriverEmailOrderByCreatedAtDesc(String email);

    @Lock(LockModeType.PESSIMISTIC_WRITE)
    @Query("SELECT o FROM CustomerOrder o WHERE o.id = :orderId")
    Optional<CustomerOrder> findByIdForUpdate(
        @Param("orderId") Long orderId
    );
}
