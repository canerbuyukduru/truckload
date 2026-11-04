// lib/main.dart
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'core/config/data_source_config.dart';
import 'core/config/llm_config.dart';
import 'core/services/auth_service.dart';
import 'core/services/city_service.dart';
import 'core/services/notification_service.dart';
import 'core/services/supabase_load_service.dart';
import 'core/services/user_service.dart';
import 'core/theme/app_theme.dart';
import 'features/driver/presentation/driver_main_shell.dart';
import 'features/loads/presentation/screens/load_detail_screen.dart';
import 'features/loads/presentation/screens/shipper_home_screen.dart';

final GlobalKey<NavigatorState> appNavigatorKey = GlobalKey<NavigatorState>();

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
  ]);
  SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    statusBarIconBrightness: Brightness.light,
    systemNavigationBarColor: AppTheme.bgSurface,
    systemNavigationBarIconBrightness: Brightness.light,
  ));

  await CityService().loadCities();
  await UserService().load();
  await AuthService().load();
  await LlmConfig().load();

  // Supabase canlı yük feed'i (WhatsApp backend'inden).
  if (DataSourceConfig.useSupabase && DataSourceConfig.hasSupabaseConfig) {
    try {
      await Supabase.initialize(
        url: DataSourceConfig.supabaseUrl,
        publishableKey: DataSourceConfig.supabaseAnonKey,
      );
      // Canlı ilanları arka planda beklemeden asenkron önbelleğe al (Açılışı kilitlemez)
      unawaited(SupabaseLoadService().getLoads());
    } catch (e) {
      debugPrint('[SUPABASE_INIT_ERROR] $e');
    }
  }

  // Bildirim servisini başlat (Heads-up / status-bar ve Supabase Realtime dinleyici)
  try {
    NotificationService.onNotificationLoadTapped = (loadId) async {
      final load = await SupabaseLoadService().getById(loadId);
      if (load != null) {
        appNavigatorKey.currentState?.push(
          MaterialPageRoute(builder: (_) => LoadDetailScreen(load: load)),
        );
      }
    };
    await NotificationService().initialize();
  } catch (e) {
    debugPrint('[NOTIFICATION_INIT_ERROR] $e');
  }

  runApp(const TruckLoadApp());
}

class TruckLoadApp extends StatelessWidget {
  const TruckLoadApp({super.key});

  @override
  Widget build(BuildContext context) {
    // Sıfır Sürtünmeli Keşfet Modu:
    // Tır şoförleri için kapıda hiçbir şifre/kayıt engeli olmadan doğrudan
    // ana ekran (DriverMainShell) açılır; yükleri serbestçe arayabilir.
    // Yalnızca rolü özel olarak 'shipper' (yük veren) seçilmişse Shipper ekranı açılır.
    Widget initialScreen;
    if (UserService().role == UserRole.shipper) {
      initialScreen = const ShipperHomeScreen();
    } else {
      initialScreen = const DriverMainShell();
    }

    return MaterialApp(
      navigatorKey: appNavigatorKey,
      title: 'YükBul',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      builder: (context, child) {
        final mediaQuery = MediaQuery.of(context);
        // Aşırı sistem yazı tipi büyütmelerinde (fontScale > 1.20) UI taşmalarını önlemek
        // ve her türlü küçük/büyük ekranda kusursuz görünüm sağlamak için ölçeklemeyi dengeler
        final clampedScale = mediaQuery.textScaler.clamp(
          minScaleFactor: 0.85,
          maxScaleFactor: 1.20,
        );
        return MediaQuery(
          data: mediaQuery.copyWith(textScaler: clampedScale),
          child: child ?? const SizedBox.shrink(),
        );
      },
      home: initialScreen,
    );
  }
}
