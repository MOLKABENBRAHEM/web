package com.pizzapetes.backend.service;

import com.pizzapetes.backend.entity.User;
import com.pizzapetes.backend.repository.UserRepository;
import java.util.List;
import org.springframework.boot.ApplicationArguments;
import org.springframework.boot.ApplicationRunner;
import org.springframework.stereotype.Component;
import org.springframework.transaction.annotation.Transactional;

@Component
public class UserRoleInitializer implements ApplicationRunner {
    private final UserRepository users;
    public UserRoleInitializer(UserRepository users) { this.users = users; }

    @Override
    @Transactional
    public void run(ApplicationArguments args) {
        List<User> accounts = users.findAll();
        boolean changed = false;
        for (User user : accounts) {
            if (user.getRole() == null || user.getRole().isBlank()) {
                user.setRole("CUSTOMER");
                changed = true;
            }
        }
        if (changed) users.saveAll(accounts);
    }
}
