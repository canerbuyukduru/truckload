import 'package:flutter_test/flutter_test.dart';
import 'package:truckload/core/services/city_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    await CityService().loadCities();
  });

  group('CityService findCitiesInText Tests', () {
    test('findCitiesInText retains speech order (Hatay Ordu -> [Hatay, Ordu])', () {
      final cities = CityService().findCitiesInText('hatay ordu');
      expect(cities.length, 2);
      expect(cities[0].name.toLowerCase(), 'hatay');
      expect(cities[1].name.toLowerCase(), 'ordu');
    });

    test('findCitiesInText respects reverse order (Ordu Hatay -> [Ordu, Hatay])', () {
      final cities = CityService().findCitiesInText('ordu hatay');
      expect(cities.length, 2);
      expect(cities[0].name.toLowerCase(), 'ordu');
      expect(cities[1].name.toLowerCase(), 'hatay');
    });

    test('findCitiesInText avoids substring false matches like van in kervan', () {
      final cities = CityService().findCitiesInText('kervan yolda duzulur');
      expect(cities, isEmpty);
    });

    test('findCitiesInText matches alias (Afyon İstanbul -> [Afyonkarahisar, İstanbul])', () {
      final cities = CityService().findCitiesInText('Afyon İstanbul yük');
      expect(cities.length, 2);
      expect(cities[0].name, 'Afyonkarahisar');
      expect(cities[1].name, 'İstanbul');
    });

    test('findCitiesInText matches alias (Antep Ankara -> [Gaziantep, Ankara])', () {
      final cities = CityService().findCitiesInText('antep ankara tır');
      expect(cities.length, 2);
      expect(cities[0].name, 'Gaziantep');
      expect(cities[1].name, 'Ankara');
    });

    test('findCitiesInText matches alias (Urfa İzmir -> [Şanlıurfa, İzmir])', () {
      final cities = CityService().findCitiesInText('urfa izmir');
      expect(cities.length, 2);
      expect(cities[0].name, 'Şanlıurfa');
      expect(cities[1].name, 'İzmir');
    });

    test('calculateRoadDistanceKm calculates realistic road distance in km', () {
      final dist = CityService().calculateRoadDistanceKm('İstanbul', 'Ankara');
      // İstanbul - Ankara karayolu yaklaşık 450 km civarındadır
      expect(dist, greaterThan(400));
      expect(dist, lessThan(500));
    });
  });
}
