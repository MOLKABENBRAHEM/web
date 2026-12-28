package com.pizzapetes.backend.controller;

import com.pizzapetes.backend.entity.CustomerOrder;
import com.pizzapetes.backend.entity.OrderLine;
import java.util.LinkedHashMap;
import java.util.Map;

final class OrderView {
    private OrderView() {}
    static Map<String, Object> toMap(CustomerOrder order) {
        Map<String, Object> value = new LinkedHashMap<>();
        value.put("id", order.getId()); value.put("status", order.getStatus()); value.put("totalPrice", order.getTotalPrice());
        value.put("deliveryAddress", order.getDeliveryAddress()); value.put("deliveryPhone", order.getDeliveryPhone());
        value.put("deliveryInstructions", order.getDeliveryInstructions()); value.put("createdAt", order.getCreatedAt());
        value.put("updatedAt", order.getUpdatedAt()); value.put("customer", order.getUser().getFullName());
        value.put("driver", order.getDriver() == null ? null : order.getDriver().getFullName());
        value.put("driverId", order.getDriver() == null ? null : order.getDriver().getId());
        value.put("items", order.getItems().stream().map(OrderView::lineMap).toList());
        return value;
    }
    private static Map<String, Object> lineMap(OrderLine line) {
        Map<String, Object> item = new LinkedHashMap<>();
        item.put("catalogId", line.getCatalogItem() == null ? null : line.getCatalogItem().getId());
        item.put("catalogName", line.getItemName()); item.put("quantity", line.getQuantity());
        item.put("unitPrice", line.getUnitPrice()); item.put("customization", line.getCustomization());
        return item;
    }
}
