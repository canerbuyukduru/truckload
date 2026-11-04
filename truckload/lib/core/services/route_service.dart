// lib/core/services/route_service.dart
// Gerçek karayolu rotalarını (OSRM) çeken ve önbelleğe alan servis.

import 'dart:convert';
import 'dart:math' as math;
import 'package:http/http.dart' as http;
import 'package:latlong2/latlong.dart';
import 'city_service.dart';

class RouteResult {
  final List<LatLng> points;
  final int distanceKm;
  final int durationMinutes;
  final bool isRealRoad;

  const RouteResult({
    required this.points,
    required this.distanceKm,
    required this.durationMinutes,
    required this.isRealRoad,
  });
}

class RouteService {
  static final RouteService _instance = RouteService._internal();
  factory RouteService() => _instance;
  RouteService._internal();

  final Map<String, RouteResult> _cache = {};

  /// İki şehir arasındaki gerçek karayolu rotasını döner.
  Future<RouteResult> getRoute(String originCity, String destinationCity) async {
    final key = '${originCity.toLowerCase()}_${destinationCity.toLowerCase()}';
    if (_cache.containsKey(key)) {
      return _cache[key]!;
    }

    final cityService = CityService();
    final cityA = cityService.findByName(originCity);
    final cityB = cityService.findByName(destinationCity);

    final posA = LatLng(cityA?.lat ?? 37.00, cityA?.lng ?? 35.32);
    final posB = LatLng(cityB?.lat ?? 37.77, cityB?.lng ?? 29.08);

    try {
      final url = Uri.parse(
        'https://router.project-osrm.org/route/v1/driving/'
        '${posA.longitude},${posA.latitude};${posB.longitude},${posB.latitude}'
        '?overview=simplified&geometries=geojson',
      );

      final response = await http.get(url).timeout(const Duration(seconds: 4));
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body) as Map<String, dynamic>;
        if (data['code'] == 'Ok' && data['routes'] != null && (data['routes'] as List).isNotEmpty) {
          final route = data['routes'][0];
          final geometry = route['geometry'];
          final coordinates = geometry['coordinates'] as List;

          final points = coordinates.map((c) {
            final lng = (c[0] as num).toDouble();
            final lat = (c[1] as num).toDouble();
            return LatLng(lat, lng);
          }).toList();

          final distanceMeters = (route['distance'] as num?)?.toDouble() ?? 0.0;
          final durationSeconds = (route['duration'] as num?)?.toDouble() ?? 0.0;

          final result = RouteResult(
            points: points,
            distanceKm: (distanceMeters / 1000).round(),
            durationMinutes: (durationSeconds / 60).round(),
            isRealRoad: true,
          );

          _cache[key] = result;
          return result;
        }
      }
    } catch (_) {
      // Ağ hatasında veya zaman aşımında sessizce fallback eğriye geç
    }

    // Fallback: Matematiksel kavisli bezier eğrisi
    final fallbackPoints = generateCurvedRoute(posA, posB);
    final fallbackDist = cityService.calculateRoadDistanceKm(originCity, destinationCity);
    final fallbackMin = fallbackDist > 0 ? (fallbackDist / 75.0 * 60).round() : 0;

    final fallbackResult = RouteResult(
      points: fallbackPoints,
      distanceKm: fallbackDist,
      durationMinutes: fallbackMin,
      isRealRoad: false,
    );

    _cache[key] = fallbackResult;
    return fallbackResult;
  }

  /// Doğal karayolu rotasını simüle eden ara noktalar (Fallback)
  static List<LatLng> generateCurvedRoute(LatLng a, LatLng b) {
    final points = <LatLng>[];
    const steps = 30;

    final dLat = b.latitude - a.latitude;
    final dLng = b.longitude - a.longitude;
    final dist = math.sqrt(dLat * dLat + dLng * dLng);

    final arcAmount = dist > 0.05 ? math.min(dist * 0.10, 0.45) : 0.0;
    final perpLat = dist > 0 ? -dLng / dist * arcAmount : 0.0;
    final perpLng = dist > 0 ? dLat / dist * arcAmount : 0.0;

    final controlLat = (a.latitude + b.latitude) / 2 + perpLat;
    final controlLng = (a.longitude + b.longitude) / 2 + perpLng;

    for (int i = 0; i <= steps; i++) {
      final t = i / steps;
      final lat = (1 - t) * (1 - t) * a.latitude +
          2 * (1 - t) * t * controlLat +
          t * t * b.latitude;
      final lng = (1 - t) * (1 - t) * a.longitude +
          2 * (1 - t) * t * controlLng +
          t * t * b.longitude;
      points.add(LatLng(lat, lng));
    }
    return points;
  }
}
