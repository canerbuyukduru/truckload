// lib/core/services/mock_load_service.dart
// Supabase boşken kullanılan sahte yük verisi.
// TODO: Supabase'e gerçek veri eklendiğinde SupabaseService'e geçiş yapılabilir.

import '../models/load_model.dart';
import 'load_service.dart';

class MockLoadService implements LoadService {
  static final MockLoadService _instance = MockLoadService._internal();
  factory MockLoadService() => _instance;
  MockLoadService._internal();

  final List<Load> _loads = _seed();

  @override
  List<Load> get all => List.unmodifiable(_loads);

  @override
  Future<List<Load>> getLoads({String? originCity, String? destinationCity}) async {
    await Future.delayed(const Duration(milliseconds: 200));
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
    await Future.delayed(const Duration(milliseconds: 150));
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

  static List<Load> _seed() {
    final now = DateTime.now();
    Load make({
      required String id,
      required String origin,
      String? originDistrict,
      required String dest,
      String? destDistrict,
      VehicleType? vt,
      BodyType? bt,
      double? ton,
      String? price,
      PaymentType pt = PaymentType.belirtilmemis,
      required String phone,
      LoadSource src = LoadSource.app,
      required int minutesAgo,
    }) {
      final created = now.subtract(Duration(minutes: minutesAgo));
      return Load(
        id: id,
        originCity: origin,
        originDistrict: originDistrict,
        destinationCity: dest,
        destinationDistrict: destDistrict,
        vehicleType: vt,
        bodyType: bt,
        tonnage: ton,
        price: price,
        paymentType: pt,
        contactPhone: phone,
        source: src,
        isActive: true,
        expiresAt: created.add(const Duration(hours: 24)),
        createdAt: created,
      );
    }

    return [
      make(
        id: 'm1',
        origin: 'Adana',
        originDistrict: 'Ceyhan',
        dest: 'Konya',
        vt: VehicleType.tir,
        bt: BodyType.tenteli,
        ton: 24,
        price: '18.000 TL',
        pt: PaymentType.pesin,
        phone: '05321112233',
        minutesAgo: 12,
      ),
      make(
        id: 'm2',
        origin: 'İstanbul',
        originDistrict: 'Tuzla',
        dest: 'Ankara',
        vt: VehicleType.tir,
        bt: BodyType.kapali,
        ton: 22,
        price: '15.500 TL',
        pt: PaymentType.vadeli,
        phone: '05334445566',
        minutesAgo: 25,
      ),
      make(
        id: 'm3',
        origin: 'Mersin',
        dest: 'Gaziantep',
        vt: VehicleType.kamyon,
        bt: BodyType.acik,
        ton: 12,
        price: '9.000 TL',
        pt: PaymentType.pesin,
        phone: '05442223344',
        src: LoadSource.whatsapp,
        minutesAgo: 40,
      ),
      make(
        id: 'm4',
        origin: 'İzmir',
        originDistrict: 'Aliağa',
        dest: 'Bursa',
        vt: VehicleType.tir,
        bt: BodyType.frigo,
        ton: 20,
        price: '14.000 TL',
        pt: PaymentType.pesin,
        phone: '05051112233',
        minutesAgo: 60,
      ),
      make(
        id: 'm5',
        origin: 'Konya',
        dest: 'Adana',
        vt: VehicleType.tir,
        bt: BodyType.tenteli,
        ton: 25,
        price: '16.500 TL',
        phone: '05356667788',
        minutesAgo: 90,
      ),
      make(
        id: 'm6',
        origin: 'Ankara',
        originDistrict: 'Sincan',
        dest: 'İstanbul',
        destDistrict: 'Hadımköy',
        vt: VehicleType.tir,
        bt: BodyType.kapali,
        ton: 24,
        price: '15.000 TL',
        pt: PaymentType.vadeli,
        phone: '05467778899',
        minutesAgo: 120,
      ),
      make(
        id: 'm7',
        origin: 'Gaziantep',
        dest: 'İstanbul',
        vt: VehicleType.tir,
        bt: BodyType.tenteli,
        ton: 26,
        price: '22.000 TL',
        pt: PaymentType.pesin,
        phone: '05559991122',
        src: LoadSource.whatsapp,
        minutesAgo: 150,
      ),
      make(
        id: 'm8',
        origin: 'Kayseri',
        dest: 'İzmir',
        vt: VehicleType.tir,
        bt: BodyType.kapali,
        ton: 22,
        price: '19.500 TL',
        phone: '05363334455',
        minutesAgo: 180,
      ),
      make(
        id: 'm9',
        origin: 'Bursa',
        originDistrict: 'İnegöl',
        dest: 'Antalya',
        vt: VehicleType.tir,
        bt: BodyType.tenteli,
        ton: 20,
        price: '17.000 TL',
        pt: PaymentType.pesin,
        phone: '05372223344',
        minutesAgo: 220,
      ),
      make(
        id: 'm10',
        origin: 'Antalya',
        dest: 'Ankara',
        vt: VehicleType.tir,
        bt: BodyType.frigo,
        ton: 22,
        price: '18.500 TL',
        phone: '05304445566',
        minutesAgo: 260,
      ),
      make(
        id: 'm11',
        origin: 'Samsun',
        dest: 'İstanbul',
        vt: VehicleType.kamyon,
        bt: BodyType.acik,
        ton: 15,
        price: '12.000 TL',
        pt: PaymentType.vadeli,
        phone: '05411112233',
        minutesAgo: 300,
      ),
      make(
        id: 'm12',
        origin: 'Trabzon',
        dest: 'Ankara',
        vt: VehicleType.tir,
        bt: BodyType.frigo,
        ton: 24,
        price: '20.000 TL',
        pt: PaymentType.pesin,
        phone: '05423334455',
        minutesAgo: 360,
      ),
      make(
        id: 'm13',
        origin: 'Mersin',
        originDistrict: 'Tarsus',
        dest: 'İstanbul',
        vt: VehicleType.tir,
        bt: BodyType.tenteli,
        ton: 25,
        price: '21.000 TL',
        phone: '05435556677',
        src: LoadSource.whatsapp,
        minutesAgo: 420,
      ),
      make(
        id: 'm14',
        origin: 'Hatay',
        dest: 'İzmir',
        vt: VehicleType.tir,
        bt: BodyType.tenteli,
        ton: 24,
        price: '20.500 TL',
        phone: '05447778899',
        minutesAgo: 480,
      ),
      make(
        id: 'm15',
        origin: 'Denizli',
        dest: 'İstanbul',
        vt: VehicleType.tir,
        bt: BodyType.kapali,
        ton: 22,
        price: '17.500 TL',
        pt: PaymentType.pesin,
        phone: '05451112233',
        minutesAgo: 540,
      ),
      make(
        id: 'm16',
        origin: 'Eskişehir',
        dest: 'İstanbul',
        vt: VehicleType.kamyon,
        bt: BodyType.acik,
        ton: 14,
        price: '10.000 TL',
        phone: '05463334455',
        minutesAgo: 600,
      ),
      make(
        id: 'm17',
        origin: 'Balıkesir',
        dest: 'İstanbul',
        vt: VehicleType.tir,
        bt: BodyType.tenteli,
        ton: 22,
        phone: '05475556677',
        minutesAgo: 660,
      ),
      make(
        id: 'm18',
        origin: 'Sakarya',
        dest: 'İzmir',
        vt: VehicleType.tir,
        bt: BodyType.kapali,
        ton: 24,
        price: '18.000 TL',
        pt: PaymentType.pesin,
        phone: '05481112233',
        minutesAgo: 720,
      ),
      make(
        id: 'm19',
        origin: 'Kocaeli',
        originDistrict: 'Gebze',
        dest: 'Adana',
        vt: VehicleType.tir,
        bt: BodyType.kapali,
        ton: 25,
        price: '23.000 TL',
        pt: PaymentType.pesin,
        phone: '05493334455',
        minutesAgo: 780,
      ),
      make(
        id: 'm20',
        origin: 'Malatya',
        dest: 'İstanbul',
        vt: VehicleType.tir,
        bt: BodyType.frigo,
        ton: 24,
        price: '22.500 TL',
        phone: '05505556677',
        src: LoadSource.whatsapp,
        minutesAgo: 840,
      ),
    ];
  }
}
