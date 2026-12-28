
package com.pizzapetes.backend.controller;

import com.pizzapetes.backend.service.LoyaltyService;

import java.security.Principal;
import java.util.Map;

import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.*;

@RestController
@RequestMapping("/api/loyalty")
public class LoyaltyController {

    private final LoyaltyService loyaltyService;

    public LoyaltyController(LoyaltyService loyaltyService) {
        this.loyaltyService = loyaltyService;
    }

    // Get the loyalty account of the connected customer
    @GetMapping("/me")
    public ResponseEntity<?> getMyLoyalty(Principal principal) {

        if (principal == null) {
            return ResponseEntity.status(401)
                .body(Map.of("message", "Authentication required."));
        }

        return ResponseEntity.ok(
            loyaltyService.getMyLoyalty(principal.getName())
        );
    }

    // Exchange points for a reward
    @PostMapping("/redeem")
    public ResponseEntity<?> redeem(
        Principal principal,
        @RequestBody RedeemRequest request
    ) {

        if (principal == null) {
            return ResponseEntity.status(401)
                .body(Map.of("message", "Authentication required."));
        }

        if (request == null
            || request.rewardCode() == null
            || request.rewardCode().isBlank()) {

            return ResponseEntity.badRequest()
                .body(Map.of("message", "Choose a valid reward."));
        }

        return ResponseEntity.ok(
            loyaltyService.redeemReward(
                principal.getName(),
                request.rewardCode().trim()
            )
        );
    }

    public record RedeemRequest(String rewardCode) {}
}
