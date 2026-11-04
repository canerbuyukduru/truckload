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

  /// İlanın aciliyet durumu (acil yük, hemen yükleme, bugün vb.)
  bool get isUrgent {
    final pDate = pickupDate?.toLowerCase() ?? '';
    if (pDate.contains('acil') ||
        pDate.contains('hemen') ||
        pDate.contains('bugün') ||
        pDate.contains('bugun')) {
      return true;
    }
    final lType = loadType?.toLowerCase() ?? '';
    if (lType.contains('acil')) {
      return true;
    }
    final text = rawText?.toLowerCase() ?? '';
    if (RegExp(
      r'\b(acil|acildir|acill|hemen\s+y[uü]kleme|saatli|yetis|yetiş)\b',
      caseSensitive: false,
    ).hasMatch(text)) {
      return true;
    }
    return false;
  }

  /// İlanla ilişkili tüm geçerli telefon numaraları (tekrarsız ve temiz)
  List<String> get allPhones {
    final set = <String>{};

    void addPhone(String? raw) {
      if (raw == null) return;
      final parts = raw.split(RegExp(r'[/,;\s|]+'));
      for (final p in parts) {
        final digits = p.replaceAll(RegExp(r'\D'), '');
        String? clean;
        if (digits.length == 11 && digits.startsWith('05')) {
          clean = digits;
        } else if (digits.length == 10 && digits.startsWith('5')) {
          clean = '0$digits';
        } else if (digits.length == 12 && digits.startsWith('905')) {
          clean = '0${digits.substring(2)}';
        }
        if (clean != null && clean.length == 11) {
          set.add(clean);
        }
      }
    }

    // 1. contactPhones listesindeki numaralar
    for (final ph in contactPhones) {
      addPhone(ph);
    }

    // 2. primary contactPhone
    addPhone(contactPhone);

    // 3. rawText içindeki tüm Türkiye cep numaraları (05xx ...)
    if (rawText != null) {
      final matches = RegExp(
        r'(?:(?:\+?90)|0)?\s*(5\d{2})[\s.-]*(\d{3})[\s.-]*(\d{2})[\s.-]*(\d{2})',
      ).allMatches(rawText!);
      for (final m in matches) {
        final formatted =
            '0${m.group(1)}${m.group(2)}${m.group(3)}${m.group(4)}';
        if (formatted.length == 11) {
          set.add(formatted);
        }
      }
    }

    final list = set.toList();
    if (list.isNotEmpty) return list;
    if (contactPhone.isNotEmpty) return [contactPhone];
    return const [];
  }

  /// WhatsApp / İlan mesajının hiçbir kesintiye uğramamış tam orijinal hali
  String get originalRawText {
    if (rawText != null && rawText!.trim().isNotEmpty) {
      return rawText!.trim();
    }
    return relevantRawText;
  }

  /// Eğer rawText içinde birden fazla ilan varsa (toplu WhatsApp mesajı),
  /// sadece bu ilana (kalkış veya varış) ait satırları ve irtibat bilgisini kesip getirir.
  String get relevantRawText {
    if (rawText == null || rawText!.trim().isEmpty) return '';
    final text = rawText!.trim();

    final lines = text
        .split(RegExp(r'\r?\n'))
        .map((l) => l.trim())
        .where((l) => l.isNotEmpty)
        .toList();

    if (lines.length <= 2) {
      return text;
    }

    final oNorm = _norm(originCity);
    final dNorm = _norm(destinationCity);
    final oDist = originDistrict != null ? _norm(originDistrict!) : '';
    final dDist = destinationDistrict != null ? _norm(destinationDistrict!) : '';

    final matchingLines = <String>[];
    final contactLines = <String>[];

    for (final line in lines) {
      final lineNorm = _norm(line);
      final hasOrigin = (oNorm.isNotEmpty && lineNorm.contains(oNorm)) ||
          (oDist.isNotEmpty && lineNorm.contains(oDist));
      final hasDest = (dNorm.isNotEmpty && lineNorm.contains(dNorm)) ||
          (dDist.isNotEmpty && lineNorm.contains(dDist));

      if (hasOrigin || hasDest) {
        matchingLines.add(line);
      } else {
        // İletişim / telefon satırları (örn: İrtibat, Tel, 05xx)
        final isContact = lineNorm.contains('tel') ||
            lineNorm.contains('irtibat') ||
            lineNorm.contains('iletisim') ||
            lineNorm.contains('ara') ||
            RegExp(r'(?:0?5\d{2})[\s.-]*\d{3}').hasMatch(line);
        if (isContact) {
          contactLines.add(line);
        }
      }
    }

    // Eğer bu ilana ait satırlar bulunduysa ve tüm mesajdan daha az satır içeriyorsa
    if (matchingLines.isNotEmpty && matchingLines.length < lines.length) {
      return [...matchingLines, ...contactLines].join('\n');
    }

    return text;
  }

  static String _norm(String s) => s
      .toLowerCase()
      .replaceAll('ı', 'i')
      .replaceAll('ş', 's')
      .replaceAll('ğ', 'g')
      .replaceAll('ü', 'u')
      .replaceAll('ö', 'o')
      .replaceAll('ç', 'c')
      .trim();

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
