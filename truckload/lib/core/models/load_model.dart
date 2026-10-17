// lib/core/models/load_model.dart
// Yük ilanı için model sınıfı

enum VehicleType { tir, kamyon, kamyonet, kirkayak, minivan, panelvan, frigo, cekici, diger }

enum BodyType { kapali, acik, damper, frigo, tenteli, lowbed, sal, diger }

enum PaymentType { pesin, vadeli, belirtilmemis }

enum LoadSource { app, whatsapp }

class Load {
  final String id;
  final String originCity;
  final String? originDistrict;
  final String destinationCity;
  final String? destinationDistrict;
  final VehicleType? vehicleType;
  final BodyType? bodyType;
  final double? tonnage;
  final String? price;
  final PaymentType paymentType;
  final String contactPhone;              // primary (ilk)
  final List<String> contactPhones;       // tüm numaralar (0+ eleman)
  final String? loadType;                 // yük cinsi: küspe, mısır, palet, dondurma
  final String? pickupDate;               // yükleme zamanı serbest metin
  final LoadSource source;
  final String? rawText;
  final bool isActive;
  final DateTime expiresAt;
  final DateTime createdAt;

  const Load({
    required this.id,
    required this.originCity,
    this.originDistrict,
    required this.destinationCity,
    this.destinationDistrict,
    this.vehicleType,
    this.bodyType,
    this.tonnage,
    this.price,
    this.paymentType = PaymentType.belirtilmemis,
    required this.contactPhone,
    this.contactPhones = const [],
    this.loadType,
    this.pickupDate,
    this.source = LoadSource.app,
    this.rawText,
    this.isActive = true,
    required this.expiresAt,
    required this.createdAt,
  });

  factory Load.fromJson(Map<String, dynamic> json) {
    final phonesRaw = json['contact_phones'];
    final phones = phonesRaw is List
        ? phonesRaw.map((e) => e.toString()).toList()
        : <String>[];
    final primary = (json['contact_phone'] as String?) ?? '';
    final phonesList = phones.isNotEmpty
        ? phones
        : (primary.isNotEmpty ? [primary] : <String>[]);
    return Load(
      id: json['id'] as String,
      originCity: json['origin_city'] as String,
      originDistrict: json['origin_district'] as String?,
      destinationCity: json['destination_city'] as String,
      destinationDistrict: json['destination_district'] as String?,
      vehicleType: _parseVehicleType(json['vehicle_type'] as String?),
      bodyType: _parseBodyType(json['body_type'] as String?),
      tonnage: json['tonnage'] != null
          ? (json['tonnage'] as num).toDouble()
          : null,
      price: json['price'] as String?,
      paymentType: _parsePaymentType(json['payment_type'] as String?),
      contactPhone: primary.isNotEmpty
          ? primary
          : (phonesList.isNotEmpty ? phonesList.first : ''),
      contactPhones: phonesList,
      loadType: json['load_type'] as String?,
      pickupDate: json['pickup_date'] as String?,
      source: json['source'] == 'whatsapp' ? LoadSource.whatsapp : LoadSource.app,
      rawText: json['raw_text'] as String?,
      isActive: json['is_active'] as bool? ?? true,
      expiresAt: DateTime.parse(json['expires_at'] as String),
      createdAt: DateTime.parse(json['created_at'] as String),
    );
  }

  Map<String, dynamic> toJson() => {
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
        'source': source.name,
        'raw_text': rawText,
        'is_active': isActive,
        'expires_at': expiresAt.toIso8601String(),
        'created_at': createdAt.toIso8601String(),
      };

  // Kullanıcı dostu araç tipi etiketi
  String get vehicleTypeLabel {
    switch (vehicleType) {
      case VehicleType.tir:
        return 'TIR';
      case VehicleType.kamyon:
        return 'Kamyon';
      case VehicleType.kamyonet:
        return 'Kamyonet';
      case VehicleType.kirkayak:
        return 'Kırkayak';
      case VehicleType.minivan:
        return 'Minivan';
      case VehicleType.panelvan:
        return 'Panelvan';
      case VehicleType.frigo:
        return 'Frigo';
      case VehicleType.cekici:
        return 'Çekici';
      default:
        return 'Araç';
    }
  }

  // Kullanıcı dostu kasa tipi etiketi
  String get bodyTypeLabel {
    switch (bodyType) {
      case BodyType.kapali:
        return 'Kapalı Kasa';
      case BodyType.acik:
        return 'Açık Kasa';
      case BodyType.damper:
        return 'Damper';
      case BodyType.frigo:
        return 'Frigo';
      case BodyType.tenteli:
        return 'Tenteli';
      case BodyType.lowbed:
        return 'Lowbed';
      case BodyType.sal:
        return 'Sal Dorse';
      default:
        return 'Kasa Belirtilmemiş';
    }
  }

  // İlan ne kadar önce paylaşıldı (ör: "15 dk önce", "2 saat önce")
  String get timeAgo {
    final diff = DateTime.now().difference(createdAt);
    if (diff.inMinutes < 60) {
      return '${diff.inMinutes} dk önce';
    } else if (diff.inHours < 24) {
      return '${diff.inHours} saat önce';
    } else {
      return '${diff.inDays} gün önce';
    }
  }

  static VehicleType? _parseVehicleType(String? value) {
    if (value == null) return null;
    final v = value.trim().toLowerCase();
    if (v == 'tir' || v == 'tır') return VehicleType.tir;
    if (v == 'kamyon') return VehicleType.kamyon;
    if (v == 'kamyonet') return VehicleType.kamyonet;
    if (v == 'kirkayak' || v == 'kırkayak') return VehicleType.kirkayak;
    if (v == 'minivan') return VehicleType.minivan;
    if (v == 'panelvan') return VehicleType.panelvan;
    if (v == 'frigo') return VehicleType.frigo;
    if (v == 'cekici' || v == 'çekici') return VehicleType.cekici;
    return VehicleType.values.where((e) => e.name == v).firstOrNull;
  }

  static BodyType? _parseBodyType(String? value) {
    if (value == null) return null;
    return BodyType.values.where((e) => e.name == value).firstOrNull;
  }

  static PaymentType _parsePaymentType(String? value) {
    if (value == null) return PaymentType.belirtilmemis;
    return PaymentType.values
        .where((e) => e.name == value)
        .firstOrNull ?? PaymentType.belirtilmemis;
  }
}
