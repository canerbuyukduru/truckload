// lib/core/services/chat_intent_service.dart
// Chatbot niyet çözümleyicisi — kullanıcı mesajını yapılandırılmış bir niyete çevirir.
// Harici LLM olmadığında bile "AI gibi" his vermek için birden çok kalıp,
// filtre, karşılaştırma ve konteksti yakalar.

import '../models/city_model.dart';
import '../models/load_model.dart';
import 'city_service.dart';

enum ChatIntent {
  greet,
  thanks,
  help,
  goodbye,
  nearby,
  routeSearch,      // iki il
  originSearch,     // tek il
  destinationSearch,// "Konya'ya yük"
  cheapest,
  latest,
  stats,
  filter,           // TIR / frigo / peşin gibi
  setReturnAlarm,   // "Dönüş alarmı kur", "Bursa'ya alarm kur"
  smallTalk,
  unknown,
}

class ChatQuery {
  final ChatIntent intent;
  final City? origin;
  final City? destination;
  final VehicleType? vehicle;
  final BodyType? body;
  final PaymentType? payment;
  final double? maxTonnage;
  final double? minTonnage;
  final String? rawText;

  const ChatQuery({
    required this.intent,
    this.origin,
    this.destination,
    this.vehicle,
    this.body,
    this.payment,
    this.maxTonnage,
    this.minTonnage,
    this.rawText,
  });
}

class ChatIntentService {
  final CityService _cities = CityService();

  ChatQuery parse(String text, {ChatQuery? previous}) {
    final raw = text.trim();
    final lower = _normalize(raw);

    // Selamlaşma
    if (_matchAny(lower, [
      'merhaba', 'selam', 'selamun aleykum', 'selamin', 'hey',
      'iyi gunler', 'iyi aksamlar', 'gunaydin', 'kolay gelsin',
    ])) {
      return const ChatQuery(intent: ChatIntent.greet);
    }

    // Teşekkür
    if (_matchAny(lower, [
      'tesekkur', 'sagol', 'sağol', 'sagolun', 'tskler', 'thanks', 'eyv',
      'sagolasin', 'eline saglik', 'harikasin',
    ])) {
      return const ChatQuery(intent: ChatIntent.thanks);
    }

    // Vedalaşma
    if (_matchAny(lower, [
      'gorusuruz', 'hosca kal', 'guley', 'gule gule', 'bay', 'kaptim',
    ])) {
      return const ChatQuery(intent: ChatIntent.goodbye);
    }

    // Yardım
    if (_matchAny(lower, [
      'yardim', 'yardım', 'nasil kullan', 'ne yapabilir', 'komut', 'ozellik',
      'ne yapiyor', 'ne yaparsin', 'menu',
    ])) {
      return const ChatQuery(intent: ChatIntent.help);
    }

    // Dönüş Alarmı Kur
    if (_matchAny(lower, [
      'donus alarmi', 'dönüş alarmı', 'alarm kur', 'alarmi kur', 'alarm olustur',
      'donus yuku alarmi', 'dönüş yükü alarmı', 'donus icin alarm', 'dönüş için alarm',
      'bana haber ver', 'yeni yuk bildirim', 'yeni yük bildirim', 'alarm',
    ])) {
      final cities = _cities.findCitiesInText(raw);
      return ChatQuery(
        intent: ChatIntent.setReturnAlarm,
        origin: cities.isNotEmpty ? cities[0] : previous?.origin,
        destination: cities.length > 1 ? cities[1] : previous?.destination,
        rawText: raw,
      );
    }

    // Yakınımdaki
    if (_matchAny(lower, [
      'yakin', 'yakinimda', 'yakınım', 'konum', 'bulundugum', 'buradaki',
      'yakinimdaki', 'gps',
    ])) {
      return const ChatQuery(intent: ChatIntent.nearby);
    }

    // En ucuz / en pahalı
    if (_matchAny(lower, ['en ucuz', 'ucuz olan', 'ucuz yuk', 'en pahali', 'en pahalı'])) {
      final base = _parseFilters(lower);
      final cities = _cities.findCitiesInText(raw);
      return ChatQuery(
        intent: ChatIntent.cheapest,
        origin: cities.isNotEmpty ? cities[0] : previous?.origin,
        destination: cities.length > 1 ? cities[1] : previous?.destination,
        vehicle: base.vehicle,
        body: base.body,
        payment: base.payment,
        rawText: raw,
      );
    }

    // En yeni / son
    if (_matchAny(lower, [
      'en yeni', 'son ilan', 'yeni yuk', 'yeni ilan', 'bugun', 'bugün',
      'son gelen', 'son eklenen',
    ])) {
      final base = _parseFilters(lower);
      final cities = _cities.findCitiesInText(raw);
      return ChatQuery(
        intent: ChatIntent.latest,
        origin: cities.isNotEmpty ? cities[0] : previous?.origin,
        destination: cities.length > 1 ? cities[1] : previous?.destination,
        vehicle: base.vehicle,
        body: base.body,
        payment: base.payment,
        rawText: raw,
      );
    }

    // İstatistik
    if (_matchAny(lower, [
      'kac yuk', 'kaç yük', 'toplam yuk', 'kac ilan', 'kaç ilan',
      'sayisi', 'sayısı', 'kac tane', 'kaç tane',
    ])) {
      final cities = _cities.findCitiesInText(raw);
      return ChatQuery(
        intent: ChatIntent.stats,
        origin: cities.isNotEmpty ? cities[0] : null,
        destination: cities.length > 1 ? cities[1] : null,
        rawText: raw,
      );
    }

    // İl adı bul
    final foundCities = _cities.findCitiesInText(raw);
    final filters = _parseFilters(lower);

    // "X'e" / "X'ye" / "-ya" / "varış" → destination-only
    final onlyDestKeyword = _matchAny(lower, ['gidiyor', 'varan', 'inen', 'gidilecek']);

    if (foundCities.length >= 2) {
      return ChatQuery(
        intent: ChatIntent.routeSearch,
        origin: foundCities[0],
        destination: foundCities[1],
        vehicle: filters.vehicle,
        body: filters.body,
        payment: filters.payment,
        maxTonnage: filters.maxTonnage,
        minTonnage: filters.minTonnage,
        rawText: raw,
      );
    }
    if (foundCities.length == 1) {
      if (onlyDestKeyword) {
        return ChatQuery(
          intent: ChatIntent.destinationSearch,
          destination: foundCities[0],
          vehicle: filters.vehicle,
          body: filters.body,
          payment: filters.payment,
          rawText: raw,
        );
      }
      return ChatQuery(
        intent: ChatIntent.originSearch,
        origin: foundCities[0],
        destination: previous?.destination,
        vehicle: filters.vehicle,
        body: filters.body,
        payment: filters.payment,
        maxTonnage: filters.maxTonnage,
        minTonnage: filters.minTonnage,
        rawText: raw,
      );
    }

    // İl yok ama filtre var → önceki güzergaha uygula
    if ((filters.vehicle != null ||
            filters.body != null ||
            filters.payment != null) &&
        (previous?.origin != null || previous?.destination != null)) {
      return ChatQuery(
        intent: ChatIntent.filter,
        origin: previous?.origin,
        destination: previous?.destination,
        vehicle: filters.vehicle,
        body: filters.body,
        payment: filters.payment,
        rawText: raw,
      );
    }

    // Small talk (kısa & anlamlı ifadeler)
    if (raw.length <= 30 && lower.split(' ').length <= 4) {
      return ChatQuery(intent: ChatIntent.smallTalk, rawText: raw);
    }

    return ChatQuery(intent: ChatIntent.unknown, rawText: raw);
  }

  _Filters _parseFilters(String lower) {
    VehicleType? vehicle;
    BodyType? body;
    PaymentType? payment;
    double? maxTon;
    double? minTon;

    if (_matchAny(lower, ['tir', 'tır'])) vehicle = VehicleType.tir;
    if (_matchAny(lower, ['kamyon'])) vehicle = VehicleType.kamyon;
    if (_matchAny(lower, ['kamyonet'])) vehicle = VehicleType.kamyonet;
    if (_matchAny(lower, ['cekici', 'çekici'])) vehicle = VehicleType.cekici;

    if (_matchAny(lower, ['tenteli', 'tente'])) body = BodyType.tenteli;
    if (_matchAny(lower, ['kapali', 'kapalı'])) body = BodyType.kapali;
    if (_matchAny(lower, ['acik', 'açık kasa'])) body = BodyType.acik;
    if (_matchAny(lower, ['frigo', 'soğutuc', 'soguk'])) body = BodyType.frigo;
    if (_matchAny(lower, ['damper'])) body = BodyType.damper;
    if (_matchAny(lower, ['lowbed', 'low bed'])) body = BodyType.lowbed;

    if (_matchAny(lower, ['pesin', 'peşin'])) payment = PaymentType.pesin;
    if (_matchAny(lower, ['vadeli', 'vade'])) payment = PaymentType.vadeli;

    // "10 ton", "20 tondan az", "15 ton üstü"
    final tonRe = RegExp(r'(\d{1,3})\s*ton');
    final match = tonRe.firstMatch(lower);
    if (match != null) {
      final n = double.tryParse(match.group(1)!);
      if (n != null) {
        if (lower.contains('az') || lower.contains('altin') || lower.contains('kucuk')) {
          maxTon = n;
        } else if (lower.contains('ustu') || lower.contains('fazla') || lower.contains('buyuk')) {
          minTon = n;
        } else {
          // yaklaşık eşleşme aralığı
          minTon = n - 2;
          maxTon = n + 2;
        }
      }
    }

    return _Filters(vehicle, body, payment, minTon, maxTon);
  }

  bool _matchAny(String text, List<String> keywords) {
    for (final k in keywords) {
      if (text.contains(_normalize(k))) return true;
    }
    return false;
  }

  String _normalize(String s) => s
      .toLowerCase()
      .replaceAll('ı', 'i')
      .replaceAll('ş', 's')
      .replaceAll('ğ', 'g')
      .replaceAll('ü', 'u')
      .replaceAll('ö', 'o')
      .replaceAll('ç', 'c')
      .replaceAll("'", '')
      .replaceAll('"', '')
      .trim();
}

class _Filters {
  final VehicleType? vehicle;
  final BodyType? body;
  final PaymentType? payment;
  final double? minTonnage;
  final double? maxTonnage;
  const _Filters(this.vehicle, this.body, this.payment, this.minTonnage, this.maxTonnage);
}
