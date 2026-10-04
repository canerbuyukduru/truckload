// lib/features/chat/presentation/chatbot_screen.dart
// Taşıyıcı için akıllı chatbot — hem yazı hem ses ile yük arama.
//
// ChatIntentService kullanarak kullanıcı mesajını yorumlar:
//   - Selamlaşma, teşekkür, yardım
//   - "Adana Konya" → güzergah araması
//   - "Adana çıkışlı"→ tek il
//   - "Konya'ya yük" → varış filtresi
//   - "yakınımdaki yükler" → GPS
//   - "en yeni", "en ucuz", "kaç yük var"
//   - "frigo", "TIR", "peşin", "20 ton" gibi filtreler
//   - Önceki güzergahı hatırlar (multi-turn)
//
// Ses hatası olursa graceful fallback; yazı her zaman çalışır.

import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:speech_to_text/speech_recognition_result.dart';
import 'package:speech_to_text/speech_to_text.dart';
import '../../../core/config/llm_config.dart';
import '../../../core/models/load_model.dart';
import '../../../core/services/ai_chat_service.dart';
import '../../../core/services/chat_intent_service.dart';
import '../../../core/services/city_service.dart';
import '../../../core/services/load_service.dart';
import '../../../core/services/user_service.dart';
import '../../../core/theme/app_theme.dart';
import '../../auth/presentation/role_selection_screen.dart';
import '../../loads/presentation/widgets/load_card.dart';
import '../../settings/presentation/api_key_screen.dart';

enum ChatSender { user, bot }

class ChatMessage {
  final ChatSender sender;
  final String text;
  final List<Load> loads;
  final List<String> quickReplies;
  final bool typing;
  final DateTime at;

  ChatMessage.user(this.text)
      : sender = ChatSender.user,
        loads = const [],
        quickReplies = const [],
        typing = false,
        at = DateTime.now();

  ChatMessage.bot(this.text, {this.loads = const [], this.quickReplies = const []})
      : sender = ChatSender.bot,
        typing = false,
        at = DateTime.now();

  ChatMessage.typing()
      : sender = ChatSender.bot,
        text = '',
        loads = const [],
        quickReplies = const [],
        typing = true,
        at = DateTime.now();
}

class ChatbotScreen extends StatefulWidget {
  const ChatbotScreen({super.key});

  @override
  State<ChatbotScreen> createState() => _ChatbotScreenState();
}

class _ChatbotScreenState extends State<ChatbotScreen> {
  final SpeechToText _speech = SpeechToText();
  final CityService _cityService = CityService();
  final LoadService _loads = LoadService.active();
  final ChatIntentService _nlu = ChatIntentService();
  final AiChatService _ai = AiChatService();
  final TextEditingController _inputCtrl = TextEditingController();
  final ScrollController _scrollCtrl = ScrollController();
  final FocusNode _inputFocus = FocusNode();

  final List<ChatMessage> _messages = [];
  ChatQuery? _lastQuery;

  bool _isListening = false;
  bool _speechAvailable = false;
  bool _speechInitialized = false;
  int _speechRetries = 0;
  String? _lastSpeechError;

  @override
  void initState() {
    super.initState();
    _greetUser();
    _initSpeech();
  }

  @override
  void dispose() {
    _inputCtrl.dispose();
    _scrollCtrl.dispose();
    _inputFocus.dispose();
    _speech.stop();
    super.dispose();
  }

  void _greetUser() {
    _messages.add(ChatMessage.bot(
      'Merhaba! Ben YükBul asistanıyım 👋\n'
      'Sana en uygun yükü bulmak için buradayım.\n\n'
      'İki il söyle veya yaz — çıkış ve varış olarak arayayım.',
      quickReplies: const [
        'Adana Konya',
        'Yakınımdaki yükler',
        'En yeni yükler',
        'Nasıl kullanılır?',
      ],
    ));
  }

  // ── Ses ─────────────────────────────────────────────────────────────────────

  Future<void> _initSpeech() async {
    try {
      _speechAvailable = await _speech.initialize(
        onStatus: (status) {
          if (status == 'done' || status == 'notListening') {
            if (mounted) setState(() => _isListening = false);
          }
        },
        onError: (err) {
          _lastSpeechError = err.errorMsg;
          if (mounted) setState(() => _isListening = false);
        },
      );
      _speechInitialized = true;
      if (mounted) setState(() {});
    } catch (_) {
      _speechAvailable = false;
      _speechInitialized = true;
    }
  }

  Future<bool> _ensureMicPermission() async {
    var status = await Permission.microphone.status;
    if (!status.isGranted) {
      status = await Permission.microphone.request();
    }
    if (status.isPermanentlyDenied) {
      _showSnack('Mikrofon izni kalıcı reddedildi. Ayarlardan aç.');
      openAppSettings();
      return false;
    }
    return status.isGranted;
  }

  Future<void> _toggleListening() async {
    if (_isListening) {
      await _speech.stop();
      setState(() => _isListening = false);
      return;
    }

    final granted = await _ensureMicPermission();
    if (!granted) {
      _showSnack('Mikrofon izni verilmedi.');
      return;
    }

    if (!_speechInitialized) await _initSpeech();

    if (!_speechAvailable) {
      // 1 kez daha dene
      if (_speechRetries < 1) {
        _speechRetries++;
        await _initSpeech();
      }
    }

    if (!_speechAvailable) {
      _botSay(
        'Ses tanıma çalışmadı 🎤\n'
        '${_lastSpeechError != null ? "Hata: $_lastSpeechError\n" : ""}'
        'Emülatörde mikrofon veya Google konuşma servisi olmayabilir.\n'
        'Yazı kutusundan yazarak da arayabilirsin — tüm komutları anlarım.',
        quickReplies: const ['Adana Konya', 'Yakınımdaki yükler', 'En yeni yükler'],
      );
      return;
    }

    setState(() {
      _isListening = true;
      _lastSpeechError = null;
    });
    await _speech.listen(
      onResult: _onSpeechResult,
      listenOptions: SpeechListenOptions(
        localeId: 'tr_TR',
        listenFor: const Duration(seconds: 10),
        pauseFor: const Duration(seconds: 3),
        partialResults: false,
      ),
    );
  }

  void _onSpeechResult(SpeechRecognitionResult result) {
    if (!result.finalResult) return;
    final text = result.recognizedWords.trim();
    if (text.isEmpty) {
      _botSay(
        'Ses algılanamadı 🤷\n'
        'Biraz daha yüksek sesle veya sessiz bir ortamda dene, ya da yazarak da sorabilirsin.',
      );
      return;
    }
    _handleUserInput(text);
  }

  // ── Girdi ─────────────────────────────────────────────────────────────────

  void _onSend() {
    final text = _inputCtrl.text.trim();
    if (text.isEmpty) return;
    _inputCtrl.clear();
    _handleUserInput(text);
  }

  void _onQuickReply(String text) {
    _handleUserInput(text);
  }

  Future<void> _handleUserInput(String text) async {
    setState(() => _messages.add(ChatMessage.user(text)));
    _scrollToBottom();

    // Yazıyor animasyonu
    setState(() => _messages.add(ChatMessage.typing()));
    _scrollToBottom();

    if (LlmConfig().isAiEnabled) {
      try {
        final turn = await _ai.send(text);
        if (!mounted) return;
        setState(() => _messages.removeWhere((m) => m.typing));
        _botSay(turn.text, loads: turn.loads);
        return;
      } on AiChatException catch (e) {
        // ignore: avoid_print
        print('[AI-ERROR] ${e.message}');
        if (!mounted) return;
        setState(() => _messages.removeWhere((m) => m.typing));
        _showSnack(
          'AI: ${e.message}',
          durationSeconds: 12,
        );
        // Aşağıdaki rule-based path'e düş.
      }
    } else {
      await Future.delayed(const Duration(milliseconds: 350));
      if (!mounted) return;
      setState(() => _messages.removeWhere((m) => m.typing));
    }

    // Rule-based fallback (AI kapalı veya çağrı başarısız).
    final query = _nlu.parse(text, previous: _lastQuery);
    _lastQuery = query;
    await _respondTo(query);
  }

  // ── Cevaplar ──────────────────────────────────────────────────────────────

  Future<void> _respondTo(ChatQuery q) async {
    switch (q.intent) {
      case ChatIntent.greet:
        _botSay(
          'Selam! 👋 Nereden nereye gidiyorsun?\n'
          'Örnek: "İstanbul Ankara" veya sadece "Adana çıkışlı" yazabilirsin.',
          quickReplies: const ['Yakınımdaki yükler', 'En yeni yükler', 'Nasıl kullanılır?'],
        );
        return;

      case ChatIntent.thanks:
        _botSay('Rica ederim 🙌 Başka bir güzergah var mı?');
        return;

      case ChatIntent.goodbye:
        _botSay('Kolay gelsin, yolun açık olsun 🚛');
        return;

      case ChatIntent.help:
        _botSay(
          'İşte yapabildiklerim:\n\n'
          '🚚 "Adana Konya" — güzergaha göre yük\n'
          '📍 "Yakınımdaki yükler" — konumundan arar\n'
          '🕒 "En yeni yükler" — son ilanlar\n'
          '💰 "En ucuz Adana Konya" — fiyata göre sırala\n'
          '🔎 "Frigo" / "TIR" / "peşin" — filtre ekle\n'
          '📊 "Kaç yük var" — sayısal özet\n\n'
          'Sesli de sorabilirsin 🎤',
          quickReplies: const ['Adana Konya', 'İstanbul çıkışlı', 'En ucuz yükler'],
        );
        return;

      case ChatIntent.nearby:
        await _respondNearby(q);
        return;

      case ChatIntent.routeSearch:
        await _respondRoute(q);
        return;

      case ChatIntent.originSearch:
        if (q.origin != null && q.destination != null) {
          await _respondRoute(q);
        } else if (q.origin != null) {
          await _respondOrigin(q);
        }
        return;

      case ChatIntent.destinationSearch:
        await _respondDestination(q);
        return;

      case ChatIntent.cheapest:
        await _respondCheapest(q);
        return;

      case ChatIntent.latest:
        await _respondLatest(q);
        return;

      case ChatIntent.stats:
        await _respondStats(q);
        return;

      case ChatIntent.filter:
        await _respondFilter(q);
        return;

      case ChatIntent.smallTalk:
        _botSay(
          'Anladım, ama yük araması için iki il ismi ver 😊\n'
          'Örnek: "Adana Konya" veya "İstanbul çıkışlı yükler"',
          quickReplies: const ['Adana Konya', 'Yakınımdaki yükler'],
        );
        return;

      case ChatIntent.unknown:
        _botSay(
          'Emin değilim 🤔 Şöyle deneyebilirsin:\n'
          '• "Adana Konya"\n'
          '• "İstanbul çıkışlı frigo"\n'
          '• "En yeni yükler"\n'
          '• "Yakınımdaki yükler"',
          quickReplies: const ['Adana Konya', 'Nasıl kullanılır?'],
        );
        return;
    }
  }

  Future<void> _respondRoute(ChatQuery q) async {
    final o = q.origin!;
    final d = q.destination!;
    _botSay('🔎 ${o.name} ➔ ${d.name} için arıyorum...');

    final exact = _applyFilters(
      await _loads.getLoads(originCity: o.name, destinationCity: d.name),
      q,
    );

    final originNeighbors = _cityService.getNeighbors(o.id).map((c) => c.name).toList();
    final destNeighbors = _cityService.getNeighbors(d.id).map((c) => c.name).toList();
    final nearby = _applyFilters(
      await _loads.getNearbyLoads(
        originCities: [o.name, ...originNeighbors],
        destinationCities: [d.name, ...destNeighbors],
        excludeOrigin: o.name,
        excludeDestination: d.name,
      ),
      q,
    );

    if (exact.isEmpty && nearby.isEmpty) {
      _botSay(
        '📭 ${o.name} ➔ ${d.name} için aktif yük yok.\n'
        'Filtreni gevşetmek ister misin veya farklı bir güzergah?',
        quickReplies: [
          'Filtresiz göster',
          '${o.name} çıkışlı tümü',
          'Yakınımdaki yükler',
        ],
      );
      return;
    }

    if (exact.isNotEmpty) {
      _botSay(
        '✅ ${o.name} ➔ ${d.name}: ${exact.length} yük buldum${_filterSummary(q)}',
        loads: exact,
      );
    }
    if (nearby.isNotEmpty) {
      _botSay(
        '🔎 Yakın illerden ${nearby.length} alternatif:',
        loads: nearby,
      );
    }
    _suggestFollowUp(q);
  }

  Future<void> _respondOrigin(ChatQuery q) async {
    final o = q.origin!;
    _botSay('🔎 ${o.name} çıkışlı yükler...');
    final list = _applyFilters(await _loads.getLoadsByOrigin(o.name), q);
    if (list.isEmpty) {
      _botSay('📭 ${o.name} çıkışlı aktif yük yok.');
      return;
    }
    _botSay(
      '✅ ${o.name} çıkışlı ${list.length} yük${_filterSummary(q)}:',
      loads: list,
    );
    _suggestFollowUp(q);
  }

  Future<void> _respondDestination(ChatQuery q) async {
    final d = q.destination!;
    _botSay('🔎 ${d.name} varışlı yükler...');
    final all = _loads.all.where((l) => _iEquals(l.destinationCity, d.name)).toList();
    final list = _applyFilters(all, q);
    if (list.isEmpty) {
      _botSay('📭 ${d.name} varışlı aktif yük yok.');
      return;
    }
    _botSay(
      '✅ ${d.name} varışlı ${list.length} yük:',
      loads: list,
    );
  }

  Future<void> _respondCheapest(ChatQuery q) async {
    List<Load> base;
    if (q.origin != null && q.destination != null) {
      base = await _loads.getLoads(
          originCity: q.origin!.name, destinationCity: q.destination!.name);
    } else if (q.origin != null) {
      base = await _loads.getLoadsByOrigin(q.origin!.name);
    } else {
      base = _loads.all;
    }
    base = _applyFilters(base, q).where((l) => l.price != null).toList();
    if (base.isEmpty) {
      _botSay('💸 Fiyat bilgisi olan uygun ilan yok.');
      return;
    }
    base.sort((a, b) => _priceValue(a.price!) - _priceValue(b.price!));
    final top = base.take(5).toList();
    _botSay('💰 En uygun fiyatlı ${top.length} ilan:', loads: top);
  }

  Future<void> _respondLatest(ChatQuery q) async {
    List<Load> base;
    if (q.origin != null && q.destination != null) {
      base = await _loads.getLoads(
          originCity: q.origin!.name, destinationCity: q.destination!.name);
    } else if (q.origin != null) {
      base = await _loads.getLoadsByOrigin(q.origin!.name);
    } else {
      base = _loads.all;
    }
    base = _applyFilters(base, q);
    base.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    final top = base.take(5).toList();
    if (top.isEmpty) {
      _botSay('📭 Yeni ilan yok.');
      return;
    }
    _botSay('🕒 En yeni ${top.length} ilan:', loads: top);
  }

  Future<void> _respondStats(ChatQuery q) async {
    final all = _loads.all;
    final activeCount = all.length;
    if (q.origin != null && q.destination != null) {
      final n = all
          .where((l) =>
              _iEquals(l.originCity, q.origin!.name) &&
              _iEquals(l.destinationCity, q.destination!.name))
          .length;
      _botSay('📊 ${q.origin!.name} ➔ ${q.destination!.name} için $n aktif ilan var.');
      return;
    }
    if (q.origin != null) {
      final n = all.where((l) => _iEquals(l.originCity, q.origin!.name)).length;
      _botSay('📊 ${q.origin!.name} çıkışlı $n aktif ilan var.');
      return;
    }
    _botSay('📊 Sistemde toplam $activeCount aktif ilan var.');
  }

  Future<void> _respondFilter(ChatQuery q) async {
    if (q.origin == null && q.destination == null) return;
    final withCtx = ChatQuery(
      intent: ChatIntent.routeSearch,
      origin: q.origin,
      destination: q.destination,
      vehicle: q.vehicle,
      body: q.body,
      payment: q.payment,
      maxTonnage: q.maxTonnage,
      minTonnage: q.minTonnage,
      rawText: q.rawText,
    );
    if (q.origin != null && q.destination != null) {
      await _respondRoute(withCtx);
    } else if (q.origin != null) {
      await _respondOrigin(withCtx);
    }
  }

  Future<void> _respondNearby(ChatQuery q) async {
    _botSay('📍 Konumun alınıyor...');
    try {
      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        _botSay(
          'Konum izni yok. Bir il adı yazarsan yine bulabilirim.',
          quickReplies: const ['Adana çıkışlı', 'İstanbul çıkışlı'],
        );
        return;
      }
      final pos = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.low,
          timeLimit: Duration(seconds: 10),
        ),
      );
      final city = _cityService.findNearestCity(pos.latitude, pos.longitude);
      if (city == null) {
        _botSay('Konum tespit edilemedi.');
        return;
      }
      await _respondOrigin(ChatQuery(intent: ChatIntent.originSearch, origin: city));
    } catch (_) {
      _botSay(
        'Konum alınamadı. Emülatörde GPS koordinatı ayarlı olmayabilir.\n'
        'Bir il adı yazabilirsin.',
        quickReplies: const ['Adana çıkışlı', 'İstanbul çıkışlı'],
      );
    }
  }

  // ── Yardımcılar ───────────────────────────────────────────────────────────

  List<Load> _applyFilters(List<Load> input, ChatQuery q) {
    return input.where((l) {
      if (q.vehicle != null && l.vehicleType != q.vehicle) return false;
      if (q.body != null && l.bodyType != q.body) return false;
      if (q.payment != null && l.paymentType != q.payment) return false;
      if (q.minTonnage != null && (l.tonnage ?? 0) < q.minTonnage!) return false;
      if (q.maxTonnage != null && (l.tonnage ?? double.infinity) > q.maxTonnage!) return false;
      return true;
    }).toList();
  }

  String _filterSummary(ChatQuery q) {
    final parts = <String>[];
    if (q.vehicle != null) parts.add(q.vehicle!.name.toUpperCase());
    if (q.body != null) parts.add(q.body!.name);
    if (q.payment == PaymentType.pesin) parts.add('peşin');
    if (q.payment == PaymentType.vadeli) parts.add('vadeli');
    if (q.minTonnage != null) parts.add('≥${q.minTonnage!.toStringAsFixed(0)} ton');
    if (q.maxTonnage != null && q.minTonnage == null) {
      parts.add('≤${q.maxTonnage!.toStringAsFixed(0)} ton');
    }
    if (parts.isEmpty) return '';
    return ' (${parts.join(", ")})';
  }

  int _priceValue(String price) {
    final digits = price.replaceAll(RegExp(r'[^\d]'), '');
    return int.tryParse(digits) ?? 0;
  }

  bool _iEquals(String a, String b) => a.toLowerCase() == b.toLowerCase();

  void _suggestFollowUp(ChatQuery q) {
    final replies = <String>[];
    if (q.body == null) replies.add('Sadece frigo');
    if (q.payment == null) replies.add('Peşin olanlar');
    replies.add('En ucuz olanı');
    replies.add('En yeni ilan');
    if (replies.length > 3) replies.removeRange(3, replies.length);
    if (replies.isNotEmpty) {
      setState(() {
        if (_messages.isNotEmpty && _messages.last.sender == ChatSender.bot) {
          final last = _messages.removeLast();
          _messages.add(ChatMessage.bot(last.text,
              loads: last.loads, quickReplies: replies));
        }
      });
    }
  }

  void _botSay(String text, {List<Load> loads = const [], List<String> quickReplies = const []}) {
    setState(() =>
        _messages.add(ChatMessage.bot(text, loads: loads, quickReplies: quickReplies)));
    _scrollToBottom();
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollCtrl.hasClients) {
        _scrollCtrl.animateTo(
          _scrollCtrl.position.maxScrollExtent,
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeOut,
        );
      }
    });
  }

  void _showSnack(String msg, {int durationSeconds = 4}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg),
        duration: Duration(seconds: durationSeconds),
        action: SnackBarAction(
          label: 'Kapat',
          onPressed: () =>
              ScaffoldMessenger.of(context).hideCurrentSnackBar(),
        ),
      ),
    );
  }

  Future<void> _switchRole() async {
    await UserService().resetRole();
    if (!mounted) return;
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (_) => const RoleSelectionScreen()),
      (route) => false,
    );
  }

  // ── UI ────────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                gradient: AppTheme.primaryGradient,
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(Icons.chat_bubble_outline,
                  color: AppTheme.primaryBlack, size: 18),
            ),
            const SizedBox(width: 10),
            const Text('YÜKBUL ASİSTAN'),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.auto_awesome_outlined),
            tooltip: 'AI Ayarları',
            onPressed: () async {
              await Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const ApiKeyScreen()),
              );
              if (mounted) setState(() {});
            },
          ),
          IconButton(
            icon: const Icon(Icons.swap_horiz),
            tooltip: 'Rolü değiştir',
            onPressed: _switchRole,
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: ListView.builder(
                controller: _scrollCtrl,
                padding: const EdgeInsets.symmetric(vertical: 12),
                itemCount: _messages.length,
                itemBuilder: (_, i) => _MessageBubble(
                  msg: _messages[i],
                  onQuickReply: _onQuickReply,
                ),
              ),
            ),
            _ChatInputBar(
              controller: _inputCtrl,
              focus: _inputFocus,
              isListening: _isListening,
              onSend: _onSend,
              onMic: _toggleListening,
            ),
          ],
        ),
      ),
    );
  }
}

// ── Mesaj Balonu ──────────────────────────────────────────────────────────────

class _MessageBubble extends StatelessWidget {
  final ChatMessage msg;
  final void Function(String) onQuickReply;

  const _MessageBubble({required this.msg, required this.onQuickReply});

  @override
  Widget build(BuildContext context) {
    if (msg.typing) return const _TypingIndicator();
    final isUser = msg.sender == ChatSender.user;
    return Column(
      crossAxisAlignment: isUser ? CrossAxisAlignment.end : CrossAxisAlignment.start,
      children: [
        Container(
          margin: EdgeInsets.only(
            left: isUser ? 60 : 12,
            right: isUser ? 12 : 60,
            top: 6,
            bottom: 4,
          ),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            gradient: isUser ? AppTheme.primaryGradient : null,
            color: isUser ? null : AppTheme.cardBackground,
            borderRadius: BorderRadius.only(
              topLeft: const Radius.circular(18),
              topRight: const Radius.circular(18),
              bottomLeft: Radius.circular(isUser ? 18 : 4),
              bottomRight: Radius.circular(isUser ? 4 : 18),
            ),
            border: isUser
                ? null
                : Border.all(color: AppTheme.divider, width: 1),
          ),
          child: Text(
            msg.text,
            style: TextStyle(
              color: isUser ? AppTheme.primaryBlack : AppTheme.textLight,
              fontSize: 15,
              height: 1.4,
              fontWeight: isUser ? FontWeight.w700 : FontWeight.w500,
            ),
          ),
        ),
        if (msg.loads.isNotEmpty) ...msg.loads.map((l) => LoadCard(load: l)),
        if (msg.quickReplies.isNotEmpty)
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 6, 12, 4),
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              children: msg.quickReplies
                  .map((r) => _QuickReplyChip(
                        label: r,
                        onTap: () => onQuickReply(r),
                      ))
                  .toList(),
            ),
          ),
      ],
    );
  }
}

class _QuickReplyChip extends StatelessWidget {
  final String label;
  final VoidCallback onTap;
  const _QuickReplyChip({required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: AppTheme.cardBackgroundAlt,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: AppTheme.primaryYellow.withValues(alpha: 0.35)),
        ),
        child: Text(
          label,
          style: const TextStyle(
            color: AppTheme.primaryYellow,
            fontSize: 13,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }
}

class _TypingIndicator extends StatefulWidget {
  const _TypingIndicator();

  @override
  State<_TypingIndicator> createState() => _TypingIndicatorState();
}

class _TypingIndicatorState extends State<_TypingIndicator>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    )..repeat();
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 6, 60, 4),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          color: AppTheme.cardBackground,
          borderRadius: const BorderRadius.only(
            topLeft: Radius.circular(18),
            topRight: Radius.circular(18),
            bottomLeft: Radius.circular(4),
            bottomRight: Radius.circular(18),
          ),
          border: Border.all(color: AppTheme.divider),
        ),
        child: AnimatedBuilder(
          animation: _ctrl,
          builder: (_, _) {
            return Row(
              mainAxisSize: MainAxisSize.min,
              children: List.generate(3, (i) {
                final t = ((_ctrl.value + i * 0.2) % 1.0);
                final opacity = 0.3 + 0.7 * (1 - (t - 0.5).abs() * 2).clamp(0.0, 1.0);
                return Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 3),
                  child: Container(
                    width: 7,
                    height: 7,
                    decoration: BoxDecoration(
                      color: AppTheme.primaryYellow.withValues(alpha: opacity),
                      shape: BoxShape.circle,
                    ),
                  ),
                );
              }),
            );
          },
        ),
      ),
    );
  }
}

// ── Girdi Çubuğu ──────────────────────────────────────────────────────────────

class _ChatInputBar extends StatelessWidget {
  final TextEditingController controller;
  final FocusNode focus;
  final bool isListening;
  final VoidCallback onSend;
  final VoidCallback onMic;

  const _ChatInputBar({
    required this.controller,
    required this.focus,
    required this.isListening,
    required this.onSend,
    required this.onMic,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
      decoration: BoxDecoration(
        color: AppTheme.bgSurface,
        border: Border(top: BorderSide(color: AppTheme.divider.withValues(alpha: 0.6))),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Expanded(
            child: TextField(
              controller: controller,
              focusNode: focus,
              style: const TextStyle(color: AppTheme.textLight, fontSize: 15),
              minLines: 1,
              maxLines: 4,
              textInputAction: TextInputAction.send,
              onSubmitted: (_) => onSend(),
              decoration: InputDecoration(
                hintText: isListening ? 'Dinleniyor...' : 'Bir mesaj yaz veya 🎤...',
                hintStyle: const TextStyle(color: AppTheme.textDim),
                filled: true,
                fillColor: AppTheme.cardBackground,
                contentPadding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(24),
                  borderSide: BorderSide.none,
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(24),
                  borderSide: BorderSide.none,
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(24),
                  borderSide: const BorderSide(color: AppTheme.primaryYellow, width: 1.5),
                ),
              ),
            ),
          ),
          const SizedBox(width: 8),
          Container(
            decoration: BoxDecoration(
              color: isListening ? AppTheme.primaryYellow : AppTheme.cardBackground,
              shape: BoxShape.circle,
              border: Border.all(
                color: isListening ? AppTheme.primaryYellow : AppTheme.divider,
              ),
            ),
            child: IconButton(
              onPressed: onMic,
              icon: Icon(
                isListening ? Icons.mic : Icons.mic_none,
                color: isListening ? AppTheme.primaryBlack : AppTheme.primaryYellow,
              ),
              iconSize: 24,
              tooltip: 'Sesli arama',
            ),
          ),
          const SizedBox(width: 6),
          Container(
            decoration: const BoxDecoration(
              gradient: AppTheme.primaryGradient,
              shape: BoxShape.circle,
            ),
            child: IconButton(
              onPressed: onSend,
              icon: const Icon(Icons.send_rounded, color: AppTheme.primaryBlack),
              iconSize: 22,
              tooltip: 'Gönder',
            ),
          ),
        ],
      ),
    );
  }
}
