// test/security_services_test.dart
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:truckload/core/services/anti_scraping_service.dart';
import 'package:truckload/core/services/sms_protection_service.dart';
import 'package:truckload/core/services/auth_service.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('AntiScrapingService Tests', () {
    final service = AntiScrapingService();

    test('maskPhoneNumber properly masks 10-digit and 11-digit Turkish phone numbers', () {
      expect(service.maskPhoneNumber('05061563210'), '0506 *** ** 10');
      expect(service.maskPhoneNumber('5061563210'), '0506 *** ** 10');
      expect(service.maskPhoneNumber('+90 506 156 32 10'), '0506 *** ** 10');
      expect(service.maskPhoneNumber('123'), '05** *** ** **');
    });

    test('rate limiter permits up to 20 reveals per hour', () async {
      await service.resetLimits();
      expect(await service.canRevealContact(), isTrue);
      expect(await service.getRemainingQuota(), 20);

      for (var i = 0; i < 20; i++) {
        final recorded = await service.recordReveal('contact_$i');
        expect(recorded, isTrue);
      }

      expect(await service.canRevealContact(), isFalse);
      expect(await service.getRemainingQuota(), 0);

      // 21st attempt should be rejected
      final rejected = await service.recordReveal('contact_21');
      expect(rejected, isFalse);
    });
  });

  group('SmsProtectionService Tests', () {
    final smsService = SmsProtectionService();

    setUp(() {
      SmsProtectionService.isLimitEnabled = true;
    });

    tearDown(() {
      SmsProtectionService.isLimitEnabled = false;
    });

    test('enforces 60-second cooldown between consecutive SMS requests', () async {
      await smsService.resetHistory();
      const phone = '05061234567';

      final first = await smsService.canSendSms(phone);
      expect(first.allowed, isTrue);

      await smsService.recordSmsSent(phone);

      // Immediate second request must be blocked by cooldown
      final second = await smsService.canSendSms(phone);
      expect(second.allowed, isFalse);
      expect(second.errorMessage, contains('Lütfen'));
      expect(second.cooldownSecondsRemaining, greaterThan(0));
    });

    test('enforces max 4 SMS per day per phone', () async {
      await smsService.resetHistory();
      const phone = '05321112233';

      for (var i = 0; i < 4; i++) {
        await smsService.recordSmsSent(phone);
      }

      final result = await smsService.canSendSms(phone);
      expect(result.allowed, isFalse);
      expect(result.errorMessage, contains('günlük SMS doğrulama limitine'));
    });

    test('when isLimitEnabled is false, all requests are allowed immediately', () async {
      SmsProtectionService.isLimitEnabled = false;
      const phone = '05321112233';
      for (var i = 0; i < 10; i++) {
        final res = await smsService.canSendSms(phone);
        expect(res.allowed, isTrue);
        await smsService.recordSmsSent(phone);
      }
    });
  });

  group('AuthService Verification & Return Alarms Tests', () {
    final auth = AuthService();

    test('can save carrier verification and retrieve status', () async {
      await auth.saveCarrierVerification(
        plate: '34 ABC 123',
        kDoc: 'K1.34.9999',
        srcDoc: 'SRC4-5555',
      );

      expect(auth.isCarrierVerified, isTrue);
      expect(auth.plateNumber, '34 ABC 123');
      expect(auth.kDocNumber, 'K1.34.9999');
      expect(auth.srcDocNumber, 'SRC4-5555');
    });

    test('can add, check, and remove return alarms', () async {
      const route = 'Ankara ➔ İstanbul';
      expect(auth.hasReturnAlarm(route), isFalse);

      final added = await auth.addReturnAlarm(route);
      expect(added, isTrue);
      expect(auth.hasReturnAlarm(route), isTrue);
      expect(auth.returnAlarms, contains(route));

      await auth.removeReturnAlarm(route);
      expect(auth.hasReturnAlarm(route), isFalse);
      expect(auth.returnAlarms, isNot(contains(route)));
    });
  });
}
