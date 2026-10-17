// lib/core/services/anti_scraping_service.dart
// Numara Toplama (Scraping) & Bot Saldırılarına Karşı Koruma Servisi.
// - Telefon numaralarını varsayılan olarak maskeler (0506 *** ** 10).
// - Saatlik numara görüntüleme / arama limiti (Rate Limiting) uygular.
// - Botların toplu veri çekmesini ve scraping saldırılarını engeller.

import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';

class AntiScrapingService {
  static final AntiScrapingService _instance = AntiScrapingService._internal();
  factory AntiScrapingService() => _instance;
  AntiScrapingService._internal();

  static const String _kRevealedContacts = 'anti_scraping_reveals';
  static const int kMaxRevealsPerHour = 20;

  // Maskelenmiş telefon numarası üretir: "05061563210" veya "+90 506 156 32 10" -> "0506 *** ** 10"
  String maskPhoneNumber(String raw) {
    var digits = raw.replaceAll(RegExp(r'\D'), '');
    if (digits.startsWith('90') && digits.length >= 12) {
      digits = digits.substring(2);
    } else if (digits.startsWith('0') && digits.length >= 11) {
      digits = digits.substring(1);
    }
    if (digits.length != 10) return '05** *** ** **';

    final operatorCode = digits.substring(0, 3); // 506
    final lastTwo = digits.substring(8, 10);     // 10
    return '0$operatorCode *** ** $lastTwo';
  }

  // Kullanıcının son 1 saat içindeki numara görüntüleme sayısını kontrol eder
  Future<bool> canRevealContact() async {
    final timestamps = await _getValidTimestamps();
    return timestamps.length < kMaxRevealsPerHour;
  }

  // Kalan saatlik hakkı döner
  Future<int> getRemainingQuota() async {
    final timestamps = await _getValidTimestamps();
    final remaining = kMaxRevealsPerHour - timestamps.length;
    return remaining > 0 ? remaining : 0;
  }

  // Yeni bir numara görüntüleme / arama işlemini kaydeder
  Future<bool> recordReveal(String contactIdOrPhone) async {
    final timestamps = await _getValidTimestamps();
    if (timestamps.length >= kMaxRevealsPerHour) {
      return false; // Limit aşıldı
    }

    timestamps.add(DateTime.now().millisecondsSinceEpoch);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kRevealedContacts, jsonEncode(timestamps));
    return true;
  }

  // Son 1 saatten eski kayıtları temizler ve geçerli zaman damgalarını döner
  Future<List<int>> _getValidTimestamps() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_kRevealedContacts);
    if (raw == null || raw.isEmpty) return [];

    try {
      final list = (jsonDecode(raw) as List).cast<int>();
      final oneHourAgo = DateTime.now().subtract(const Duration(hours: 1)).millisecondsSinceEpoch;
      final valid = list.where((ts) => ts > oneHourAgo).toList();

      // Temizlenmiş listeyi kaydet
      if (valid.length != list.length) {
        await prefs.setString(_kRevealedContacts, jsonEncode(valid));
      }
      return valid;
    } catch (_) {
      return [];
    }
  }

  // Test / admin amacıyla limiti sıfırlar
  Future<void> resetLimits() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_kRevealedContacts);
  }
}
