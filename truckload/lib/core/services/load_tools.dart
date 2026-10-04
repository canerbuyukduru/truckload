// lib/core/services/load_tools.dart
// Claude'un çağırabileceği araçlar — tool tanımları (JSON schema) + executor.
// Tüm yük verisi burada MockLoadService üzerinden döner; Claude asla veri uydurmaz.

import 'dart:convert';
import 'package:geolocator/geolocator.dart';
import '../models/load_model.dart';
import 'city_service.dart';
import 'load_service.dart';

class ToolResult {
  final String content; // JSON string
  final List<Load> loads; // UI'ın gösterebileceği yükler
  const ToolResult({required this.content, this.loads = const []});
}

class LoadTools {
  static final LoadTools _instance = LoadTools._internal();
  factory LoadTools() => _instance;
  LoadTools._internal();

  final _cities = CityService();
  final _loads = LoadService.active();

  /// Claude'a sunulacak tool tanımları (JSON schema).
  List<Map<String, dynamic>> get definitions => [
        {
          'name': 'search_loads',
          'description':
              'Türkiye içi yük ilanlarını ara. origin_city ve destination_city ile güzergah; '
              'sadece origin_city ile o ilden çıkan tüm yükler; sadece destination_city ile o ile '
              'giden yükler. Araç/kasa/ödeme/tonaj filtreleri opsiyonel. sort_by ile sıralanır. '
              'include_nearby_cities=true iken komşu iller de dahil edilir.',
          'input_schema': {
            'type': 'object',
            'properties': {
              'origin_city': {
                'type': 'string',
                'description': 'Çıkış ili (Türkiye 81 il adından biri).',
              },
              'destination_city': {
                'type': 'string',
                'description': 'Varış ili.',
              },
              'vehicle_type': {
                'type': 'string',
                'enum': ['tir', 'kamyon', 'kamyonet', 'cekici'],
              },
              'body_type': {
                'type': 'string',
                'enum': ['tenteli', 'kapali', 'acik', 'frigo', 'damper', 'lowbed'],
              },
              'payment': {
                'type': 'string',
                'enum': ['pesin', 'vadeli'],
              },
              'min_tonnage': {'type': 'number'},
              'max_tonnage': {'type': 'number'},
              'sort_by': {
                'type': 'string',
                'enum': ['newest', 'cheapest', 'most_expensive'],
                'description': 'Sıralama; varsayılan: newest.',
              },
              'limit': {
                'type': 'integer',
                'description': 'Döndürülecek en fazla ilan sayısı (varsayılan 10).',
              },
              'include_nearby_cities': {
                'type': 'boolean',
                'description': 'origin/destination komşu illerini de dahil et.',
              },
            },
          },
        },
        {
          'name': 'find_nearby_loads',
          'description':
              'Kullanıcının GPS konumuna en yakın Türkiye ilini bul ve o ilden çıkan yükleri getir. '
              'Konum izni yoksa hata döner.',
          'input_schema': {'type': 'object', 'properties': {}},
        },
        {
          'name': 'get_load_stats',
          'description':
              'Aktif ilan sayısı ve özet istatistik. origin_city ve/veya destination_city ile filtrelenebilir.',
          'input_schema': {
            'type': 'object',
            'properties': {
              'origin_city': {'type': 'string'},
              'destination_city': {'type': 'string'},
            },
          },
        },
      ];

  /// Claude'un çağırdığı aracı çalıştırıp Load listesi + JSON özet döner.
  Future<ToolResult> execute(String name, Map<String, dynamic> input) async {
    switch (name) {
      case 'search_loads':
        return _searchLoads(input);
      case 'find_nearby_loads':
        return _findNearbyLoads();
      case 'get_load_stats':
        return _getStats(input);
      default:
        return ToolResult(
          content: jsonError('Bilinmeyen araç: $name'),
        );
    }
  }

  Future<ToolResult> _searchLoads(Map<String, dynamic> input) async {
    final originName = _resolveCityName(input['origin_city'] as String?);
    final destName = _resolveCityName(input['destination_city'] as String?);
    final vehicle = _parseVehicle(input['vehicle_type'] as String?);
    final body = _parseBody(input['body_type'] as String?);
    final payment = _parsePayment(input['payment'] as String?);
    final minTon = _toDouble(input['min_tonnage']);
    final maxTon = _toDouble(input['max_tonnage']);
    final sortBy = (input['sort_by'] as String?) ?? 'newest';
    final limit = (input['limit'] as num?)?.toInt() ?? 10;
    // Rota aramasında varsayılan olarak çevre illeri de dahil et —
    // kullanıcı sadece İstanbul-Ankara dese bile Kocaeli, Sakarya, Kırıkkale,
    // Çorum gibi komşu çıkış/varışları da getirmek istiyor.
    final includeNearby = (input['include_nearby_cities'] as bool?) ?? true;

    List<Load> base;
    List<Load> exactMatches = const [];
    List<Load> nearbyMatches = const [];
    if (originName != null && destName != null) {
      exactMatches = await _loads.getLoads(
        originCity: originName,
        destinationCity: destName,
      );
      if (includeNearby) {
        final originCity = _cities.findByName(originName);
        final destCity = _cities.findByName(destName);
        if (originCity != null && destCity != null) {
          final oNeigh = _cities.getNeighbors(originCity.id).map((c) => c.name);
          final dNeigh = _cities.getNeighbors(destCity.id).map((c) => c.name);
          nearbyMatches = await _loads.getNearbyLoads(
            originCities: [originName, ...oNeigh],
            destinationCities: [destName, ...dNeigh],
            excludeOrigin: originName,
            excludeDestination: destName,
          );
        }
      }
      base = [...exactMatches, ...nearbyMatches];
    } else if (originName != null) {
      base = await _loads.getLoadsByOrigin(originName);
    } else if (destName != null) {
      base = _loads.all
          .where((l) =>
              l.destinationCity.toLowerCase() == destName.toLowerCase() &&
              l.isActive &&
              l.expiresAt.isAfter(DateTime.now()))
          .toList();
    } else {
      base = List.of(_loads.all)
          .where((l) => l.isActive && l.expiresAt.isAfter(DateTime.now()))
          .toList();
    }

    // Filtreler
    base = base.where((l) {
      if (vehicle != null && l.vehicleType != vehicle) return false;
      if (body != null && l.bodyType != body) return false;
      if (payment != null && l.paymentType != payment) return false;
      if (minTon != null && (l.tonnage ?? 0) < minTon) return false;
      if (maxTon != null && (l.tonnage ?? double.infinity) > maxTon) return false;
      return true;
    }).toList();

    // Sıralama
    switch (sortBy) {
      case 'cheapest':
        base.sort((a, b) => _priceValue(a.price) - _priceValue(b.price));
        break;
      case 'most_expensive':
        base.sort((a, b) => _priceValue(b.price) - _priceValue(a.price));
        break;
      case 'newest':
      default:
        base.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    }

    final capped = base.take(limit).toList();

    // Rota aramasında doğrudan vs çevre il'den geleni AI için ayrı özetle.
    if (exactMatches.isNotEmpty || nearbyMatches.isNotEmpty) {
      final exactIds = exactMatches.map((l) => l.id).toSet();
      final cappedExact =
          capped.where((l) => exactIds.contains(l.id)).toList();
      final cappedNearby =
          capped.where((l) => !exactIds.contains(l.id)).toList();
      return ToolResult(
        content: _summarizeGrouped(
          exact: cappedExact,
          nearby: cappedNearby,
          totalExact: exactMatches.length,
          totalNearby: nearbyMatches.length,
        ),
        loads: capped,
      );
    }

    return ToolResult(
      content: _summarize(capped, base.length),
      loads: capped,
    );
  }

  String _summarizeGrouped({
    required List<Load> exact,
    required List<Load> nearby,
    required int totalExact,
    required int totalNearby,
  }) {
    List<Map<String, Object?>> loadsJson(List<Load> list) =>
        list.map(_loadToJson).toList();
    return _toJson({
      'direct_route': {
        'total': totalExact,
        'shown': exact.length,
        'loads': loadsJson(exact),
      },
      'nearby_route': {
        'total': totalNearby,
        'shown': nearby.length,
        'loads': loadsJson(nearby),
        'note':
            'Çevre illerden rotaya yakın yükler (origin veya destination komşu il).',
      },
    });
  }

  Map<String, Object?> _loadToJson(Load l) => {
        'id': l.id,
        'route': l.originDistrict != null
            ? '${l.originCity} (${l.originDistrict}) -> ${l.destinationCity}${l.destinationDistrict != null ? " (${l.destinationDistrict})" : ""}'
            : '${l.originCity} -> ${l.destinationCity}',
        'vehicle': l.vehicleType?.name,
        'body': l.bodyType?.name,
        'tonnage': l.tonnage,
        'price': l.price,
        'payment': l.paymentType.name,
        'age_minutes': DateTime.now().difference(l.createdAt).inMinutes,
      };

  Future<ToolResult> _findNearbyLoads() async {
    try {
      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        return ToolResult(
          content: jsonError('Konum izni yok. Kullanıcıdan il adı iste.'),
        );
      }
      final pos = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.low,
          timeLimit: Duration(seconds: 10),
        ),
      );
      final city = _cities.findNearestCity(pos.latitude, pos.longitude);
      if (city == null) {
        return ToolResult(content: jsonError('Konumdan il tespit edilemedi.'));
      }
      return await _searchLoads({'origin_city': city.name, 'limit': 10});
    } catch (e) {
      return ToolResult(
        content: jsonError('Konum alınamadı: emülatörde GPS ayarlı olmayabilir.'),
      );
    }
  }

  Future<ToolResult> _getStats(Map<String, dynamic> input) async {
    final origin = _resolveCityName(input['origin_city'] as String?);
    final dest = _resolveCityName(input['destination_city'] as String?);
    final now = DateTime.now();
    final active = _loads.all
        .where((l) => l.isActive && l.expiresAt.isAfter(now))
        .toList();

    List<Load> filtered = active;
    if (origin != null) {
      filtered = filtered
          .where((l) => l.originCity.toLowerCase() == origin.toLowerCase())
          .toList();
    }
    if (dest != null) {
      filtered = filtered
          .where((l) => l.destinationCity.toLowerCase() == dest.toLowerCase())
          .toList();
    }

    final stats = <String, Object?>{
      'total_active': active.length,
      'matching': filtered.length,
      'origin_city': ?origin,
      'destination_city': ?dest,
      if (filtered.isNotEmpty)
        'newest_age_minutes':
            now.difference(filtered.first.createdAt).inMinutes,
    };
    return ToolResult(content: _toJson(stats));
  }

  String _summarize(List<Load> shown, int totalMatched) {
    return _toJson({
      'total_matched': totalMatched,
      'shown_count': shown.length,
      'loads': shown.map(_loadToJson).toList(),
    });
  }

  // ── Yardımcılar ───────────────────────────────────────────────────────────

  String? _resolveCityName(String? input) {
    if (input == null || input.trim().isEmpty) return null;
    final city = _cities.findByName(input.trim());
    return city?.name;
  }

  VehicleType? _parseVehicle(String? s) => s == null
      ? null
      : VehicleType.values.where((e) => e.name == s).firstOrNull;

  BodyType? _parseBody(String? s) => s == null
      ? null
      : BodyType.values.where((e) => e.name == s).firstOrNull;

  PaymentType? _parsePayment(String? s) => s == null
      ? null
      : PaymentType.values.where((e) => e.name == s).firstOrNull;

  double? _toDouble(dynamic v) {
    if (v == null) return null;
    if (v is num) return v.toDouble();
    return double.tryParse(v.toString());
  }

  int _priceValue(String? price) {
    if (price == null) return 999999999;
    final digits = price.replaceAll(RegExp(r'[^\d]'), '');
    return int.tryParse(digits) ?? 999999999;
  }

  String _toJson(Object o) => jsonEncode(o);

  String jsonError(String message) => _toJson({'error': message});
}
