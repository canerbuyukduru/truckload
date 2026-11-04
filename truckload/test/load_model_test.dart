import 'package:flutter_test/flutter_test.dart';
import 'package:truckload/core/models/load_model.dart';

void main() {
  group('Load Model Multi-Phone and Raw Text Slicing Tests', () {
    test('allPhones collects primary, contactPhones, and phones from rawText without duplicates', () {
      final load = Load(
        id: 'test-1',
        originCity: 'Hatay',
        destinationCity: 'Ordu',
        contactPhone: '05321112233 / 05423334455',
        contactPhones: ['05321112233', '05556667788'],
        rawText: 'Hatay Ordu damper tır. İletişim: 05051234567',
        expiresAt: DateTime.now().add(const Duration(days: 1)),
        createdAt: DateTime.now(),
      );

      final phones = load.allPhones;
      expect(phones.contains('05321112233'), isTrue);
      expect(phones.contains('05423334455'), isTrue);
      expect(phones.contains('05556667788'), isTrue);
      expect(phones.contains('05051234567'), isTrue);
      expect(phones.length, 4);
    });

    test('relevantRawText extracts only the lines relevant to this load from multi-load text', () {
      const multiLoadMessage = '''
*GÜNCEL YÜKLER*
1) Hatay -> Ordu 13.60 damper 25 ton
2) Mersin -> Konya açık kamyon 15 ton
3) Bursa -> İstanbul frigo
İrtibat: 0532 111 22 33 / 0542 333 44 55
''';

      final load = Load(
        id: 'test-2',
        originCity: 'Hatay',
        destinationCity: 'Ordu',
        contactPhone: '05321112233',
        rawText: multiLoadMessage,
        expiresAt: DateTime.now().add(const Duration(days: 1)),
        createdAt: DateTime.now(),
      );

      final sliced = load.relevantRawText;
      expect(sliced.contains('Hatay -> Ordu'), isTrue);
      expect(sliced.contains('İrtibat: 0532 111 22 33 / 0542 333 44 55'), isTrue);
      expect(sliced.contains('Mersin -> Konya'), isFalse);
      expect(sliced.contains('Bursa -> İstanbul'), isFalse);
    });

    test('relevantRawText returns full text if text is already single load', () {
      const singleText = 'Hatay -> Ordu damper tır 25 ton acil';
      final load = Load(
        id: 'test-3',
        originCity: 'Hatay',
        destinationCity: 'Ordu',
        contactPhone: '05321112233',
        rawText: singleText,
        expiresAt: DateTime.now().add(const Duration(days: 1)),
        createdAt: DateTime.now(),
      );

      expect(load.relevantRawText, singleText);
    });

    test('originalRawText returns full unedited text exactly as is', () {
      const fullText = 'Toplu Mesaj\n1. Hatay Ordu\n2. İzmir Bursa\nTel: 05551234567';
      final load = Load(
        id: 'test-4',
        originCity: 'Hatay',
        destinationCity: 'Ordu',
        contactPhone: '05551234567',
        rawText: fullText,
        expiresAt: DateTime.now().add(const Duration(days: 1)),
        createdAt: DateTime.now(),
      );

      expect(load.originalRawText, fullText);
      expect(load.relevantRawText.contains('İzmir Bursa'), isFalse);
    });

    test('isUrgent correctly identifies urgency keywords', () {
      final urgentLoad1 = Load(
        id: 'u1',
        originCity: 'İstanbul',
        destinationCity: 'Ankara',
        contactPhone: '05551112233',
        pickupDate: 'Acil yükleme',
        expiresAt: DateTime.now().add(const Duration(days: 1)),
        createdAt: DateTime.now(),
      );
      expect(urgentLoad1.isUrgent, isTrue);

      final urgentLoad2 = Load(
        id: 'u2',
        originCity: 'İstanbul',
        destinationCity: 'Ankara',
        contactPhone: '05551112233',
        rawText: 'İstanbul Ankara kapalı kasa acildir hemen ara',
        expiresAt: DateTime.now().add(const Duration(days: 1)),
        createdAt: DateTime.now(),
      );
      expect(urgentLoad2.isUrgent, isTrue);

      final normalLoad = Load(
        id: 'u3',
        originCity: 'İstanbul',
        destinationCity: 'Ankara',
        contactPhone: '05551112233',
        pickupDate: 'Yarın sabah',
        rawText: 'İstanbul Ankara kapalı kasa 20 ton',
        expiresAt: DateTime.now().add(const Duration(days: 1)),
        createdAt: DateTime.now(),
      );
      expect(normalLoad.isUrgent, isFalse);
    });
  });
}
