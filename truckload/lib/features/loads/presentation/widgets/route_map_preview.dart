// lib/features/loads/presentation/widgets/route_map_preview.dart
// Kullanıcının paylaştığı ekran görüntüsüyle birebir aynı profesyonel Dark Harita bileşeni:
// - CartoDB Dark Matter (@2x Retina) koyu gece teması
// - Gerçek OSRM karayolu navigasyon rotası (Google Maps tarzı)
// - Beyaz teardrop navigasyon pinleri (A ve B)
// - Sadece görsel rota (etkileşim kilitli, sıfır gecikme)

import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart' hide Path;
import '../../../../core/models/load_model.dart';
import '../../../../core/services/city_service.dart';
import '../../../../core/services/route_service.dart';

class RouteMapPreview extends StatefulWidget {
  final Load load;
  final double? height;

  const RouteMapPreview({
    super.key,
    required this.load,
    this.height,
  });

  @override
  State<RouteMapPreview> createState() => _RouteMapPreviewState();
}

class _RouteMapPreviewState extends State<RouteMapPreview> {
  List<LatLng>? _routePoints;

  @override
  void initState() {
    super.initState();
    _loadRoute();
  }

  @override
  void didUpdateWidget(covariant RouteMapPreview oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.load.originCity != widget.load.originCity ||
        oldWidget.load.destinationCity != widget.load.destinationCity) {
      _loadRoute();
    }
  }

  Future<void> _loadRoute() async {
    final routeResult = await RouteService().getRoute(
      widget.load.originCity,
      widget.load.destinationCity,
    );
    if (mounted) {
      setState(() {
        _routePoints = routeResult.points;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final originCityObj = CityService().findByName(widget.load.originCity);
    final destCityObj = CityService().findByName(widget.load.destinationCity);

    final posA = LatLng(
      originCityObj?.lat ?? 37.00,
      originCityObj?.lng ?? 35.32,
    );
    final posB = LatLng(
      destCityObj?.lat ?? 37.77,
      destCityObj?.lng ?? 29.08,
    );

    // Fallback if route not loaded yet
    final points = _routePoints ?? RouteService.generateCurvedRoute(posA, posB);

    // Kamera sınırları (her iki şehri de içine alacak ve kenarlardan taşmayacak şekilde)
    final minLat = math.min(posA.latitude, posB.latitude);
    final maxLat = math.max(posA.latitude, posB.latitude);
    final minLng = math.min(posA.longitude, posB.longitude);
    final maxLng = math.max(posA.longitude, posB.longitude);

    final latPadding = math.max((maxLat - minLat) * 0.32, 0.45);
    final lngPadding = math.max((maxLng - minLng) * 0.32, 0.45);

    final southWest = LatLng(minLat - latPadding, minLng - lngPadding);
    final northEast = LatLng(maxLat + latPadding, maxLng + lngPadding);

    Widget mapWidget = FlutterMap(
      options: MapOptions(
        initialCameraFit: CameraFit.bounds(
          bounds: LatLngBounds(southWest, northEast),
          padding: const EdgeInsets.only(
            top: 75,
            bottom: 45,
            left: 40,
            right: 40,
          ),
        ),
        interactionOptions: const InteractionOptions(
          flags: InteractiveFlag.none, // Sadece görsel rota (kullanıcı talebi)
        ),
      ),
      children: [
        // ─── 1. Koyu Gece Harita Katmanı (CartoDB Dark Matter @2x) ───
        TileLayer(
          urlTemplate: 'https://{s}.basemaps.cartocdn.com/rastertiles/dark_all/{z}/{x}/{y}@2x.png',
          subdomains: const ['a', 'b', 'c', 'd'],
          maxZoom: 18,
          userAgentPackageName: 'com.truckload.truckload',
        ),

        // ─── 2. Beyaz Gerçek Karayolu Rota Çizgisi ───────────────────
        PolylineLayer(
          polylines: [
            // Derin gölge katmanı
            Polyline(
              points: points,
              strokeWidth: 6.5,
              color: Colors.black.withValues(alpha: 0.5),
            ),
            // Ana beyaz navigasyon çizgisi (Kullanıcı görselindeki gibi)
            Polyline(
              points: points,
              strokeWidth: 3.8,
              color: Colors.white,
            ),
          ],
        ),

        // ─── 3. A ve B Pinleri (Kullanıcı görselindeki beyaz teardrop pinler) ─
        MarkerLayer(
          markers: [
            // A Noktası (Kalkış Pini)
            Marker(
              point: posA,
              width: 30,
              height: 38,
              alignment: Alignment.topCenter,
              child: const _TeardropPin(label: 'A'),
            ),

            // B Noktası (Varış Pini)
            Marker(
              point: posB,
              width: 30,
              height: 38,
              alignment: Alignment.topCenter,
              child: const _TeardropPin(label: 'B'),
            ),
          ],
        ),
      ],
    );

    if (widget.height != null) {
      return SizedBox(
        height: widget.height,
        width: double.infinity,
        child: mapWidget,
      );
    }

    return mapWidget;
  }
}

/// Kullanıcının referans görselindeki beyaz damla / teardrop navigasyon pini
class _TeardropPin extends StatelessWidget {
  final String label;

  const _TeardropPin({required this.label});

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: const Size(28, 36),
      painter: _TeardropPainter(),
      child: SizedBox(
        width: 28,
        height: 28,
        child: Center(
          child: Padding(
            padding: const EdgeInsets.only(bottom: 2),
            child: Text(
              label,
              style: const TextStyle(
                color: Color(0xFF0F172A),
                fontSize: 12.5,
                fontWeight: FontWeight.w900,
                fontFamily: 'sans-serif',
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _TeardropPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final shadowPaint = Paint()
      ..color = Colors.black.withValues(alpha: 0.45)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3);

    final whitePaint = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.fill;

    final borderPaint = Paint()
      ..color = const Color(0xFF0F172A).withValues(alpha: 0.15)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0;

    final path = Path();
    final r = size.width / 2;
    path.addArc(Rect.fromCircle(center: Offset(r, r), radius: r - 1), 0, math.pi * 2);

    // Alt damla ucu (pointing down to map point)
    final pointerPath = Path();
    pointerPath.moveTo(r - 4.5, r + 5);
    pointerPath.lineTo(r, size.height - 1);
    pointerPath.lineTo(r + 4.5, r + 5);
    pointerPath.close();

    final combined = Path.combine(PathOperation.union, path, pointerPath);

    // Draw shadow
    canvas.save();
    canvas.translate(0, 1.5);
    canvas.drawPath(combined, shadowPaint);
    canvas.restore();

    // Draw white pin & subtle border
    canvas.drawPath(combined, whitePaint);
    canvas.drawPath(combined, borderPaint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
