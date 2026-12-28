package com.pizzapetes.backend.config;

import com.pizzapetes.backend.entity.CatalogItem;
import com.pizzapetes.backend.repository.CatalogItemRepository;
import java.math.BigDecimal;
import java.util.List;
import java.util.Set;
import java.util.stream.Collectors;
import org.springframework.boot.ApplicationArguments;
import org.springframework.boot.ApplicationRunner;
import org.springframework.stereotype.Component;

@Component
public class CatalogInitializer implements ApplicationRunner {
    private final CatalogItemRepository catalog;
    public CatalogInitializer(CatalogItemRepository catalog) { this.catalog = catalog; }
    @Override public void run(ApplicationArguments args) {
        List<CatalogItem> menu = List.of(
            item("Margherita", "Tomato, mozzarella, fresh basil and olive oil.", "pizza", 18, "pizzas/margherita.jpg"),
            item("Diavola", "Mozzarella, tomato sauce and spicy salami.", "pizza", 25, "pizzas/diavola.jpg"),
            item("Burrata", "Creamy burrata, tomatoes and fresh basil.", "pizza", 32, "pizzas/burrata.jpg"),
            item("Capricciosa", "Mushrooms, ham, olives and mozzarella.", "pizza", 27, "pizzas/capricciosa.jpg"),
            item("Quattro Formaggi", "A generous blend of four cheeses.", "pizza", 30, "pizzas/quattro-formaggi.jpg"),
            item("Napoletana", "Tomato, anchovies, capers and olives.", "pizza", 24, "pizzas/napoletana.jpg"),
            item("Tartufo", "A refined pizza with delicate truffle flavors.", "pizza", 35, "pizzas/tartufo.jpg"),
            item("Berry Fizz", "A sparkling red berry drink.", "drink", 9, "drinks/Berry Fizz.png"),
            item("Aranciata Rossa", "A refreshing blood orange drink.", "drink", 8, "drinks/Aranciata Rossa.png"),
            item("Limonata al Basilico", "Fresh lemonade with lemon and basil.", "drink", 8, "drinks/Limonata al Basilico.png"),
            item("Peach Rosmarino", "A fruity and refreshing touch.", "drink", 9, "drinks/Peach Rosmarino.png"),
            item("Extra Mozzarella", "An extra portion of mozzarella.", "extra", 4, "extras/extra-mozzarella.jpg"),
            item("Extra Olives", "Tasty olives.", "extra", 3, "extras/extra-olives.jpg"),
            item("Extra Mushrooms", "Fresh mushrooms.", "extra", 4, "extras/extra-mushrooms.jpg"),
            item("Tiramisu", "The famous Italian coffee and mascarpone dessert.", "dessert", 12, "desserts/tiramisu.png"),
            item("Cannoli", "Crispy, creamy Italian pastry.", "dessert", 10, "desserts/cannoli.png"),
            item("Gelato", "Smooth Italian gelato.", "dessert", 9, "desserts/Gelato.png"),
            item("Panna Cotta", "A delicate Italian dessert.", "dessert", 11, "desserts/Panna Cotta.png"),
            item("Crème Brûlée", "Vanilla custard and caramel.", "dessert", 11, "desserts/Crème Brûlée.png"),
            item("Solo Experience", "One Margherita pizza and one drink.", "offer", 23, "offers/solo-experience.jpg"),
            item("Duo Experience", "Two pizzas and two drinks.", "offer", 49, "offers/duo-experience.jpg"),
            item("Family Experience", "Three pizzas, four drinks and one dessert.", "offer", 85, "offers/family-experience.jpg"),
            item("Prosciutto e Rucola", "Italian ham, peppery rocket, parmesan and mozzarella.", "pizza", 31, "pizzas/capricciosa.jpg"),
            item("Ortolana", "Roasted seasonal vegetables, tomato and mozzarella.", "pizza", 26, "pizzas/napoletana.jpg"),
            item("Marinara", "Tomato, garlic, oregano and extra-virgin olive oil.", "pizza", 19, "pizzas/napoletana.jpg"),
            item("Romana Thin", "Crisp thin crust with tomato, mozzarella and basil.", "pizza", 23, "pizzas/margherita.jpg"),
            item("Salsiccia e Funghi", "Italian sausage, mushrooms and melted mozzarella.", "pizza", 29, "pizzas/capricciosa.jpg"),
            item("Limone e Menta", "Fresh lemon soda with a cool hint of mint.", "drink", 8, "drinks/Limonata al Basilico.png"),
            item("Cedrata", "Bright Italian citrus soda served chilled.", "drink", 9, "drinks/Aranciata Rossa.png"),
            item("Acqua Frizzante", "Chilled sparkling mineral water.", "drink", 5, "drinks/Berry Fizz.png"),
            item("Extra Fresh Basil", "A fragrant handful of fresh basil leaves.", "extra", 3, "ingredients/basilic.png"),
            item("Chili Oil", "A little Italian chili oil for extra warmth.", "extra", 2, "extras/extra-olives.jpg"),
            item("Garlic Focaccia", "Warm baked focaccia brushed with garlic oil.", "extra", 7, "craft/dough-classic.jpeg"),
            item("Affogato", "Vanilla gelato finished with a shot of espresso.", "dessert", 10, "desserts/Gelato.png"),
            item("Chocolate Fondant", "Warm chocolate cake with a soft centre.", "dessert", 13, "desserts/Crème Brûlée.png"),
            item("Lemon Tart", "A bright lemon tart with a crisp pastry shell.", "dessert", 12, "desserts/Panna Cotta.png"),
            item("Lunch for Two", "Two signature pizzas and two refreshing drinks.", "offer", 52, "offers/duo-experience.jpg"),
            item("Weekend Feast", "Three pizzas, four drinks and a dessert to share.", "offer", 89, "offers/family-experience.jpg")
        );
        Set<String> existing = catalog.findAll().stream().map(CatalogItem::getName).collect(Collectors.toSet());
        catalog.saveAll(menu.stream().filter(item -> !existing.contains(item.getName())).toList());
    }
    private CatalogItem item(String name, String description, String category, int price, String image) {
        return new CatalogItem(name, description, category, BigDecimal.valueOf(price), "/images/" + image);
    }
}
