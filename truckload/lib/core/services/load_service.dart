// Yük veri kaynağı soyut arayüzü.
// MockLoadService (offline demo) ve SupabaseLoadService (canlı WhatsApp feed)
// aynı imzayı uygular — çağıran taraf farkı bilmez.

import '../config/data_source_config.dart';
import '../models/load_model.dart';
import 'mock_load_service.dart';
import 'supabase_load_service.dart';

abstract class LoadService {
  /// Konfigürasyona göre aktif implementasyon.
  static LoadService active() {
    return DataSourceConfig.useSupabase
        ? SupabaseLoadService()
        : MockLoadService();
  }

  List<Load> get all;

  Future<List<Load>> getLoads({String? originCity, String? destinationCity});

  Future<List<Load>> getLoadsByOrigin(String originCity);

  Future<List<Load>> getNearbyLoads({
    required List<String> originCities,
    required List<String> destinationCities,
    String? excludeOrigin,
    String? excludeDestination,
  });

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
  });
}
