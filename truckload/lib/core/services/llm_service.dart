// lib/core/services/llm_service.dart
// LLM facade — LlmConfig.provider'a göre Anthropic veya Gemini API'sini çağırır.
// Dışarıya tek arayüz: send(systemPrompt, tools, messages) → LlmResponse.

import 'dart:convert';
import 'package:http/http.dart' as http;
import '../config/llm_config.dart';

class LlmMessage {
  final String role; // "user" | "assistant"
  final dynamic content; // String veya List<Map<String, dynamic>>

  const LlmMessage({required this.role, required this.content});

  Map<String, dynamic> toJson() => {'role': role, 'content': content};
}

class LlmResponse {
  final List<dynamic> content; // Anthropic uyumlu content bloklar
  final String stopReason;
  final Map<String, dynamic>? usage;

  const LlmResponse({
    required this.content,
    required this.stopReason,
    this.usage,
  });

  String get firstText {
    for (final block in content) {
      if (block is Map && block['type'] == 'text') {
        return (block['text'] as String?) ?? '';
      }
    }
    return '';
  }

  List<Map<String, dynamic>> get toolUses {
    final result = <Map<String, dynamic>>[];
    for (final block in content) {
      if (block is Map && block['type'] == 'tool_use') {
        result.add(Map<String, dynamic>.from(block));
      }
    }
    return result;
  }
}

class LlmException implements Exception {
  final String message;
  final int? statusCode;
  const LlmException(this.message, {this.statusCode});
  @override
  String toString() => 'LlmException($statusCode): $message';
}

class LlmService {
  static final LlmService _instance = LlmService._internal();
  factory LlmService() => _instance;
  LlmService._internal();

  final _client = http.Client();

  Future<LlmResponse> send({
    required String systemPrompt,
    required List<Map<String, dynamic>> tools,
    required List<LlmMessage> messages,
  }) async {
    final config = LlmConfig();
    final key = config.activeKey;
    if (key == null || key.isEmpty) {
      throw LlmException(
        '${config.provider == LlmProvider.gemini ? "Gemini" : "Anthropic"} API anahtarı ayarlı değil.',
      );
    }

    if (config.provider == LlmProvider.anthropic) {
      return _sendAnthropic(key, systemPrompt, tools, messages);
    } else {
      return _sendGemini(key, systemPrompt, tools, messages);
    }
  }

  // ── Anthropic ─────────────────────────────────────────────────────────────

  Future<LlmResponse> _sendAnthropic(
    String apiKey,
    String systemPrompt,
    List<Map<String, dynamic>> tools,
    List<LlmMessage> messages,
  ) async {
    final systemBlocks = [
      {
        'type': 'text',
        'text': systemPrompt,
        'cache_control': {'type': 'ephemeral'},
      }
    ];
    final cachedTools = List<Map<String, dynamic>>.from(tools);
    if (cachedTools.isNotEmpty) {
      cachedTools[cachedTools.length - 1] = {
        ...cachedTools.last,
        'cache_control': {'type': 'ephemeral'},
      };
    }

    final body = <String, dynamic>{
      'model': LlmConfig.anthropicModel,
      'max_tokens': LlmConfig.maxTokens,
      'system': systemBlocks,
      'tools': cachedTools,
      'messages': messages.map((m) => m.toJson()).toList(),
    };

    final http.Response resp;
    try {
      resp = await _client
          .post(
            Uri.parse(LlmConfig.anthropicEndpoint),
            headers: {
              'Content-Type': 'application/json',
              'x-api-key': apiKey,
              'anthropic-version': LlmConfig.anthropicVersion,
            },
            body: jsonEncode(body),
          )
          .timeout(const Duration(seconds: 30));
    } catch (e) {
      throw LlmException('Ağ hatası: $e');
    }

    if (resp.statusCode < 200 || resp.statusCode >= 300) {
      throw LlmException(_extractError(resp.body),
          statusCode: resp.statusCode);
    }

    final json = jsonDecode(resp.body) as Map<String, dynamic>;
    return LlmResponse(
      content: json['content'] as List<dynamic>,
      stopReason: (json['stop_reason'] as String?) ?? 'end_turn',
      usage: json['usage'] as Map<String, dynamic>?,
    );
  }

  // ── Gemini ────────────────────────────────────────────────────────────────

  Future<LlmResponse> _sendGemini(
    String apiKey,
    String systemPrompt,
    List<Map<String, dynamic>> tools,
    List<LlmMessage> messages,
  ) async {
    // Anthropic mesaj formatını Gemini'ye çevir.
    final geminiContents = _toGeminiContents(messages);

    // Tool tanımlarını Gemini function declaration formatına çevir.
    final functionDecls = tools
        .map((t) => {
              'name': t['name'],
              'description': t['description'],
              'parameters': _sanitizeSchemaForGemini(
                  Map<String, dynamic>.from(t['input_schema'] as Map)),
            })
        .toList();

    final body = <String, dynamic>{
      'systemInstruction': {
        'parts': [
          {'text': systemPrompt}
        ]
      },
      'contents': geminiContents,
      'tools': [
        {'functionDeclarations': functionDecls}
      ],
      'generationConfig': {
        'maxOutputTokens': LlmConfig.maxTokens,
      },
    };

    // Google eski modelleri yeni hesaplara kapatıyor + free-tier quota
    // dar. 429/5xx → retry, 4xx → sonraki modele düş.
    final modelChain = [
      LlmConfig.geminiModel,
      'gemini-3.5-flash-lite',
      'gemini-3.8-flash',
    ];

    http.Response? resp;
    LlmException? lastError;

    outer:
    for (final model in modelChain) {
      final url = Uri.parse(
        '${LlmConfig.geminiEndpoint}/$model:generateContent?key=$apiKey',
      );

      for (var attempt = 0; attempt < 2; attempt++) {
        try {
          resp = await _client
              .post(url,
                  headers: {'Content-Type': 'application/json'},
                  body: jsonEncode(body))
              .timeout(const Duration(seconds: 30));
        } catch (e) {
          lastError = LlmException('Ağ hatası: $e');
          continue outer;
        }

        if (resp.statusCode >= 200 && resp.statusCode < 300) break outer;

        lastError = LlmException(_extractError(resp.body),
            statusCode: resp.statusCode);

        final transient = resp.statusCode == 429 ||
            resp.statusCode == 500 ||
            resp.statusCode == 503;
        if (transient && attempt == 0) {
          await Future.delayed(const Duration(milliseconds: 1500));
          continue;
        }
        continue outer;
      }
    }

    if (resp == null ||
        resp.statusCode < 200 ||
        resp.statusCode >= 300) {
      throw lastError ??
          const LlmException('Gemini şu an cevap vermiyor, biraz sonra dene.');
    }

    final json = jsonDecode(resp.body) as Map<String, dynamic>;
    final candidates = json['candidates'] as List<dynamic>?;
    if (candidates == null || candidates.isEmpty) {
      throw const LlmException('Gemini boş cevap döndürdü.');
    }
    final candidate = candidates.first as Map<String, dynamic>;
    final contentObj = candidate['content'] as Map<String, dynamic>?;
    final parts = contentObj?['parts'] as List<dynamic>? ?? const [];

    // Gemini parts → Anthropic content block'a normalize et.
    final normalized = <Map<String, dynamic>>[];
    for (final part in parts) {
      final m = part as Map<String, dynamic>;
      if (m.containsKey('text')) {
        normalized.add({'type': 'text', 'text': m['text']});
      } else if (m.containsKey('functionCall')) {
        final fc = m['functionCall'] as Map<String, dynamic>;
        normalized.add({
          'type': 'tool_use',
          'id': 'gemini_${DateTime.now().microsecondsSinceEpoch}_${normalized.length}',
          'name': fc['name'],
          'input': fc['args'] ?? {},
          // Gemini 2.5+ multi-turn'da signature'ı geri göndermemiz gerekiyor.
          if (m['thoughtSignature'] != null)
            '_thought_signature': m['thoughtSignature'],
        });
      }
    }

    final hasToolUse = normalized.any((b) => b['type'] == 'tool_use');
    final stopReason = hasToolUse ? 'tool_use' : 'end_turn';

    return LlmResponse(
      content: normalized,
      stopReason: stopReason,
      usage: json['usageMetadata'] as Map<String, dynamic>?,
    );
  }

  /// Anthropic'in mesaj listesini Gemini `contents` yapısına çevirir.
  List<Map<String, dynamic>> _toGeminiContents(List<LlmMessage> messages) {
    final out = <Map<String, dynamic>>[];
    for (final m in messages) {
      final role = m.role == 'assistant' ? 'model' : 'user';
      final content = m.content;
      final parts = <Map<String, dynamic>>[];

      if (content is String) {
        parts.add({'text': content});
      } else if (content is List) {
        for (final block in content) {
          if (block is! Map) continue;
          switch (block['type']) {
            case 'text':
              parts.add({'text': block['text']});
              break;
            case 'tool_use':
              final part = <String, dynamic>{
                'functionCall': {
                  'name': block['name'],
                  'args': block['input'] ?? {},
                }
              };
              if (block['_thought_signature'] != null) {
                part['thoughtSignature'] = block['_thought_signature'];
              }
              parts.add(part);
              break;
            case 'tool_result':
              // Gemini'de tool_result → functionResponse
              final content = block['content'];
              Map<String, dynamic> response;
              if (content is String) {
                // Anthropic tarafında JSON string olarak veriliyor; parse et.
                try {
                  final parsed = jsonDecode(content);
                  response = parsed is Map<String, dynamic>
                      ? parsed
                      : {'result': parsed};
                } catch (_) {
                  response = {'result': content};
                }
              } else {
                response = {'result': content};
              }
              // Önce bloktaki tool_name'i al; yoksa history'de ara.
              final name = (block['tool_name'] as String?) ??
                  _lookupToolName(block['tool_use_id'] as String?, messages) ??
                  'tool';
              parts.add({
                'functionResponse': {
                  'name': name,
                  'response': response,
                }
              });
              break;
          }
        }
      }
      if (parts.isNotEmpty) {
        out.add({'role': role, 'parts': parts});
      }
    }
    return out;
  }

  /// tool_use_id'ye karşılık gelen tool adını history'de arar.
  String? _lookupToolName(String? toolUseId, List<LlmMessage> messages) {
    if (toolUseId == null) return null;
    for (final m in messages) {
      final c = m.content;
      if (c is List) {
        for (final b in c) {
          if (b is Map && b['type'] == 'tool_use' && b['id'] == toolUseId) {
            return b['name'] as String?;
          }
        }
      }
    }
    return null;
  }

  /// Gemini `additionalProperties`, `cache_control` gibi Anthropic-özel
  /// alanları tanımıyor — schema'yı sadeleştir.
  Map<String, dynamic> _sanitizeSchemaForGemini(Map<String, dynamic> schema) {
    final out = <String, dynamic>{};
    schema.forEach((k, v) {
      if (k == 'additionalProperties' || k == 'cache_control') return;
      if (v is Map) {
        out[k] = _sanitizeSchemaForGemini(Map<String, dynamic>.from(v));
      } else if (v is List) {
        out[k] = v.map((e) {
          if (e is Map) return _sanitizeSchemaForGemini(Map<String, dynamic>.from(e));
          return e;
        }).toList();
      } else {
        out[k] = v;
      }
    });
    return out;
  }

  String _extractError(String body) {
    try {
      final j = jsonDecode(body);
      if (j is Map) {
        // Anthropic
        final err = j['error'];
        if (err is Map && err['message'] is String) return err['message'] as String;
        // Gemini
        if (err is Map && err['message'] is String) return err['message'] as String;
      }
    } catch (_) {}
    return body;
  }
}
