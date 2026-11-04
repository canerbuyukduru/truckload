// lib/core/services/sms_protection_service.dart
// SMS Maliyeti & "SMS Bombing" Koruması Servisi.
// - 60 saniyelik zorunlu bekleme (cooldown) süresi.
// - Telefon numarası başına günlük maksimum 4 SMS kotası.
// - Cihaz başına günlük maksimum 8 SMS kotası.
// - Hızlı ardışık denemelerde 15 dakikalık dondurma (Freeze/Backoff).

import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';

class SmsProtectionResult {
  final bool allowed;
  final String? errorMessage;
  final int? cooldownSecondsRemaining;

  const SmsProtectionResult({
    required this.allowed,
    this.errorMessage,
    this.cooldownSecondsRemaining,
  });
}

class SmsProtectionService {
  static final SmsProtectionService _instance = SmsProtectionService._internal();
  factory SmsProtectionService() => _instance;
  SmsProtectionService._internal();

  static const String _kSmsHistory = 'sms_protection_history';
  static const String _kFreezeUntil = 'sms_freeze_until';

  static const int kMinCooldownSeconds = 60;
  static const int kMaxSmsPerPhoneDaily = 4;
  static const int kMaxSmsPerDeviceDaily = 8;
  static const int kFreezeMinutes = 15;

  /// Test aşamasında SMS limitlerini kaldırmak için bayrak.
  /// false olduğunda tüm limit kontrolleri ve dondurmalar devre dışı kalır.
  static bool isLimitEnabled = false;

  // SMS gönderilip gönderilemeyeceğini denetler
  Future<SmsProtectionResult> canSendSms(String phone) async {
    final prefs = await SharedPreferences.getInstance();

    // Test modunda limitler kapalı — eski dondurma ve geçmiş kayıtlarını da temizle
    if (!isLimitEnabled) {
      await prefs.remove(_kFreezeUntil);
      await prefs.remove(_kSmsHistory);
      return const SmsProtectionResult(allowed: true);
    }

    final now = DateTime.now().millisecondsSinceEpoch;

    // 1. Dondurma kontrolü (Freeze)
    final freezeUntil = prefs.getInt(_kFreezeUntil) ?? 0;
    if (now < freezeUntil) {
      final remainingMin = ((freezeUntil - now) / (60 * 1000)).ceil();
      return SmsProtectionResult(
        allowed: false,
        errorMessage: 'Çok fazla SMS denemesi yapıldı. Güvenliğiniz için lütfen $remainingMin dakika bekleyin.',
      );
    }

    final normalized = phone.replaceAll(RegExp(r'\D'), '');
    final history = await _getValidHistory();

    // 2. Numara başına günlük limit (Son 24 saatte max 4)
    final phoneCount = history.where((e) => e['phone'] == normalized).length;
    if (phoneCount >= kMaxSmsPerPhoneDaily) {
      // 15 dk dondurma tetikle
      await prefs.setInt(_kFreezeUntil, now + (kFreezeMinutes * 60 * 1000));
      return const SmsProtectionResult(
        allowed: false,
        errorMessage: 'Bu numara için günlük SMS doğrulama limitine (4 SMS) ulaşıldı. Güvenlik nedeniyle işlem 15 dakika donduruldu.',
      );
    }

    // 3. Cihaz geneli günlük limit (Son 24 saatte max 8)
    if (history.length >= kMaxSmsPerDeviceDaily) {
      await prefs.setInt(_kFreezeUntil, now + (kFreezeMinutes * 60 * 1000));
      return const SmsProtectionResult(
        allowed: false,
        errorMessage: 'Bu cihazdan günlük maksimum SMS sınırına (8 SMS) ulaşıldı. Lütfen yarın tekrar deneyin.',
      );
    }

    // 4. Cooldown kontrolü (Aynı numaraya son 60 sn içinde atıldı mı?)
    final lastPhoneEntry = history
        .where((e) => e['phone'] == normalized)
        .map((e) => e['ts'] as int)
        .fold<int>(0, (max, ts) => ts > max ? ts : max);

    if (lastPhoneEntry > 0) {
      final elapsedSec = ((now - lastPhoneEntry) / 1000).floor();
      if (elapsedSec < kMinCooldownSeconds) {
        final remaining = kMinCooldownSeconds - elapsedSec;
        return SmsProtectionResult(
          allowed: false,
          errorMessage: 'Lütfen tekrar kod istemeden önce $remaining saniye bekleyin.',
          cooldownSecondsRemaining: remaining,
        );
      }
    }

    return const SmsProtectionResult(allowed: true);
  }

  // Başarılı SMS gönderimini kaydeder
  Future<void> recordSmsSent(String phone) async {
    if (!isLimitEnabled) return;
    final prefs = await SharedPreferences.getInstance();
    final normalized = phone.replaceAll(RegExp(r'\D'), '');
    final history = await _getValidHistory();

    history.add({
      'phone': normalized,
      'ts': DateTime.now().millisecondsSinceEpoch,
    });

    await prefs.setString(_kSmsHistory, jsonEncode(history));
  }

  // Son 24 saatin kayıtlarını tutar, eskileri temizler
  Future<List<Map<String, dynamic>>> _getValidHistory() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_kSmsHistory);
    if (raw == null || raw.isEmpty) return [];

    try {
      final list = (jsonDecode(raw) as List).cast<Map<String, dynamic>>();
      final twentyFourHoursAgo =
          DateTime.now().subtract(const Duration(hours: 24)).millisecondsSinceEpoch;

      final valid = list.where((item) => (item['ts'] as int) > twentyFourHoursAgo).toList();
      if (valid.length != list.length) {
        await prefs.setString(_kSmsHistory, jsonEncode(valid));
      }
      return valid;
    } catch (_) {
      return [];
    }
  }

  // Test amacıyla korumayı sıfırlar
  Future<void> resetHistory() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_kSmsHistory);
    await prefs.remove(_kFreezeUntil);
  }
}
