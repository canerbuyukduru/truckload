// Hangi yük kaynağı aktif + Supabase bağlantı ayarları.
// Build-time: --dart-define=USE_SUPABASE=true --dart-define=SUPABASE_URL=... --dart-define=SUPABASE_ANON_KEY=...

class DataSourceConfig {
  static const bool useSupabase = bool.fromEnvironment(
    'USE_SUPABASE',
    defaultValue: false,
  );

  static const String supabaseUrl = String.fromEnvironment(
    'SUPABASE_URL',
    defaultValue: '',
  );

  static const String supabaseAnonKey = String.fromEnvironment(
    'SUPABASE_ANON_KEY',
    defaultValue: '',
  );

  static bool get hasSupabaseConfig =>
      supabaseUrl.isNotEmpty && supabaseAnonKey.isNotEmpty;
}
