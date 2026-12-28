package com.pizzapetes.backend.repository;

import com.pizzapetes.backend.entity.ApiToken;
import com.pizzapetes.backend.entity.User;
import java.time.Instant;
import java.util.Optional;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;

public interface ApiTokenRepository extends JpaRepository<ApiToken, Long> {
    Optional<ApiToken> findByTokenHashAndExpiresAtAfter(String tokenHash, Instant now);
    @Query("select t.user from ApiToken t where t.tokenHash = :hash and t.expiresAt > :now")
    Optional<User> findValidUser(@Param("hash") String hash, @Param("now") Instant now);
    void deleteByTokenHash(String tokenHash);
    void deleteByUser(User user);
}
