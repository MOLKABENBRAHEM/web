package com.pizzapetes.backend.controller;

import com.pizzapetes.backend.entity.User;
import com.pizzapetes.backend.repository.UserRepository;
import com.pizzapetes.backend.service.TokenService;
import jakarta.validation.Valid;
import jakarta.validation.constraints.Email;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.Size;
import java.security.Principal;
import java.util.LinkedHashMap;
import java.util.Map;
import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.security.crypto.password.PasswordEncoder;
import org.springframework.web.bind.annotation.*;

@RestController
@RequestMapping("/api/auth")
public class AuthController {
    private final UserRepository users;
    private final PasswordEncoder passwords;
    private final TokenService tokens;

    public AuthController(UserRepository users, PasswordEncoder passwords, TokenService tokens) {
        this.users = users; this.passwords = passwords; this.tokens = tokens;
    }

    @PostMapping({"/register", "/signup"})
    public ResponseEntity<?> register(@Valid @RequestBody RegisterRequest request) {
        String email = request.email().trim().toLowerCase();
        if (users.existsByEmail(email)) return ResponseEntity.status(HttpStatus.CONFLICT).body(Map.of("message", "This email is already registered."));
        User user = new User();
        user.setFullName(request.fullName().trim()); user.setEmail(email); user.setPassword(passwords.encode(request.password()));
        user.setPhone(clean(request.phone())); user.setAddress(clean(request.address()));
        users.save(user);
        return ResponseEntity.status(HttpStatus.CREATED).body(authReply(user));
    }

    @PostMapping("/login")
    public ResponseEntity<?> login(@Valid @RequestBody LoginRequest request) {
        User user = users.findByEmail(request.email().trim().toLowerCase()).orElse(null);
        if (user == null || !passwords.matches(request.password(), user.getPassword())) {
            return ResponseEntity.status(HttpStatus.UNAUTHORIZED).body(Map.of("message", "Email or password is incorrect."));
        }
        return ResponseEntity.ok(authReply(user));
    }

    @GetMapping("/me")
    public ResponseEntity<?> me(Principal principal) {
        return users.findByEmail(principal.getName()).map(user -> ResponseEntity.ok(userMap(user)))
            .orElseGet(() -> ResponseEntity.status(HttpStatus.UNAUTHORIZED).build());
    }

    @PostMapping("/logout")
    public Map<String, String> logout(@RequestHeader(value = "Authorization", required = false) String authorization) {
        if (authorization != null && authorization.startsWith("Bearer ")) tokens.revoke(authorization.substring(7));
        return Map.of("message", "Signed out.");
    }

    private Map<String, Object> authReply(User user) {
        Map<String, Object> result = new LinkedHashMap<>();
        result.put("token", tokens.issue(user)); result.put("user", userMap(user));
        return result;
    }
    public static Map<String, Object> userMap(User user) {
        Map<String, Object> result = new LinkedHashMap<>();
        result.put("id", user.getId()); result.put("fullName", user.getFullName()); result.put("email", user.getEmail());
        result.put("role", user.getRole()); result.put("phone", user.getPhone()); result.put("address", user.getAddress());
        result.put("profilePhotoUrl", "users/me/photo");
        result.put("createdAt", user.getCreatedAt());
        return result;
    }
    private static String clean(String value) { return value == null || value.isBlank() ? null : value.trim(); }

    public record RegisterRequest(@NotBlank @Size(max = 100) String fullName,
        @NotBlank @Email @Size(max = 150) String email, @NotBlank @Size(min = 6, max = 100) String password,
        @Size(max = 32) String phone, @Size(max = 240) String address) {}
    public record LoginRequest(@NotBlank @Email String email, @NotBlank String password) {}
}
