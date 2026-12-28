
package com.pizzapetes.backend.service;

import com.pizzapetes.backend.entity.CustomerOrder;
import com.pizzapetes.backend.entity.LoyaltyAccount;
import com.pizzapetes.backend.entity.LoyaltyTransaction;
import com.pizzapetes.backend.entity.User;
import com.pizzapetes.backend.repository.LoyaltyAccountRepository;
import com.pizzapetes.backend.repository.LoyaltyTransactionRepository;
import com.pizzapetes.backend.repository.UserRepository;

import java.math.BigDecimal;
import java.math.RoundingMode;
import java.util.ArrayList;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;

import org.springframework.http.HttpStatus;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.web.server.ResponseStatusException;

@Service
public class LoyaltyService {

    private final LoyaltyAccountRepository accounts;
    private final LoyaltyTransactionRepository transactions;
    private final UserRepository users;

    public LoyaltyService(
        LoyaltyAccountRepository accounts,
        LoyaltyTransactionRepository transactions,
        UserRepository users
    ) {
        this.accounts = accounts;
        this.transactions = transactions;
        this.users = users;
    }

    // =====================================================
    // REWARDS CATALOG
    // =====================================================

    private static final List<Reward> REWARDS = List.of(
        new Reward(
            "DESSERT",
            "Dessert offert",
            300,
            "Un dessert offert sur votre prochaine commande."
        ),
        new Reward(
            "FREE_DELIVERY",
            "Livraison gratuite",
            400,
            "Économisez les frais de livraison."
        ),
        new Reward(
            "DISCOUNT_10",
            "Réduction de 10 %",
            600,
            "Profitez de 10 % de réduction."
        ),
        new Reward(
            "FREE_PIZZA",
            "Pizza offerte",
            1200,
            "Une pizza classique offerte."
        )
    );

    // =====================================================
    // EARN POINTS AFTER DELIVERY
    // =====================================================

    @Transactional
    public void awardForDeliveredOrder(CustomerOrder order) {

        if (order == null
            || order.getUser() == null
            || order.getId() == null) {
            return;
        }

        if (!"DELIVERED".equals(order.getStatus())) {
            return;
        }

        BigDecimal total = order.getTotalPrice();

        if (total == null || total.signum() <= 0) {
            return;
        }

        int points = total
            .setScale(0, RoundingMode.FLOOR)
            .intValue();

        if (points <= 0) {
            return;
        }

        User user = order.getUser();

        // Lock the customer's loyalty account.
        LoyaltyAccount account = getOrCreateAccountForUpdate(user);

        // Check AFTER acquiring the account lock.
        boolean alreadyAwarded =
            transactions.existsByOrderIdAndTypeAndUser_Id(
                order.getId(),
                "EARN",
                user.getId()
            );

        if (alreadyAwarded) {
            return;
        }

        account.addPoints(points);
        accounts.save(account);

        transactions.save(
            new LoyaltyTransaction(
                user,
                order.getId(),
                "EARN",
                points,
                "Points gagnés pour la commande #" + order.getId()
            )
        );
    }

    // =====================================================
    // GET CUSTOMER LOYALTY INFORMATION
    // =====================================================

    @Transactional
    public Map<String, Object> getMyLoyalty(String email) {

        User user = findCustomer(email);
        LoyaltyAccount account = getOrCreateAccount(user);

        int lifetime = account.getLifetimePoints();
        int balance = account.getPointsBalance();

        String level;
        String nextLevel;
        int currentThreshold;
        int nextThreshold;

        if (lifetime >= 3000) {

            level = "VIP";
            nextLevel = null;
            currentThreshold = 3000;
            nextThreshold = 3000;

        } else if (lifetime >= 1500) {

            level = "GOLD";
            nextLevel = "VIP";
            currentThreshold = 1500;
            nextThreshold = 3000;

        } else if (lifetime >= 500) {

            level = "SILVER";
            nextLevel = "GOLD";
            currentThreshold = 500;
            nextThreshold = 1500;

        } else {

            level = "BRONZE";
            nextLevel = "SILVER";
            currentThreshold = 0;
            nextThreshold = 500;
        }

        int progress = nextLevel == null
            ? 100
            : Math.min(
                100,
                (int) (
                    (lifetime - currentThreshold) * 100.0
                    / (nextThreshold - currentThreshold)
                )
            );

        // Transaction history
        List<Map<String, Object>> history =
            transactions
                .findByUser_IdOrderByCreatedAtDesc(user.getId())
                .stream()
                .map(transaction -> {

                    Map<String, Object> item =
                        new LinkedHashMap<>();

                    item.put("id", transaction.getId());
                    item.put("type", transaction.getType());
                    item.put("points", transaction.getPoints());
                    item.put(
                        "description",
                        transaction.getDescription()
                    );
                    item.put(
                        "createdAt",
                        transaction.getCreatedAt()
                    );
                    item.put("orderId", transaction.getOrderId());

                    return item;
                })
                .toList();

        // Rewards
        List<Map<String, Object>> rewardList =
            new ArrayList<>();

        for (Reward reward : REWARDS) {

            Map<String, Object> item =
                new LinkedHashMap<>();

            item.put("code", reward.code());
            item.put("name", reward.name());
            item.put("pointsCost", reward.pointsCost());
            item.put("description", reward.description());
            item.put(
                "available",
                balance >= reward.pointsCost()
            );

            rewardList.add(item);
        }

        // API response
        Map<String, Object> result =
            new LinkedHashMap<>();

        result.put("pointsBalance", balance);
        result.put("lifetimePoints", lifetime);
        result.put("level", level);
        result.put("nextLevel", nextLevel);
        result.put("currentThreshold", currentThreshold);
        result.put("nextThreshold", nextThreshold);
        result.put("progressPercent", progress);

        result.put(
            "pointsToNextLevel",
            nextLevel == null ? 0 : nextThreshold - lifetime
        );

        result.put("rewards", rewardList);
        result.put("transactions", history);

        return result;
    }

    // =====================================================
    // REDEEM A REWARD
    // =====================================================

    @Transactional
    public Map<String, Object> redeemReward(
        String email,
        String rewardCode
    ) {

        User user = findCustomer(email);

        if (rewardCode == null || rewardCode.isBlank()) {
            throw new ResponseStatusException(
                HttpStatus.BAD_REQUEST,
                "Choisis une récompense valide."
            );
        }

        Reward reward = REWARDS.stream()
            .filter(r -> r.code().equals(rewardCode.trim()))
            .findFirst()
            .orElseThrow(() ->
                new ResponseStatusException(
                    HttpStatus.BAD_REQUEST,
                    "Récompense inconnue."
                )
            );

        // Lock account to prevent simultaneous redemptions.
        LoyaltyAccount account =
            getOrCreateAccountForUpdate(user);

        if (account.getPointsBalance() < reward.pointsCost()) {
            throw new ResponseStatusException(
                HttpStatus.BAD_REQUEST,
                "Tu n'as pas assez de points pour cette récompense."
            );
        }

        account.redeemPoints(reward.pointsCost());

        accounts.save(account);

        transactions.save(
            new LoyaltyTransaction(
                user,
                null,
                "REDEEM",
                -reward.pointsCost(),
                "Récompense échangée : " + reward.name()
            )
        );

        return getMyLoyalty(email);
    }

    // =====================================================
    // FIND CUSTOMER
    // =====================================================

    private User findCustomer(String email) {

        User user = users.findByEmail(email)
            .orElseThrow(() ->
                new ResponseStatusException(
                    HttpStatus.UNAUTHORIZED,
                    "Utilisateur introuvable."
                )
            );

        if (!"CUSTOMER".equals(user.getRole())) {
            throw new ResponseStatusException(
                HttpStatus.FORBIDDEN,
                "Cette fonctionnalité est réservée aux clients."
            );
        }

        return user;
    }

    // =====================================================
    // GET OR CREATE ACCOUNT
    // =====================================================

    private LoyaltyAccount getOrCreateAccount(User user) {

        return accounts.findByUser_Id(user.getId())
            .orElseGet(() ->
                accounts.save(new LoyaltyAccount(user))
            );
    }

    // =====================================================
    // GET OR CREATE ACCOUNT WITH LOCK
    // =====================================================

    private LoyaltyAccount getOrCreateAccountForUpdate(
        User user
    ) {

        return accounts.findByUserIdForUpdate(user.getId())
            .orElseGet(() ->
                accounts.saveAndFlush(new LoyaltyAccount(user))
            );
    }

    // =====================================================
    // REWARD MODEL
    // =====================================================

    private record Reward(
        String code,
        String name,
        int pointsCost,
        String description
    ) {}
}
