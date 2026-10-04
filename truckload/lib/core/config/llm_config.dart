// lib/core/config/llm_config.dart
// LLM sağlayıcı konfigürasyonu — Anthropic (Claude) veya Google Gemini.
//
// Anahtar kaynağı öncelik sırası:
//   1) --dart-define=ANTHROPIC_API_KEY / GEMINI_API_KEY (derleme zamanı)
//   2) SharedPreferences (ApiKeyScreen üzerinden kullanıcı yapıştırır)
//   3) Yoksa → AI devre dışı, rule-based fallback devreye girer

import 'package:shared_preferences/shared_preferences.dart';

enum LlmProvider { anthropic, gemini }

class LlmConfig {
  static final LlmConfig _instance = LlmConfig._internal();
  factory LlmConfig() => _instance;
  LlmConfig._internal();

  // Endpoints
  static const String anthropicEndpoint = 'https://api.anthropic.com/v1/messages';
  static const String anthropicVersion = '2023-06-01';
  static const String anthropicModel = 'claude-haiku-4-5';

  // Gemini — v1beta destekli function calling. Free tier: 1500 req/day.
  static const String geminiEndpoint =
      'https://generativelanguage.googleapis.com/v1beta/models';
  static const String geminiModel = 'gemini-flash-latest';

  static const int maxTokens = 1024;

  // --dart-define ile derleme zamanı gömme
  static const String _buildTimeAnthropicKey =
      String.fromEnvironment('ANTHROPIC_API_KEY', defaultValue: '');
  static const String _buildTimeGeminiKey =
      String.fromEnvironment('GEMINI_API_KEY', defaultValue: '');

  static const _kProvider = 'llm_provider';
  static const _kAnthropicKey = 'anthropic_api_key';
  static const _kGeminiKey = 'gemini_api_key';
  static const _kAiEnabled = 'ai_enabled';

  LlmProvider _provider = LlmProvider.gemini; // varsayılan: ücretsiz Gemini
  String? _anthropicKey;
  String? _geminiKey;
  bool _aiEnabled = true;

  LlmProvider get provider => _provider;

  String? get anthropicKey => _anthropicKey;
  String? get geminiKey => _geminiKey;

  /// Seçili sağlayıcının anahtarını döner.
  String? get activeKey => _provider == LlmProvider.anthropic
      ? _anthropicKey
      : _geminiKey;

  bool get isAiEnabled =>
      _aiEnabled && (activeKey != null && activeKey!.isNotEmpty);

  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    _aiEnabled = prefs.getBool(_kAiEnabled) ?? true;

    final providerStr = prefs.getString(_kProvider) ?? 'gemini';
    _provider = providerStr == 'anthropic'
        ? LlmProvider.anthropic
        : LlmProvider.gemini;

    // Build-time varsa öncelik
    _anthropicKey = _buildTimeAnthropicKey.isNotEmpty
        ? _buildTimeAnthropicKey
        : prefs.getString(_kAnthropicKey);
    _geminiKey = _buildTimeGeminiKey.isNotEmpty
        ? _buildTimeGeminiKey
        : prefs.getString(_kGeminiKey);
  }

  Future<void> setProvider(LlmProvider p) async {
    _provider = p;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _kProvider,
      p == LlmProvider.anthropic ? 'anthropic' : 'gemini',
    );
  }

  Future<void> setAnthropicKey(String key) async {
    _anthropicKey = key.trim().isEmpty ? null : key.trim();
    final prefs = await SharedPreferences.getInstance();
    if (_anthropicKey == null) {
      await prefs.remove(_kAnthropicKey);
    } else {
      await prefs.setString(_kAnthropicKey, _anthropicKey!);
    }
  }

  Future<void> setGeminiKey(String key) async {
    _geminiKey = key.trim().isEmpty ? null : key.trim();
    final prefs = await SharedPreferences.getInstance();
    if (_geminiKey == null) {
      await prefs.remove(_kGeminiKey);
    } else {
      await prefs.setString(_kGeminiKey, _geminiKey!);
    }
  }

  Future<void> setAiEnabled(bool enabled) async {
    _aiEnabled = enabled;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_kAiEnabled, enabled);
  }
}
