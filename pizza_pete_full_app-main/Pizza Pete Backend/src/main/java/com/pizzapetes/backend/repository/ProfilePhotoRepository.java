package com.pizzapetes.backend.repository;

import com.pizzapetes.backend.entity.ProfilePhoto;
import java.util.Optional;
import org.springframework.data.jpa.repository.JpaRepository;

public interface ProfilePhotoRepository extends JpaRepository<ProfilePhoto, Long> {
    Optional<ProfilePhoto> findByUserEmail(String email);
}
