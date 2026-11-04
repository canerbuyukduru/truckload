// lib/core/services/mock_load_service.dart
// Yük servisi yerel belleği — Gerçek veriler için sahte seed verileri temizlenmiştir.

import '../models/load_model.dart';
import 'load_service.dart';

class MockLoadService implements LoadService {
  static final MockLoadService _instance = MockLoadService._internal();
  factory MockLoadService() => _instance;
  MockLoadService._internal();

  final List<Load> _loads = [];

  @override
  List<Load> get all => List.unmodifiable(_loads);

  @override
  Future<List<Load>> getLoads({String? originCity, String? destinationCity}) async {
    return _loads.where((l) {
      if (!l.isActive) return false;
      if (l.expiresAt.isBefore(DateTime.now())) return false;
      if (originCity != null && !_eq(l.originCity, originCity)) return false;
      if (destinationCity != null && !_eq(l.destinationCity, destinationCity)) return false;
      return true;
    }).toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
  }

  @override
  Future<List<Load>> getLoadsByOrigin(String originCity) async {
    return getLoads(originCity: originCity);
  }

  @override
  Future<List<Load>> getNearbyLoads({
    required List<String> originCities,
    required List<String> destinationCities,
    String? excludeOrigin,
    String? excludeDestination,
  }) async {
    return _loads.where((l) {
      if (!l.isActive) return false;
      if (l.expiresAt.isBefore(DateTime.now())) return false;
      final inOrigin = originCities.any((c) => _eq(l.originCity, c));
      final inDest = destinationCities.any((c) => _eq(l.destinationCity, c));
      if (!inOrigin || !inDest) return false;
      final exact = excludeOrigin != null &&
          excludeDestination != null &&
          _eq(l.originCity, excludeOrigin) &&
          _eq(l.destinationCity, excludeDestination);
      return !exact;
    }).toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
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
    final now = DateTime.now();
    _loads.insert(
      0,
      Load(
        id: 'local-${now.microsecondsSinceEpoch}',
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
        source: LoadSource.app,
        rawText: rawText,
        isActive: true,
        expiresAt: now.add(const Duration(hours: 24)),
        createdAt: now,
      ),
    );
  }

  bool _eq(String a, String b) => _norm(a) == _norm(b);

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
