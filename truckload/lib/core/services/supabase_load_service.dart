// Supabase'den gelen yük verisi.
// WhatsApp backend'i `loads` tablosuna yazar; biz anon key ile sadece okuma yapıyoruz.
// addLoad: yük veren tarafı — `source='app'` ile insert (RLS policy'si izin veriyor).

import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/load_model.dart';
import 'load_service.dart';

class SupabaseLoadService implements LoadService {
  static final SupabaseLoadService _instance = SupabaseLoadService._internal();
  factory SupabaseLoadService() => _instance;
  SupabaseLoadService._internal();

  SupabaseClient get _client => Supabase.instance.client;

  // Son çekilen aktif ilanlar snapshot'ı (chatbot'un `all` getter'ı için).
  List<Load> _cache = const [];

  @override
  List<Load> get all => List.unmodifiable(_cache);

  Future<List<Load>> _query({
    String? originCity,
    String? destinationCity,
    List<String>? originCities,
    List<String>? destinationCities,
    int limit = 100,
  }) async {
    final nowIso = DateTime.now().toUtc().toIso8601String();
    var query = _client
        .from('loads')
        .select()
        .eq('is_active', true)
        .gt('expires_at', nowIso)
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

    final rows = await query.order('created_at', ascending: false).limit(limit);
    final list = (rows as List)
        .map((r) => Load.fromJson(Map<String, dynamic>.from(r as Map)))
        .toList();
    _cache = list;
    return list;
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
    });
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
