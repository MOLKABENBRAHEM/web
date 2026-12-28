import 'package:dio/dio.dart';

int parseId(dynamic raw) {
  if (raw is int) return raw;
  if (raw is num) return raw.toInt();
  return int.tryParse(raw?.toString() ?? '') ?? 0;
}

double catalogPrice(Map<dynamic, dynamic> item) {
  final raw =
      item['price'] ??
      item['unitPrice'] ??
      item['basePrice'] ??
      item['amount'] ??
      item['prix'];
  if (raw is Map) {
    return parsePrice(raw['amount'] ?? raw['value'] ?? raw['price']);
  }
  return parsePrice(raw);
}

double parsePrice(dynamic raw) {
  if (raw is num) return raw.toDouble();
  final cleaned = (raw?.toString() ?? '0')
      .replaceAll(RegExp(r'[^0-9.,-]'), '')
      .replaceAll(',', '.');
  return double.tryParse(cleaned) ?? 0.0;
}

String catalogImage(Map<dynamic, dynamic> item, [int index = 0]) {
  final name = (item['name'] ?? item['title'] ?? '')
      .toString()
      .toLowerCase()
      .trim();
  const pizzaPhotos = <String, String>{
    'margherita': '/images/pizzas/margherita.jpg',
    'pepperoni': '/images/pizzas/diavola.jpg',
    'quattro formaggi': '/images/pizzas/quattro-formaggi.jpg',
    '4 fromages': '/images/pizzas/quattro-formaggi.jpg',
    'diavola': '/images/pizzas/diavola.jpg',
    'capricciosa': '/images/pizzas/capricciosa.jpg',
    'prosciutto e rucola': '/images/pizzas/capricciosa.jpg',
    'ortolana': '/images/pizzas/napoletana.jpg',
    'marinara': '/images/pizzas/napoletana.jpg',
    'berry fizz': '/images/drinks/Berry Fizz.png',
    'aranciata rossa': '/images/drinks/Aranciata Rossa.png',
    'limonata al basilico': '/images/drinks/Limonata al Basilico.png',
    'peach rosmarino': '/images/drinks/Peach Rosmarino.png',
    'solo experience': '/images/offers/solo-experience.jpg',
    'duo experience': '/images/offers/duo-experience.jpg',
    'family experience': '/images/offers/family-experience.jpg',
    'burrata': '/images/pizzas/burrata.jpg',
    'tartufo': '/images/pizzas/tartufo.jpg',
  };
  final exact = pizzaPhotos[name];
  if (exact != null) return exact;
  final url = item['imageUrl'] ?? item['image'] ?? item['photoUrl'];
  if (url != null && url.toString().trim().isNotEmpty) return url.toString();
  const fallback = [
    '/images/pizzas/margherita.jpg',
    '/images/pizzas/diavola.jpg',
    '/images/pizzas/capricciosa.jpg',
    '/images/pizzas/quattro-formaggi.jpg',
  ];
  return fallback[index % fallback.length];
}

String extractDioError(DioException e, String fallback) {
  final data = e.response?.data;
  if (data is Map) {
    final err = data['error'] ?? data['message'] ?? data['detail'];
    if (err != null && err.toString().trim().isNotEmpty) {
      return err.toString();
    }
  } else if (data != null && data.toString().trim().isNotEmpty) {
    return data.toString();
  }
  return e.message ?? fallback;
}
