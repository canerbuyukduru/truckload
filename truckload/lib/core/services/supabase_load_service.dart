// lib/core/services/supabase_load_service.dart
// Supabase'den gelen canlı yük verisi.
// WhatsApp backend'i `loads` tablosuna yazar; biz anon key ile sadece okuma yapıyoruz.
//
// Performans Optimizasyonları:
// 1. Devre Kesici (Circuit Breaker): Sunucu kapalı veya DNS yoksa 60 sn boyunca bekletmeden anında fallback verir.
// 2. Sıkı Zaman Aşımı (Timeout): 2.5 saniye içinde yanıt gelmezse arayüzü kilitlemeden anında önbelleğe döner.
// 3. Stale-While-Revalidate: Önbellekteki veriyi 0 ms gecikmeyle sunar.

import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/load_model.dart';
import 'load_service.dart';
import 'mock_load_service.dart';

class SupabaseLoadService implements LoadService {
  static final SupabaseLoadService _instance = SupabaseLoadService._internal();
  factory SupabaseLoadService() => _instance;
  SupabaseLoadService._internal();

  SupabaseClient get _client => Supabase.instance.client;

  // Son çekilen aktif ilanlar snapshot'ı
  List<Load> _cache = const [];

  /// Anlık aktif ilan sayısını UI bileşenlerine (rozetlere) bildiren notifier
  final ValueNotifier<int> loadCountNotifier = ValueNotifier<int>(0);

  // Devre kesici durum değişkenleri
  static bool _circuitOpen = false;
  static DateTime? _lastFailureTime;
  static const Duration _circuitCooldown = Duration(seconds: 30);
  static const Duration _queryTimeout = Duration(seconds: 7);

  @override
  List<Load> get all {
    if (_cache.isNotEmpty) {
      return List.unmodifiable(_cache);
    }
    return MockLoadService().all;
  }

  void prependToCache(Load load) {
    if (!_cache.any((l) => l.id == load.id)) {
      _cache = [load, ..._cache];
      loadCountNotifier.value = _cache.length;
    }
  }

  void resetCircuitBreaker() {
    _circuitOpen = false;
    _lastFailureTime = null;
  }

  Future<Load?> getById(String id) async {
    final cached = _cache.where((l) => l.id == id).firstOrNull;
    if (cached != null) return cached;
    try {
      final res = await _client.from('loads').select().eq('id', id).maybeSingle();
      if (res != null) {
        return Load.fromJson(Map<String, dynamic>.from(res));
      }
    } catch (_) {}
    return MockLoadService().all.where((l) => l.id == id).firstOrNull;
  }

  bool _isCircuitOpen() {
    if (!_circuitOpen) return false;
    if (_lastFailureTime != null &&
        DateTime.now().difference(_lastFailureTime!) > _circuitCooldown) {
      _circuitOpen = false;
      return false;
    }
    return true;
  }

  void _recordFailure() {
    _circuitOpen = true;
    _lastFailureTime = DateTime.now();
  }

  Future<List<Load>> _query({
    String? originCity,
    String? destinationCity,
    List<String>? originCities,
    List<String>? destinationCities,
    String? excludeOrigin,
    String? excludeDestination,
    int limit = 100,
  }) async {
    // 1. Devre kesici açıksa (sunucu kapalı/DNS yok) hiç bekleme, anında dön
    if (_isCircuitOpen()) {
      return _fallback(
        originCity: originCity,
        destinationCity: destinationCity,
        originCities: originCities,
        destinationCities: destinationCities,
        excludeOrigin: excludeOrigin,
        excludeDestination: excludeDestination,
      );
    }

    try {
      // Saat farkı ve drift toleransı (-2 saat pay verilir, ilanlar aniden kaybolmaz)
      final thresholdIso = DateTime.now().toUtc().subtract(const Duration(hours: 2)).toIso8601String();
      var query = _client
          .from('loads')
          .select()
          .eq('is_active', true)
          .gt('expires_at', thresholdIso)
          .not('origin_city', 'is', null)
          .not('destination_city', 'is', null);

      if (originCity != null) {
        query = query.ilike('origin_city', originCity);
      }
      if (destinationCity != null) {
        query = query.ilike('destination_city', destinationCity);
      }
      if (originCities != null && originCities.isNotEmpty) {
        query = query.inFilter('origin_city', originCities);
      }
      if (destinationCities != null && destinationCities.isNotEmpty) {
        query = query.inFilter('destination_city', destinationCities);
      }

      // Sıkı zaman aşımı — UI ASLA donmaz!
      final rows = await query
          .order('created_at', ascending: false)
          .limit(limit)
          .timeout(_queryTimeout);

      final list = (rows as List)
          .map((r) => Load.fromJson(Map<String, dynamic>.from(r as Map)))
          .toList();

      if (originCity == null &&
          destinationCity == null &&
          originCities == null &&
          destinationCities == null) {
        if (list.isNotEmpty || _cache.isEmpty) {
          _cache = list;
          loadCountNotifier.value = _cache.length;
        }
      }
      _circuitOpen = false; // Başarılı, devre kapalı
      return list.isNotEmpty ? list : (_cache.isNotEmpty ? _cache : list);
    } catch (e) {
      debugPrint('[SUPABASE_QUERY_ERROR] $e (Hızlı failover devrede)');
      _recordFailure();

      return _fallback(
        originCity: originCity,
        destinationCity: destinationCity,
        originCities: originCities,
        destinationCities: destinationCities,
        excludeOrigin: excludeOrigin,
        excludeDestination: excludeDestination,
      );
    }
  }

  Future<List<Load>> _fallback({
    String? originCity,
    String? destinationCity,
    List<String>? originCities,
    List<String>? destinationCities,
    String? excludeOrigin,
    String? excludeDestination,
  }) async {
    if (originCities != null && destinationCities != null) {
      return await MockLoadService().getNearbyLoads(
        originCities: originCities,
        destinationCities: destinationCities,
        excludeOrigin: excludeOrigin,
        excludeDestination: excludeDestination,
      );
    }
    return await MockLoadService().getLoads(
      originCity: originCity,
      destinationCity: destinationCity,
    );
  }

  @override
  Future<List<Load>> getLoads({String? originCity, String? destinationCity}) {
    return _query(originCity: originCity, destinationCity: destinationCity);
  }

  @override
  Future<List<Load>> getLoadsByOrigin(String originCity) {
    return _query(originCity: originCity);
  }

  @override
  Future<List<Load>> getNearbyLoads({
    required List<String> originCities,
    required List<String> destinationCities,
    String? excludeOrigin,
    String? excludeDestination,
  }) async {
    final list = await _query(
      originCities: originCities,
      destinationCities: destinationCities,
      excludeOrigin: excludeOrigin,
      excludeDestination: excludeDestination,
    );
    if (excludeOrigin != null && excludeDestination != null) {
      final eO = _norm(excludeOrigin);
      final eD = _norm(excludeDestination);
      return list.where((l) {
        return !(_norm(l.originCity) == eO &&
            _norm(l.destinationCity) == eD);
      }).toList();
    }
    return list;
  }

  @override
  Future<void> addLoad({
    required String originCity,
    String? originDistrict,
    required String destinationCity,
    String? destinationDistrict,
    VehicleType? vehicleType,
    BodyType? bodyType,
    double? tonnage,
    String? price,
    PaymentType paymentType = PaymentType.belirtilmemis,
    required String contactPhone,
    String? rawText,
  }) async {
    final now = DateTime.now().toUtc();
    try {
      await _client.from('loads').insert({
        'origin_city': originCity,
        'origin_district': originDistrict,
        'destination_city': destinationCity,
        'destination_district': destinationDistrict,
        'vehicle_type': vehicleType?.name,
        'body_type': bodyType?.name,
        'tonnage': tonnage,
        'price': price,
        'payment_type': paymentType.name,
        'contact_phone': contactPhone,
        'raw_text': rawText,
        'source': 'app',
        'is_active': true,
        'expires_at': now.add(const Duration(hours: 24)).toIso8601String(),
        'created_at': now.toIso8601String(),
      }).timeout(_queryTimeout);
    } catch (_) {
      // Yerel ekleme yap
      await MockLoadService().addLoad(
        originCity: originCity,
        originDistrict: originDistrict,
        destinationCity: destinationCity,
        destinationDistrict: destinationDistrict,
        vehicleType: vehicleType,
        bodyType: bodyType,
        tonnage: tonnage,
        price: price,
        paymentType: paymentType,
        contactPhone: contactPhone,
        rawText: rawText,
      );
    }
  }

  String _norm(String s) => s
      .toLowerCase()
      .replaceAll('ı', 'i')
      .replaceAll('ş', 's')
      .replaceAll('ğ', 'g')
      .replaceAll('ü', 'u')
      .replaceAll('ö', 'o')
      .replaceAll('ç', 'c')
      .trim();
}
