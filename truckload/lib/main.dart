// lib/main.dart
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'core/config/data_source_config.dart';
import 'core/config/llm_config.dart';
import 'core/services/auth_service.dart';
import 'core/services/city_service.dart';
import 'core/services/user_service.dart';
import 'core/theme/app_theme.dart';
import 'features/auth/presentation/role_selection_screen.dart';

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

  // Supabase canlı yük feed'i (WhatsApp backend'inden). Opsiyonel —
  // --dart-define=USE_SUPABASE=true verilmediyse Mock kullanılmaya devam eder.
  if (DataSourceConfig.useSupabase && DataSourceConfig.hasSupabaseConfig) {
    await Supabase.initialize(
      url: DataSourceConfig.supabaseUrl,
      publishableKey: DataSourceConfig.supabaseAnonKey,
    );
  }

  runApp(const TruckLoadApp());
}

class TruckLoadApp extends StatelessWidget {
  const TruckLoadApp({super.key});

  @override
  Widget build(BuildContext context) {
    // Her uygulama açılışında rol seçimi — ekrana yönlendirmeyi
    // RoleSelectionScreen'in kendisi yapar (yük veren → login/anasayfa, taşıyıcı → chatbot).
    return MaterialApp(
      title: 'YükBul',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      home: const RoleSelectionScreen(),
    );
  }
}
