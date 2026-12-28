
package com.pizzapetes.backend.repository;

import com.pizzapetes.backend.entity.LoyaltyAccount;
import jakarta.persistence.LockModeType;
import java.util.Optional;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Lock;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;

public interface LoyaltyAccountRepository
    extends JpaRepository<LoyaltyAccount, Long> {

    Optional<LoyaltyAccount> findByUser_Id(Long userId);

    @Lock(LockModeType.PESSIMISTIC_WRITE)
    @Query("SELECT a FROM LoyaltyAccount a WHERE a.user.id = :userId")
    Optional<LoyaltyAccount> findByUserIdForUpdate(
        @Param("userId") Long userId
    );
}

