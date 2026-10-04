// lib/core/services/city_service.dart
// 81 il verisi yükleme ve komşu il algoritması

import 'dart:convert';
import 'package:flutter/services.dart';
import '../models/city_model.dart';

class CityService {
  static final CityService _instance = CityService._internal();
  factory CityService() => _instance;
  CityService._internal();

  List<City> _cities = [];
  Map<String, City> _cityMap = {};

  bool get isLoaded => _cities.isNotEmpty;

  /// Uygulama başlangıcında assets/data/cities.json dosyasını yükler
  Future<void> loadCities() async {
    if (_cities.isNotEmpty) return; // Zaten yüklendiyse tekrar yükleme
    final String jsonString =
        await rootBundle.loadString('assets/data/cities.json');
    final Map<String, dynamic> data = json.decode(jsonString);
    _cities = (data['cities'] as List)
        .map((c) => City.fromJson(c as Map<String, dynamic>))
        .toList();
    _cityMap = {for (final c in _cities) c.id: c};
  }

  /// Tüm illeri döndürür (dropdown için)
  List<City> get allCities => List.unmodifiable(_cities);

  /// ID'ye göre il bul
  City? findById(String id) => _cityMap[id];

  /// İsme göre il bul (sesli arama, büyük/küçük harf duyarsız)
  City? findByName(String name) {
    final normalized = _normalize(name);
    return _cities.where((c) => _normalize(c.name) == normalized).firstOrNull;
  }

  /// Serbest metin içinde il ismi ara (sesli aramadan gelen cümle)
  /// Örn: "Adana'dan Konya'ya" → ['adana', 'konya']
  List<City> findCitiesInText(String text) {
    final normalized = _normalize(text);
    return _cities
        .where((c) => normalized.contains(_normalize(c.name)))
        .toList();
  }

  /// Verilen ilin 1. derece komşularını döndürür
  List<City> getNeighbors(String cityId) {
    final city = _cityMap[cityId];
    if (city == null) return [];
    return city.neighbors
        .map((id) => _cityMap[id])
        .whereType<City>()
        .toList();
  }

  /// Koordinatlara en yakın ili döndürür (GPS konum için)
  City? findNearestCity(double lat, double lng) {
    if (_cities.isEmpty) return null;
    City? nearest;
    double minDist = double.infinity;
    for (final city in _cities) {
      final dist = _distance(lat, lng, city.lat, city.lng);
      if (dist < minDist) {
        minDist = dist;
        nearest = city;
      }
    }
    return nearest;
  }

  /// İki nokta arasındaki yaklaşık mesafe (Euclidean, sadece sıralama için)
  double _distance(double lat1, double lng1, double lat2, double lng2) {
    final dLat = lat1 - lat2;
    final dLng = lng1 - lng2;
    return dLat * dLat + dLng * dLng;
  }

  /// Türkçe karakter normalize (ı→i, ş→s, vb.) + küçük harf
  String _normalize(String text) {
    return text
        .toLowerCase()
        .replaceAll('ı', 'i')
        .replaceAll('ş', 's')
        .replaceAll('ğ', 'g')
        .replaceAll('ü', 'u')
        .replaceAll('ö', 'o')
        .replaceAll('ç', 'c')
        .replaceAll("'", '')
        .replaceAll("'", '')
        .replaceAll("'", '');
  }
}
