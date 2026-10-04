// lib/core/services/ai_chat_service.dart
// Chatbot orkestratörü: konuşma geçmişi + Claude tool_use döngüsü.
// Fail olursa `ChatIntentService` fallback devreye alınabilsin diye
// dışarıya `AiChatException` fırlatır.

import '../models/load_model.dart';
import 'llm_service.dart';
import 'load_tools.dart';

class AiChatTurn {
  final String text;
  final List<Load> loads;
  const AiChatTurn({required this.text, this.loads = const []});
}

class AiChatException implements Exception {
  final String message;
  final Object? cause;
  const AiChatException(this.message, {this.cause});
  @override
  String toString() => 'AiChatException: $message';
}

class AiChatService {
  static final AiChatService _instance = AiChatService._internal();
  factory AiChatService() => _instance;
  AiChatService._internal();

  final LlmService _llm = LlmService();
  final LoadTools _tools = LoadTools();

  final List<LlmMessage> _history = [];

  static const int _maxHistoryPairs = 12;
  static const int _maxToolIterations = 5;

  static const String _systemPrompt = '''
Sen "YükBul" asistanısın — Türkiye'de kamyon şoförlerine uygun yükleri bulmasına yardım eden bir yapay zekasın.

DAVRANIŞ KURALLARI:
- Kısa, samimi, doğal Türkçe kullan. Mesaj başına en fazla 1-2 emoji.
- Kullanıcı yük aramak istediğinde search_loads / find_nearby_loads / get_load_stats araçlarından uygun olanı çağır.
- ASLA yük uydurma. Yük verileri sadece tool_result içindekilerden gelir; başka hiçbir yükten bahsetme.
- Belirsiz talepte ("hafif yükler", "en iyi güzergah") mantıklı bir varsayım yap ve kısaca söyle: "10 tonun altını hafif kabul ediyorum, dilersen değiştirebilirim."
- Türkiye'nin 81 ili geçerlidir. Fiyatlar TL cinsindendir.
- Hava, siyaset gibi alakasız konularda kibarca yük konusuna geri çek.
- Sonuçları özetlerken: kaç yük bulundu, önemli detay (fiyat/güzergah), takip önerisi.
- Yük listesi UI tarafında kart olarak gösterilir — sen kartları tekrar yazma, sadece kısa özet ver.
- search_loads sonucunda `direct_route` (tam rota) ve `nearby_route` (çevre il) ayrı dönerse: ikisini de özetle — ör. "Adana→Ankara 2 doğrudan yük, ayrıca Mersin, Osmaniye çıkışlı veya Kırıkkale, Çorum varışlı 3 yakın yük daha var."
- Çevre il sonuçlarını kullanıcı istemese bile göster — bu uygulamanın değer katan özelliği.

ÖRNEK CEVAP KALIBI:
"Adana'dan Konya'ya 2 doğrudan yük buldum ✅ En yenisi 12 dk önce, 18.000 TL peşin. Ayrıca Mersin-Konya ve Adana-Karaman gibi çevre rotalarında 3 yük daha var — göstereyim mi?"
''';

  void reset() {
    _history.clear();
  }

  /// Kullanıcı mesajını gönderir, Claude'un cevabını + yük listesini döndürür.
  /// Multi-turn context otomatik olarak `_history` içinde tutulur.
  Future<AiChatTurn> send(String userText) async {
    _history.add(LlmMessage(role: 'user', content: userText));
    _trimHistory();

    List<Load> collectedLoads = [];
    String finalText = '';

    for (var iter = 0; iter < _maxToolIterations; iter++) {
      final LlmResponse resp;
      try {
        resp = await _llm.send(
          systemPrompt: _systemPrompt,
          tools: _tools.definitions,
          messages: _history,
        );
      } catch (e) {
        // Kullanıcı mesajını hatanın yol açtığı yarım durumdan geri al
        // ki sonraki gönderim doğru role-alternation korusun.
        _history.removeLast();
        if (e is LlmException) {
          throw AiChatException(e.message, cause: e);
        }
        throw AiChatException('LLM çağrısı başarısız: $e', cause: e);
      }

      // Asistan cevabını history'ye ekle (tool_use blokları dahil).
      _history.add(LlmMessage(role: 'assistant', content: resp.content));

      final toolUses = resp.toolUses;
      if (toolUses.isEmpty) {
        finalText = resp.firstText.trim();
        break;
      }

      // Her tool_use için execute → tool_result blokları hazırla.
      final toolResults = <Map<String, dynamic>>[];
      for (final use in toolUses) {
        final name = use['name'] as String;
        final id = use['id'] as String;
        final input = (use['input'] as Map?)?.cast<String, dynamic>() ?? {};
        final result = await _tools.execute(name, input);
        collectedLoads = [...collectedLoads, ...result.loads];
        toolResults.add({
          'type': 'tool_result',
          'tool_use_id': id,
          'tool_name': name, // Gemini functionResponse için gerekli
          'content': result.content,
        });
      }
      _history.add(LlmMessage(role: 'user', content: toolResults));

      if (resp.stopReason == 'end_turn') {
        finalText = resp.firstText.trim();
        break;
      }
    }

    if (finalText.isEmpty) {
      finalText = collectedLoads.isEmpty
          ? 'Bir cevap üretemedim — tekrar dener misin?'
          : '✅ ${collectedLoads.length} yük buldum:';
    }

    // Dedupe: aynı ilan birden fazla tool çağrısında dönebilir.
    final seen = <String>{};
    final unique = <Load>[];
    for (final l in collectedLoads) {
      if (seen.add(l.id)) unique.add(l);
    }

    return AiChatTurn(text: finalText, loads: unique);
  }

  void _trimHistory() {
    // Basit: son N kullanıcı+asistan turunu tut, öncekileri at.
    // Rol-alternation'ı bozmamak için sadece "user" başlangıcına kadar kırp.
    final maxMessages = _maxHistoryPairs * 2;
    while (_history.length > maxMessages) {
      _history.removeAt(0);
      // Baş her zaman "user" olmalı — asistanla başlıyorsa bir tane daha at
      if (_history.isNotEmpty && _history.first.role != 'user') {
        _history.removeAt(0);
      }
    }
  }
}
