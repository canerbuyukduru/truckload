// lib/core/services/notification_service.dart
// Canlı yük bildirim servisi — Supabase Realtime üzerinden yeni yük düştüğünde
// kullanıcının telefonuna yukarıdan (heads-up / status bar) bildirim gönderir.
// Kullanıcının bulunduğu bölgedeki yüklere öncelik verir.

import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:geolocator/geolocator.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../config/data_source_config.dart';
import '../models/load_model.dart';
import 'auth_service.dart';
import 'city_service.dart';
import 'supabase_load_service.dart';

class NotificationService {
  static final NotificationService _instance = NotificationService._internal();
  factory NotificationService() => _instance;
  NotificationService._internal();

  final FlutterLocalNotificationsPlugin _localNotifications =
      FlutterLocalNotificationsPlugin();
  RealtimeChannel? _realtimeChannel;
  bool _isInitialized = false;
  int _notificationId = 1000;

  static const String _kChannelId = 'yukbul_loads_channel';
  static const String _kChannelName = 'Yeni Yük İlanları';
  static const String _kChannelDesc =
      'Sisteme yeni düşen yükler ve bölgenizdeki yük fırsatları';

  /// Bildirime tıklandığında ilgili ilana gitmek için geri çağrı
  static void Function(String loadId)? onNotificationLoadTapped;

  /// Servisi başlatır ve bildirim kanalını yapılandırır
  Future<void> initialize() async {
    if (_isInitialized) return;

    const androidSettings =
        AndroidInitializationSettings('@mipmap/ic_launcher');
    const initSettings = InitializationSettings(android: androidSettings);

    await _localNotifications.initialize(
      settings: initSettings,
      onDidReceiveNotificationResponse: (details) {
        debugPrint('[NOTIFICATION] Bildirime tıklandı: ${details.payload}');
        final payload = details.payload;
        if (payload != null && payload.isNotEmpty) {
          onNotificationLoadTapped?.call(payload);
        }
      },
    );

    // Android bildirim kanalı (Heads-up / yukarıdan düşen bildirim)
    final androidChannel = AndroidNotificationChannel(
      _kChannelId,
      _kChannelName,
      description: _kChannelDesc,
      importance: Importance.max,
      playSound: true,
      enableVibration: true,
    );

    await _localNotifications
        .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>()
        ?.createNotificationChannel(androidChannel);

    _isInitialized = true;
    await requestPermission();
    startRealtimeListening();
  }

  /// Android 13+ için bildirim izni ister
  Future<bool> requestPermission() async {
    try {
      final androidImplementation =
          _localNotifications.resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin>();
      final granted =
          await androidImplementation?.requestNotificationsPermission();
      return granted ?? false;
    } catch (e) {
      debugPrint('[NOTIFICATION_PERM_ERR] $e');
      return false;
    }
  }

  Timer? _batchTimer;
  final List<Map<String, dynamic>> _pendingRows = [];

  /// Supabase Realtime üzerinden 'loads' tablosundaki yeni eklemeleri dinler
  void startRealtimeListening() {
    if (!DataSourceConfig.useSupabase || !DataSourceConfig.hasSupabaseConfig) {
      return;
    }

    try {
      _realtimeChannel?.unsubscribe();
      _realtimeChannel = Supabase.instance.client
          .channel('public:loads:new')
          .onPostgresChanges(
            event: PostgresChangeEvent.insert,
            schema: 'public',
            table: 'loads',
            callback: (payload) {
              final newRow = payload.newRecord;
              if (newRow.isNotEmpty) {
                _onInsertReceived(newRow);
              }
            },
          )
          .subscribe();
      debugPrint('[NOTIFICATION] Supabase Realtime yük dinleme başlatıldı ✅');
    } catch (e) {
      debugPrint('[NOTIFICATION_REALTIME_ERR] $e');
    }
  }

  /// Çoklu gelen yükleri toplayıp akıllıca bildiren tampon mekanizması
  void _onInsertReceived(Map<String, dynamic> row) {
    // 1. Önbelleği anında güncelle (UI anında ve canlı yenilensin)
    try {
      final load = Load.fromJson(row);
      SupabaseLoadService().prependToCache(load);
    } catch (_) {}

    // 2. Android'in ardışık bildirimleri spam sayıp susturmasını önleyen tampon
    _pendingRows.add(row);
    _batchTimer?.cancel();
    _batchTimer = Timer(const Duration(milliseconds: 700), () {
      final rows = List<Map<String, dynamic>>.from(_pendingRows);
      _pendingRows.clear();
      _processBatchNotifications(rows);
    });
  }

  Future<void> _processBatchNotifications(List<Map<String, dynamic>> rows) async {
    if (rows.isEmpty) return;
    if (!AuthService().isJobSeeking) return;

    if (rows.length == 1) {
      // Tek yük bildirimi
      await _handleNewLoad(rows.first);
    } else {
      // Toplu yük bildirimi (Örn: WhatsApp mesajından 21 ilan birden düştüğünde)
      final count = rows.length;
      final first = rows.first;
      final second = rows.length > 1 ? rows[1] : null;

      final r1 = '${first['origin_city']} ➔ ${first['destination_city']}';
      final r2 = second != null
          ? ', ${second['origin_city']} ➔ ${second['destination_city']}'
          : '';
      final otherCount = count - (second != null ? 2 : 1);
      final extra = otherCount > 0 ? ' ve diğer $otherCount yeni yük' : '';

      await showHeadUpNotification(
        title: '🚨 $count YENİ YÜK İLANI DÜŞTÜ!',
        body: '📍 $r1$r2$extra fırsatını kaçırmamak için dokunun.',
        payload: first['id']?.toString(),
      );
    }
  }

  /// Yeni yük geldiğinde bildirim mantığı ve bölge önceliği
  Future<void> _handleNewLoad(Map<String, dynamic> row) async {
    // Kural 3: Sol üstteki iş arıyorum kısmı aktifse bildirimler gelsin, değilse gelmesin
    if (!AuthService().isJobSeeking) {
      debugPrint(
          '[NOTIFICATION/SKIP] İş arıyorum kapalı olduğu için bildirim engellendi.');
      return;
    }

    try {
      final originCity = (row['origin_city'] as String?)?.trim() ?? '';
      final destCity = (row['destination_city'] as String?)?.trim() ?? '';
      if (originCity.isEmpty || destCity.isEmpty) return;

      final vehicle = row['vehicle_type'] as String?;
      final body = row['body_type'] as String?;
      final price = row['price'] as String?;
      final tonnage = row['tonnage'];

      // Kullanıcının bulunduğu ili tespit et (GPS veya son kayıtlı)
      final userCityName = await _detectUserCity();

      bool isLocalRegion = false;
      if (userCityName != null && userCityName.isNotEmpty) {
        final originNorm = _norm(originCity);
        final userNorm = _norm(userCityName);

        if (originNorm == userNorm) {
          isLocalRegion = true;
        } else {
          // Komşu illeri de kullanıcının bölgesi kabul et
          final userCityObj = CityService().findByName(userCityName);
          if (userCityObj != null) {
            final neighbors = CityService().getNeighbors(userCityObj.id);
            if (neighbors.any((n) => _norm(n.name) == originNorm)) {
              isLocalRegion = true;
            }
          }
        }
      }

      // Araç ve kasa açıklaması
      final details = <String>[];
      if (vehicle != null && vehicle.isNotEmpty) details.add(vehicle.toUpperCase());
      if (body != null && body.isNotEmpty) details.add(body.toUpperCase());
      if (tonnage != null) details.add('$tonnage Ton');
      if (price != null && price.isNotEmpty) details.add('$price TL');
      final detailStr = details.isNotEmpty ? ' (${details.join(' • ')})' : '';

      String title;
      String bodyText;

      if (isLocalRegion) {
        title = '🚨 BÖLGENİZDE YENİ YÜK! ($originCity)';
        bodyText =
            '📍 $originCity ➔ $destCity$detailStr\nBölgenizdeki bu yükü kaçırmamak için dokunun!';
      } else {
        title = '🚛 Yeni Yük İlanı Düştü';
        bodyText = '📍 $originCity ➔ $destCity$detailStr';
      }

      await showHeadUpNotification(
        title: title,
        body: bodyText,
        payload: row['id']?.toString(),
      );

      // Ayrıca SupabaseLoadService önbelleğini güncelle ki anında ekranda görünsün
      try {
        final load = Load.fromJson(row);
        SupabaseLoadService().prependToCache(load);
      } catch (_) {}
    } catch (e) {
      debugPrint('[NOTIFICATION_HANDLE_ERR] $e');
    }
  }

  /// Telefonun yukarısından açılan bildirim (Heads-up / Drop-down Notification)
  Future<void> showHeadUpNotification({
    required String title,
    required String body,
    String? payload,
  }) async {
    // İş arıyorum kontrolü
    if (!AuthService().isJobSeeking) return;

    final androidDetails = AndroidNotificationDetails(
      _kChannelId,
      _kChannelName,
      channelDescription: _kChannelDesc,
      importance: Importance.max,
      priority: Priority.high,
      ticker: 'ticker',
      playSound: true,
      enableVibration: true,
      icon: '@mipmap/ic_launcher',
      styleInformation: BigTextStyleInformation(
        body,
        contentTitle: title,
        summaryText: 'YükBul Fırsatı',
      ),
    );

    final platformDetails = NotificationDetails(android: androidDetails);
    _notificationId++;

    await _localNotifications.show(
      id: _notificationId,
      title: title,
      body: body,
      notificationDetails: platformDetails,
      payload: payload,
    );
  }

  /// Kullanıcının mevcut şehrini bulur
  Future<String?> _detectUserCity() async {
    try {
      final pos = await Geolocator.getLastKnownPosition();
      if (pos != null) {
        final city =
            CityService().findNearestCity(pos.latitude, pos.longitude);
        if (city != null) return city.name;
      }
    } catch (_) {}
    return null;
  }

  String _norm(String s) => s
      .toLowerCase()
      .replaceAll('ı', 'i')
      .replaceAll('ş', 's')
      .replaceAll('ğ', 'g')
      .replaceAll('ü', 'u')
      .replaceAll('ö', 'o')
      .replaceAll('ç', 'c')
      .trim();

  void dispose() {
    _realtimeChannel?.unsubscribe();
  }
}
