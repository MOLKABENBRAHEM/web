package com.pizzapetes.backend.controller;

import com.pizzapetes.backend.entity.ProfilePhoto;
import com.pizzapetes.backend.repository.ProfilePhotoRepository;
import com.pizzapetes.backend.repository.UserRepository;
import java.security.Principal;
import java.util.Map;
import java.util.Set;
import org.springframework.http.CacheControl;
import org.springframework.http.HttpHeaders;
import org.springframework.http.MediaType;
import org.springframework.http.ResponseEntity;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.web.bind.annotation.*;
import org.springframework.web.multipart.MultipartFile;

@RestController
@RequestMapping("/api/users/me/photo")
public class ProfilePhotoController {
    private static final long MAX_BYTES = 5L * 1024 * 1024;
    private static final Set<String> IMAGE_TYPES = Set.of("image/jpeg", "image/png", "image/webp");
    private final ProfilePhotoRepository photos;
    private final UserRepository users;
    public ProfilePhotoController(ProfilePhotoRepository photos, UserRepository users) { this.photos = photos; this.users = users; }

    @GetMapping
    @Transactional(readOnly = true)
    public ResponseEntity<byte[]> get(Principal principal) {
        ProfilePhoto photo = photos.findByUserEmail(principal.getName()).orElse(null);
        if (photo == null) return ResponseEntity.notFound().build();
        return ResponseEntity.ok().contentType(MediaType.parseMediaType(photo.getContentType()))
            .cacheControl(CacheControl.noStore()).body(photo.getImageData());
    }

    @PutMapping(consumes = MediaType.MULTIPART_FORM_DATA_VALUE)
    @Transactional
    public ResponseEntity<?> upload(@RequestPart("photo") MultipartFile upload, Principal principal) throws java.io.IOException {
        String type = upload.getContentType() == null ? "" : upload.getContentType().toLowerCase();
        if (upload.isEmpty() || upload.getSize() > MAX_BYTES || !IMAGE_TYPES.contains(type)) {
            return ResponseEntity.badRequest().body(Map.of("message", "Choose a JPEG, PNG, or WebP image smaller than 5 MB."));
        }
        var user = users.findByEmail(principal.getName()).orElseThrow();
        ProfilePhoto photo = photos.findByUserEmail(principal.getName()).orElseGet(() -> new ProfilePhoto(user, type, new byte[0]));
        photo.setContentType(type);
        photo.setImageData(upload.getBytes());
        photos.save(photo);
        return ResponseEntity.ok(Map.of("profilePhotoUrl", "users/me/photo"));
    }
}
