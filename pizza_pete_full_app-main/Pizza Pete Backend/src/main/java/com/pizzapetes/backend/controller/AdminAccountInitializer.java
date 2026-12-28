
package com.pizzapetes.backend.controller;
import com.pizzapetes.backend.entity.User;
import com.pizzapetes.backend.repository.UserRepository;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.boot.CommandLineRunner;
import org.springframework.security.crypto.password.PasswordEncoder;
import org.springframework.stereotype.Component;

@Component
public class AdminAccountInitializer implements CommandLineRunner {

    private final UserRepository users;
    private final PasswordEncoder passwords;

    @Value("${app.admin.email:admin@pizzapetes.com}")
    private String adminEmail;

    @Value("${app.admin.password:}")
    private String adminPassword;

    public AdminAccountInitializer(
            UserRepository users,
            PasswordEncoder passwords) {
        this.users = users;
        this.passwords = passwords;
    }

    @Override
    public void run(String... args) {

        String email = adminEmail.trim().toLowerCase();

        User admin = users.findByEmail(email).orElse(null);

        if (admin != null) {
            admin.setRole("ADMIN");
            users.save(admin);

            System.out.println("Pizza Pete's ADMIN account verified.");
            return;
        }

        if (adminPassword == null || adminPassword.length() < 12) {
            System.out.println(
                "ADMIN account not created: configure a password of at least 12 characters."
            );
            return;
        }

        User newAdmin = new User();
        newAdmin.setFullName("Admin");
        newAdmin.setEmail(email);
        newAdmin.setPassword(passwords.encode(adminPassword));
        newAdmin.setRole("ADMIN");

        users.save(newAdmin);

        System.out.println("Pizza Pete's ADMIN account created.");
    }
}

