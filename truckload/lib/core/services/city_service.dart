// lib/core/services/city_service.dart
// 81 il verisi yükleme ve komşu il algoritması

import 'dart:convert';
import 'dart:math' as math;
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
    final direct =
        _cities.where((c) => _normalize(c.name) == normalized).firstOrNull;
    if (direct != null) return direct;
    final aliasCityId = _aliases[normalized];
    if (aliasCityId != null) return _cityMap[aliasCityId];
    return null;
  }

  // Türkiye'de lojistikte ve günlük konuşmada sıkça kullanılan şehir kısaltmaları ve ilçe eşleştirmeleri
  static const Map<String, String> _aliases = {
    // Şehir kısaltmaları
    'afyon': 'afyonkarahisar',
    'antep': 'gaziantep',
    'gaziantep': 'gaziantep',
    'urfa': 'sanliurfa',
    'sanliurfa': 'sanliurfa',
    'maras': 'kahramanmaras',
    'kahramanmaras': 'kahramanmaras',
    'icel': 'mersin',
    'izmit': 'kocaeli',
    'kocaeli': 'kocaeli',
    'adapazari': 'sakarya',
    'sakarya': 'sakarya',
    'antakya': 'hatay',

    // Çok sık kullanılan sanayi/lojistik ilçeleri
    'gebze': 'kocaeli',
    'dilovasi': 'kocaeli',
    'corlu': 'tekirdag',
    'cerkezkoy': 'tekirdag',
    'luleburgaz': 'kirklareli',
    'inegol': 'bursa',
    'karacabey': 'bursa',
    'mustafakemalpasa': 'bursa',
    'mkpasa': 'bursa',
    'gemlik': 'bursa',
    'aliaga': 'izmir',
    'cigli': 'izmir',
    'bornova': 'izmir',
    'tarsus': 'mersin',
    'iskenderun': 'hatay',
    'dortyol': 'hatay',
    'ceyhan': 'adana',
    'seyhan': 'adana',
    'fatsa': 'ordu',
    'unye': 'ordu',
    'bandirma': 'balikesir',
    'akhisar': 'manisa',
    'salihli': 'manisa',
    'kadirli': 'osmaniye',
    'cumra': 'konya',
    'polatli': 'ankara',
    'kazan': 'ankara',
    'kahramankazan': 'ankara',
    'sivrihisar': 'eskisehir',
    'sandikli': 'afyonkarahisar',
    'simav': 'kutahya',
    'turkoglu': 'kahramanmaras',
    'nizip': 'gaziantep',
    'carsamba': 'samsun',
    'bafra': 'samsun',
    'tekkekoy': 'samsun',
    'cerkes': 'cankiri',
    'solhan': 'bingol',
    'alanya': 'antalya',
    'manavgat': 'antalya',
  };

  /// Serbest metin içinde il ismi ara (sesli aramadan gelen cümle)
  /// Örn: "Adana'dan Konya'ya" → ['Adana', 'Konya'] (metindeki söyleniş sırasına göre)
  List<City> findCitiesInText(String text) {
    final normalized = _normalize(text);
    final matches = <({City city, int index, int length})>[];

    // 1. Resmi 81 il isimlerini ara
    for (final c in _cities) {
      final cName = _normalize(c.name);
      int searchFrom = 0;
      while (searchFrom < normalized.length) {
        final idx = normalized.indexOf(cName, searchFrom);
        if (idx == -1) break;

        // Kelime başlangıcı kontrolü (örn. 'kervan' içindeki 'van' eşleşmesin)
        final isWordStart =
            idx == 0 || !RegExp(r'[a-z0-9]').hasMatch(normalized[idx - 1]);
        if (isWordStart) {
          matches.add((city: c, index: idx, length: cName.length));
          break;
        }
        searchFrom = idx + 1;
      }
    }

    // 2. Kısaltma ve ilçe alias'larını ara (Örn: Afyon -> Afyonkarahisar, Antep -> Gaziantep)
    for (final entry in _aliases.entries) {
      final alias = entry.key;
      final cityId = entry.value;
      final targetCity = _cityMap[cityId];
      if (targetCity == null) continue;

      int searchFrom = 0;
      while (searchFrom < normalized.length) {
        final idx = normalized.indexOf(alias, searchFrom);
        if (idx == -1) break;

        final isWordStart =
            idx == 0 || !RegExp(r'[a-z0-9]').hasMatch(normalized[idx - 1]);
        final isWordBoundary = (idx + alias.length >= normalized.length) ||
            !RegExp(r'[a-z0-9]').hasMatch(normalized[idx + alias.length]) ||
            RegExp(r'^(?:dan|den|tan|ten|a|e|ya|ye|da|de|ta|te|in|un|lu|li)',
                    caseSensitive: false)
                .hasMatch(normalized.substring(idx + alias.length));

        if (isWordStart && isWordBoundary) {
          matches.add((city: targetCity, index: idx, length: alias.length));
          break;
        }
        searchFrom = idx + 1;
      }
    }

    // Çakışan eşleşmelerde (ör: "afyonkarahisar" metninde hem il hem "afyon" aliası)
    // daha uzun olanı tercih et ve mükerrer konumları engelle
    matches.sort((a, b) {
      final posComp = a.index.compareTo(b.index);
      if (posComp != 0) return posComp;
      return b.length.compareTo(a.length);
    });

    final uniqueCities = <City>[];
    int lastCoveredEnd = -1;

    for (final m in matches) {
      if (m.index < lastCoveredEnd) {
        continue;
      }
      uniqueCities.add(m.city);
      lastCoveredEnd = m.index + m.length;
    }

    return uniqueCities;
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

  /// İki şehir arasındaki yaklaşık karayolu mesafesi (km)
  int calculateRoadDistanceKm(String originName, String destinationName) {
    final o = findByName(originName);
    final d = findByName(destinationName);
    if (o == null || d == null) return 0;

    const double earthRadiusKm = 6371.0;
    final dLat = _deg2rad(d.lat - o.lat);
    final dLon = _deg2rad(d.lng - o.lng);
    final a = math.sin(dLat / 2) * math.sin(dLat / 2) +
        math.cos(_deg2rad(o.lat)) *
            math.cos(_deg2rad(d.lat)) *
            math.sin(dLon / 2) *
            math.sin(dLon / 2);
    final c = 2 * math.atan2(math.sqrt(a), math.sqrt(1 - a));
    final directDist = earthRadiusKm * c;
    // Türkiye karayolu viraj/topoğrafya katsayısı (~1.25)
    final roadDist = directDist * 1.25;
    return roadDist.round();
  }

  double _deg2rad(double deg) => deg * (math.pi / 180.0);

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
