// lib/features/chat/presentation/chatbot_screen.dart
// Taşıyıcı için akıllı chatbot — hem yazı hem ses ile yük arama.
// Tasarım: Mor ve siyah tonları, Image 4 referansı ile birebir uyumlu.
// Rota söylendiğinde/yazıldığında "Hangi araç?" seçenekleri:
// (Tüm araçlar, Tır, Kamyon, Kamyonet, Kırkayak, Minivan, Panelvan, Frigo).

import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:speech_to_text/speech_recognition_result.dart';
import 'package:speech_to_text/speech_to_text.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../core/config/llm_config.dart';
import '../../../core/models/city_model.dart';
import '../../../core/models/load_model.dart';
import '../../../core/services/ai_chat_service.dart';
import '../../../core/services/auth_service.dart';
import '../../../core/services/chat_intent_service.dart';
import '../../../core/services/city_service.dart';
import '../../../core/services/load_service.dart';
import '../../../core/theme/app_theme.dart';
import '../../loads/presentation/widgets/load_card.dart';
import '../../subscription/presentation/subscription_paywall_sheet.dart';

enum ChatSender { user, bot }

class ChatMessage {
  final ChatSender sender;
  final String text;
  final List<Load> loads;
  final List<String> quickReplies;
  final List<String>? vehicleOptions;
  final City? routeOrigin;
  final City? routeDestination;
  final bool typing;
  final DateTime at;

  ChatMessage.user(this.text)
      : sender = ChatSender.user,
        loads = const [],
        quickReplies = const [],
        vehicleOptions = null,
        routeOrigin = null,
        routeDestination = null,
        typing = false,
        at = DateTime.now();

  ChatMessage.bot(
    this.text, {
    this.loads = const [],
    this.quickReplies = const [],
    this.vehicleOptions,
    this.routeOrigin,
    this.routeDestination,
  })  : sender = ChatSender.bot,
        typing = false,
        at = DateTime.now();

  ChatMessage.typing()
      : sender = ChatSender.bot,
        text = '',
        loads = const [],
        quickReplies = const [],
        vehicleOptions = null,
        routeOrigin = null,
        routeDestination = null,
        typing = true,
        at = DateTime.now();
}

class ChatbotScreen extends StatefulWidget {
  const ChatbotScreen({super.key});

  @override
  State<ChatbotScreen> createState() => ChatbotScreenState();
}

class ChatbotScreenState extends State<ChatbotScreen> {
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

  static const List<String> kVehicleSelectionOptions = [
    'Tüm araçlar',
    'Tır',
    'Kamyon',
    'Kamyonet',
    'Kırkayak',
    'Minivan',
    'Panelvan',
    'Frigo',
  ];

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

  void clearHistory() {
    setState(() {
      _messages.clear();
      _lastQuery = null;
    });
    _greetUser();
  }

  void _greetUser() {
    _messages.add(ChatMessage.bot(
      'Merhaba! Ben YükBul asistanıyım 👋\n'
      'Sana en uygun yükü bulmak için buradayım.\n\n'
      'Nereye gitmek istiyorsun? Çıkış ve varış illerini söyle veya yaz.',
      quickReplies: const [
        'İstanbul Ankara',
        'Adana Konya',
        'Yakınımdaki yükler',
        'En yeni yükler',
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
        onError: (_) {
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
      _showSnack('Mikrofon izni kalıcı reddedildi. Ayarlardan açın.');
      openAppSettings();
      return false;
    }
    return status.isGranted;
  }

  Future<void> _toggleListening() async {
    if (_isListening) {
      await _speech.stop();
      setState(() => _isListening = false);
      final spoken = _inputCtrl.text.trim();
      if (spoken.isNotEmpty) {
        _inputCtrl.clear();
        _handleUserInput(spoken);
      }
      return;
    }

    final granted = await _ensureMicPermission();
    if (!granted) {
      _showSnack('Mikrofon izni verilmedi.');
      return;
    }

    if (!_speechInitialized) await _initSpeech();

    if (!_speechAvailable) {
      if (_speechRetries < 1) {
        _speechRetries++;
        await _initSpeech();
      }
    }

    if (!_speechAvailable) {
      _botSay(
        'Ses tanıma başlatılamadı 🎤\n'
        'Aşağıdaki arama çubuğuna yazarak rotanızı iletebilirsiniz.',
        quickReplies: const ['İstanbul Ankara', 'Yakınımdaki yükler'],
      );
      return;
    }

    setState(() {
      _isListening = true;
    });
    await _speech.listen(
      onResult: _onSpeechResult,
      listenOptions: SpeechListenOptions(
        localeId: 'tr_TR',
        listenFor: const Duration(seconds: 25),
        pauseFor: const Duration(milliseconds: 2200),
        partialResults: true,
        listenMode: ListenMode.dictation,
      ),
    );
  }

  void _onSpeechResult(SpeechRecognitionResult result) {
    final words = result.recognizedWords.trim();
    if (words.isNotEmpty && mounted) {
      setState(() {
        _inputCtrl.text = words;
      });
    }

    if (result.finalResult) {
      setState(() => _isListening = false);
      if (words.isEmpty) {
        _botSay('Ses algılanamadı. Lütfen tekrar deneyin veya yazın.');
        return;
      }
      _inputCtrl.clear();
      _handleUserInput(words);
    }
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
    if (text == 'YükBul PRO\'ya Geç 👑') {
      await SubscriptionPaywallSheet.show(context);
      return;
    }

    setState(() => _messages.add(ChatMessage.user(text)));
    _scrollToBottom();

    // Yazıyor animasyonu
    setState(() => _messages.add(ChatMessage.typing()));
    _scrollToBottom();

    // ─── P1 Dönüş Yükü Alarmı Kurulumu ─────────────────────────
    if (text.contains('Dönüş Alarmı Kur:')) {
      final route = text.split('Dönüş Alarmı Kur:').last.trim();
      await AuthService().addReturnAlarm(route);
      if (!mounted) return;
      setState(() => _messages.removeWhere((m) => m.typing));
      _botSay(
        '🔔 $route güzergahı için Dönüş Yükü Alarmınız başarıyla kuruldu! Bu rotada yeni bir ilan girildiğinde telefonunuza anında bildirim gönderilecektir 🚛✨',
        quickReplies: const ['Yakınımdaki yükler', 'En yeni yükler', 'İstanbul Ankara'],
      );
      return;
    }

    // ─── Yapay Zeka Günlük Arama Sınırı (Free: 5 arama, PRO: Sınırsız) ──
    final auth = AuthService();
    if (!auth.canPerformAiSearch()) {
      setState(() => _messages.removeWhere((m) => m.typing));
      _botSay(
        '🤖 Günlük ücretsiz 5 yapay zeka arama hakkınız doldu!\n'
        'Sınırsız konuşarak yük aramak ve tüm avantajlardan yararlanmak için YükBul PRO\'ya (120 ₺/ay) geçebilirsiniz.',
        quickReplies: const ['YükBul PRO\'ya Geç 👑', 'En yeni yükler'],
      );
      if (mounted) {
        await SubscriptionPaywallSheet.show(context);
      }
      return;
    }
    await auth.recordAiSearch();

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
      }
    } else {
      await Future.delayed(const Duration(milliseconds: 350));
      if (!mounted) return;
      setState(() => _messages.removeWhere((m) => m.typing));
    }

    // Rule-based niyet çözümlemesi
    final query = _nlu.parse(text, previous: _lastQuery);
    _lastQuery = query;
    await _respondTo(query);
  }

  // ── Cevaplar ──────────────────────────────────────────────────────────────

  Future<void> _respondTo(ChatQuery q) async {
    switch (q.intent) {
      case ChatIntent.greet:
        _botSay(
          'Selam! 👋 Nereden nereye gitmek istiyorsunuz?\n'
          'Örnek: "İstanbul Ankara" veya "Adana çıkışlı" yazabilirsiniz.',
          quickReplies: const ['İstanbul Ankara', 'Yakınımdaki yükler', 'En yeni yükler'],
        );
        return;

      case ChatIntent.thanks:
        _botSay('Rica ederim! Yolunuz açık olsun 🚚 Başka bir arama yapmak ister misiniz?');
        return;

      case ChatIntent.goodbye:
        _botSay('İyi yolculuklar, hayırlı işler! 🚛');
        return;

      case ChatIntent.help:
        _botSay(
          'Nasıl yardımcı olabilirim:\n\n'
          '• "İstanbul Ankara" — Güzergah için yük arar ve araç seçimi sunar\n'
          '• "Yakınımdaki yükler" — Bulunduğunuz konuma göre listeler\n'
          '• "En yeni yükler" — Son düşen ilanları getirir\n'
          '• "İstanbul çıkışlı frigo" — Doğrudan araç filtreli arar\n'
          '• Ses ikonuna dokunarak sesli de söyleyebilirsiniz 🎤',
          quickReplies: const ['İstanbul Ankara', 'Yakınımdaki yükler'],
        );
        return;

      case ChatIntent.nearby:
        await _respondNearby(q);
        return;

      case ChatIntent.routeSearch:
        await _promptVehicleSelection(q);
        return;

      case ChatIntent.originSearch:
        if (q.origin != null && q.destination != null) {
          await _promptVehicleSelection(q);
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

      case ChatIntent.setReturnAlarm:
        await _handleSetReturnAlarm(q);
        return;

      case ChatIntent.smallTalk:
        _botSay(
          'Anladım 😊 Yük araması için nereden nereye gideceğinizi söyleyin.\n'
          'Örnek: "İstanbul Ankara" veya "İzmir Bursa"',
          quickReplies: const ['İstanbul Ankara', 'Yakınımdaki yükler'],
        );
        return;

      case ChatIntent.unknown:
        // Eğer 2 il bulunabiliyorsa rota olarak değerlendir
        final cities = _cityService.findCitiesInText(q.rawText ?? '');
        if (cities.length >= 2) {
          final rq = ChatQuery(
            intent: ChatIntent.routeSearch,
            origin: cities[0],
            destination: cities[1],
            rawText: q.rawText,
          );
          _lastQuery = rq;
          await _promptVehicleSelection(rq);
          return;
        }

        _botSay(
          'Nereden nereye gitmek istiyorsunuz? Çıkış ve varış illerini yazabilirsiniz.\n'
          'Örnek: "İstanbul Ankara" veya "Adana Konya"',
          quickReplies: const ['İstanbul Ankara', 'Adana Konya', 'Yakınımdaki yükler'],
        );
        return;
    }
  }

  // ─── Araç Seçimi Sunumu (Kullanıcı Talebi 7) ──────────────────────────────
  Future<void> _promptVehicleSelection(ChatQuery q) async {
    final o = q.origin!;
    final d = q.destination!;

    // Kullanıcı zaten metinde araç belirtmişse (ör: "İstanbul Ankara tır") direkt ara
    if (q.vehicle != null || q.body != null) {
      await _executeRouteSearch(q);
      return;
    }

    // Kullanıcıdan araç seçmesini iste
    setState(() {
      _messages.add(ChatMessage.bot(
        '📍 ${o.name} ➔ ${d.name} rotası için hangi aracı kullanıyorsunuz?',
        vehicleOptions: kVehicleSelectionOptions,
        routeOrigin: o,
        routeDestination: d,
      ));
    });
    _scrollToBottom();
  }

  Future<void> onVehicleSelected(String vehicleLabel, City origin, City destination) async {
    VehicleType? vt;
    BodyType? bt;

    if (vehicleLabel == 'Tır') vt = VehicleType.tir;
    if (vehicleLabel == 'Kamyon') vt = VehicleType.kamyon;
    if (vehicleLabel == 'Kamyonet') vt = VehicleType.kamyonet;
    if (vehicleLabel == 'Kırkayak') vt = VehicleType.kirkayak;
    if (vehicleLabel == 'Minivan') vt = VehicleType.minivan;
    if (vehicleLabel == 'Panelvan') vt = VehicleType.panelvan;
    if (vehicleLabel == 'Frigo') {
      vt = VehicleType.frigo;
      bt = BodyType.frigo;
    }

    final query = ChatQuery(
      intent: ChatIntent.routeSearch,
      origin: origin,
      destination: destination,
      vehicle: vt,
      body: bt,
      rawText: vehicleLabel,
    );
    _lastQuery = query;

    // Kullanıcının araç seçimini mesaj olarak göster
    setState(() => _messages.add(ChatMessage.user('Araç: $vehicleLabel')));
    _scrollToBottom();

    // Arama yapılıyor bildirimi
    setState(() => _messages.add(ChatMessage.typing()));
    _scrollToBottom();

    await Future.delayed(const Duration(milliseconds: 300));
    if (!mounted) return;
    setState(() => _messages.removeWhere((m) => m.typing));

    await _executeRouteSearch(query, selectedLabel: vehicleLabel);
  }

  Future<void> _executeRouteSearch(ChatQuery q, {String? selectedLabel}) async {
    final o = q.origin!;
    final d = q.destination!;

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

    final filterText = selectedLabel != null && selectedLabel != 'Tüm araçlar'
        ? ' ($selectedLabel)'
        : '';

    if (exact.isEmpty && nearby.isEmpty) {
      _botSay(
        '📭 ${o.name} ➔ ${d.name}$filterText için aktif yük bulunamadı.\n'
        'Farklı bir araç tipi seçebilir veya yakın illere göz atabilirsiniz.',
        quickReplies: [
          'Tüm araçlar',
          '${o.name} çıkışlı tümü',
          'Yakınımdaki yükler',
        ],
      );
      return;
    }

    if (exact.isNotEmpty) {
      _botSay(
        '✅ ${o.name} ➔ ${d.name}$filterText: ${exact.length} aktif yük bulundu:',
        loads: exact,
      );
    }
    if (nearby.isNotEmpty) {
      _botSay(
        '🔎 Yakın güzergahlardan ${nearby.length} alternatif:',
        loads: nearby,
      );
    }

    // ─── P1 Dönüş Yükü (Backhaul Matcher) Alarmı ─────────────────
    final returnRoute = '${d.name} ➔ ${o.name}';
    final hasAlarm = AuthService().hasReturnAlarm(returnRoute);
    if (!hasAlarm) {
      _botSay(
        '🔄 Dönüş Yükü Alarmı: "$returnRoute" güzergahında boş dönmemek için yük alarmı kurmak ister misiniz?',
        quickReplies: [
          '🔔 Dönüş Alarmı Kur: $returnRoute',
          'Tüm araçlar',
          'En yeni yükler',
        ],
      );
    }
  }

  Future<void> _respondOrigin(ChatQuery q) async {
    final o = q.origin!;
    final list = _applyFilters(await _loads.getLoadsByOrigin(o.name), q);
    if (list.isEmpty) {
      _botSay('📭 ${o.name} çıkışlı aktif yük bulunamadı.');
      return;
    }
    _botSay(
      '✅ ${o.name} çıkışlı ${list.length} yük bulundu:',
      loads: list,
    );
  }

  Future<void> _respondDestination(ChatQuery q) async {
    final d = q.destination!;
    final all = _loads.all.where((l) => _iEquals(l.destinationCity, d.name)).toList();
    final list = _applyFilters(all, q);
    if (list.isEmpty) {
      _botSay('📭 ${d.name} varışlı aktif yük bulunamadı.');
      return;
    }
    _botSay(
      '✅ ${d.name} varışlı ${list.length} yük bulundu:',
      loads: list,
    );
  }

  Future<void> _respondCheapest(ChatQuery q) async {
    List<Load> base = _loads.all;
    if (q.origin != null && q.destination != null) {
      base = await _loads.getLoads(
        originCity: q.origin!.name,
        destinationCity: q.destination!.name,
      );
    }
    final filtered = _applyFilters(base, q)
      ..sort((a, b) => _priceValue(a.price ?? '0').compareTo(_priceValue(b.price ?? '0')));
    if (filtered.isEmpty) {
      _botSay('Fiyat bilgisi olan uygun yük bulunamadı.');
      return;
    }
    _botSay('💰 En uygun fiyatlı yükler:', loads: filtered.take(5).toList());
  }

  Future<void> _respondLatest(ChatQuery q) async {
    final base = _applyFilters(_loads.all, q)
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    if (base.isEmpty) {
      _botSay('Aktif yük bulunamadı.');
      return;
    }
    _botSay('🕒 En son eklenen aktif yükler:', loads: base.take(5).toList());
  }

  Future<void> _respondStats(ChatQuery q) async {
    final total = _loads.all.length;
    final app = _loads.all.where((l) => l.source == LoadSource.app).length;
    final wa = _loads.all.where((l) => l.source == LoadSource.whatsapp).length;
    _botSay(
      '📊 Sistemde şu an $total aktif yük ilanı var:\n'
      '• $app doğrudan uygulama ilanı\n'
      '• $wa canlı lojistik ağı ilanı',
      quickReplies: const ['En yeni yükler', 'İstanbul Ankara'],
    );
  }

  Future<void> _respondFilter(ChatQuery q) async {
    final base = _applyFilters(_loads.all, q);
    if (base.isEmpty) {
      _botSay('Bu filtreye uygun aktif yük bulunamadı.');
      return;
    }
    _botSay('🔎 Filtrenize uygun ${base.length} yük:', loads: base.take(5).toList());
  }

  Future<void> _handleSetReturnAlarm(ChatQuery q) async {
    String? route;
    if (q.origin != null && q.destination != null) {
      route = '${q.origin!.name} ➔ ${q.destination!.name}';
    } else if (q.origin != null) {
      route = q.origin!.name;
    } else if (q.destination != null) {
      route = q.destination!.name;
    } else if (_lastQuery?.origin != null && _lastQuery?.destination != null) {
      route = '${_lastQuery!.destination!.name} ➔ ${_lastQuery!.origin!.name}';
    } else if (_lastQuery?.origin != null) {
      route = _lastQuery!.origin!.name;
    }

    if (route != null) {
      await AuthService().addReturnAlarm(route);
      _botSay(
        '🔔 $route güzergahı için Dönüş Yükü Alarmınız başarıyla kuruldu!\n\n'
        'Bu rotada yeni bir yük ilanı sisteme düştüğünde telefonunuza anında bildirim gönderilecektir 🚛✨',
        quickReplies: const ['Yakınımdaki yükler', 'En yeni yükler'],
      );
    } else {
      _botSay(
        'Hangi güzergah için dönüş alarmı kurmak istiyorsunuz? 🤔\n\n'
        'Örnek: "Bursa dönüş alarmı kur" veya "Ankara İstanbul alarm kur" diyebilirsiniz.',
        quickReplies: const ['Bursa dönüş alarmı kur', 'Ankara dönüş alarmı kur', 'İstanbul dönüş alarmı kur'],
      );
    }
  }

  Future<void> _respondNearby(ChatQuery q) async {
    _botSay('📍 Konumunuz kontrol ediliyor...');
    try {
      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        _botSay(
          'Konum izni alınamadı. Çıkış ilinizi yazarak arayabilirsiniz.',
          quickReplies: const ['İstanbul Ankara', 'Adana Konya'],
        );
        return;
      }
      final pos = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.low,
          timeLimit: Duration(seconds: 8),
        ),
      );
      final city = _cityService.findNearestCity(pos.latitude, pos.longitude);
      if (city == null) {
        _botSay('Bulunduğunuz şehir tespit edilemedi. İl adı yazabilirsiniz.');
        return;
      }
      await _respondOrigin(ChatQuery(intent: ChatIntent.originSearch, origin: city));
    } catch (_) {
      _botSay(
        'Konum bilgisi alınamadı. Doğrudan il adı yazarak arayabilirsiniz.',
        quickReplies: const ['İstanbul Ankara', 'İzmir Bursa'],
      );
    }
  }

  List<Load> _applyFilters(List<Load> input, ChatQuery q) {
    return input.where((l) {
      if (q.vehicle != null) {
        if (q.vehicle == VehicleType.frigo) {
          final isFrigo = l.vehicleType == VehicleType.frigo ||
              l.bodyType == BodyType.frigo ||
              (l.rawText?.toLowerCase().contains('frigo') ?? false);
          if (!isFrigo) return false;
        } else if (l.vehicleType != q.vehicle) {
          return false;
        }
      }
      if (q.body != null && l.bodyType != q.body) return false;
      if (q.payment != null && l.paymentType != q.payment) return false;
      return true;
    }).toList();
  }

  int _priceValue(String price) {
    final digits = price.replaceAll(RegExp(r'[^\d]'), '');
    return int.tryParse(digits) ?? 0;
  }

  bool _iEquals(String a, String b) => a.toLowerCase() == b.toLowerCase();

  void _botSay(String text, {List<Load> loads = const [], List<String> quickReplies = const []}) {
    setState(() => _messages.add(ChatMessage.bot(text, loads: loads, quickReplies: quickReplies)));
    _scrollToBottom();
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollCtrl.hasClients) {
        _scrollCtrl.animateTo(
          _scrollCtrl.position.maxScrollExtent + 80,
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeOut,
        );
      }
    });
  }

  void _showSnack(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg),
        backgroundColor: AppTheme.cardBackgroundAlt,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isInitial = _messages.length <= 1;

    return Column(
      children: [
        // ─── Mesaj Listesi veya Hero Karşılama ─────────────────────
        Expanded(
          child: isInitial
              ? SingleChildScrollView(
                  controller: _scrollCtrl,
                  padding: const EdgeInsets.symmetric(horizontal: AppTheme.space6),
                  child: Column(
                    children: [
                      const SizedBox(height: 20),
                      // Kuş / Kanat İkonu
                      Container(
                        width: 80,
                        height: 80,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: AppTheme.cardBackground,
                          border: Border.all(
                            color: AppTheme.primaryPurpleLight.withValues(alpha: 0.4),
                            width: 1.5,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: AppTheme.primaryPurple.withValues(alpha: 0.25),
                              blurRadius: 24,
                              offset: const Offset(0, 8),
                            ),
                          ],
                        ),
                        alignment: Alignment.center,
                        child: const Icon(
                          Icons.local_shipping_rounded,
                          color: Colors.white,
                          size: 38,
                        ),
                      ),
                      const SizedBox(height: AppTheme.space4),
                      Text(
                        'Nereye gidiyorsun?',
                        style: GoogleFonts.outfit(
                          color: AppTheme.textLight,
                          fontSize: 24,
                          fontWeight: FontWeight.w800,
                        ),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: AppTheme.space2),
                      Text(
                        'Güzergahını gir, sana uygun işleri gösterelim.',
                        style: GoogleFonts.plusJakartaSans(
                          color: AppTheme.textMuted,
                          fontSize: 14,
                        ),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: AppTheme.space6),

                      // Hızlı Rota Önerileri (İstanbul ➔ Ankara & Ankara ➔ İzmir ekrana tam sığacak şekilde)
                      Row(
                        children: [
                          Expanded(
                            child: _QuickRouteChip(
                              label: 'İstanbul ➔ Ankara',
                              onTap: () => _handleUserInput('İstanbul Ankara'),
                            ),
                          ),
                          const SizedBox(width: AppTheme.space2),
                          Expanded(
                            child: _QuickRouteChip(
                              label: 'Ankara ➔ İzmir',
                              onTap: () => _handleUserInput('Ankara İzmir'),
                            ),
                          ),
                        ],
                      ),

                      const SizedBox(height: AppTheme.space5),

                      // İlk Bot Mesajı Baloncuğu
                      if (_messages.isNotEmpty)
                        _MessageBubble(
                          msg: _messages.first,
                          onQuickReply: _onQuickReply,
                          onVehicleSelected: onVehicleSelected,
                        ),
                    ],
                  ),
                )
              : ListView.builder(
                  controller: _scrollCtrl,
                  padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
                  itemCount: _messages.length,
                  itemBuilder: (_, i) => _MessageBubble(
                    msg: _messages[i],
                    onQuickReply: _onQuickReply,
                    onVehicleSelected: onVehicleSelected,
                  ),
                ),
        ),

        // ─── Alt Girdi Çubuğu (Image 4 referansı: Floating Kapsül) ─
        _ChatInputBar(
          controller: _inputCtrl,
          focus: _inputFocus,
          isListening: _isListening,
          onSend: _onSend,
          onMic: _toggleListening,
        ),
      ],
    );
  }
}

// ─── Hızlı Rota Çipi (Image 4) ────────────────────────────────────────────────

class _QuickRouteChip extends StatelessWidget {
  final String label;
  final VoidCallback onTap;

  const _QuickRouteChip({required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppTheme.radiusMd),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 11),
        decoration: BoxDecoration(
          color: AppTheme.cardBackground,
          borderRadius: BorderRadius.circular(AppTheme.radiusMd),
          border: Border.all(color: AppTheme.cardBorder, width: 1.2),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(
              Icons.location_on_outlined,
              color: AppTheme.primaryPurpleLight,
              size: 16,
            ),
            const SizedBox(width: 4),
            Flexible(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  label,
                  style: GoogleFonts.plusJakartaSans(
                    color: AppTheme.textLight,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                  ),
                  maxLines: 1,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ─── Mesaj Baloncuğu & Araç Seçim Seçenekleri ─────────────────────────────────

class _MessageBubble extends StatelessWidget {
  final ChatMessage msg;
  final ValueChanged<String> onQuickReply;
  final Function(String vehicle, City origin, City destination)? onVehicleSelected;

  const _MessageBubble({
    required this.msg,
    required this.onQuickReply,
    this.onVehicleSelected,
  });

  @override
  Widget build(BuildContext context) {
    if (msg.typing) {
      return const _TypingIndicator();
    }

    final isUser = msg.sender == ChatSender.user;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
      child: Column(
        crossAxisAlignment:
            isUser ? CrossAxisAlignment.end : CrossAxisAlignment.start,
        children: [
          // Metin Baloncuğu
          Container(
            constraints: BoxConstraints(
              maxWidth: MediaQuery.of(context).size.width * 0.82,
            ),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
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
                  : Border.all(color: AppTheme.cardBorder, width: 1.2),
            ),
            child: Text(
              msg.text,
              style: GoogleFonts.plusJakartaSans(
                color: AppTheme.textLight,
                fontSize: 14.5,
                height: 1.45,
                fontWeight: isUser ? FontWeight.w600 : FontWeight.w500,
              ),
            ),
          ),

          // ─── Araç Seçim Seçenekleri (Kullanıcı Talebi 7) ──────────
          if (msg.vehicleOptions != null &&
              msg.routeOrigin != null &&
              msg.routeDestination != null) ...[
            const SizedBox(height: AppTheme.space3),
            Padding(
              padding: const EdgeInsets.only(left: 4),
              child: Text(
                'Hangi araç ile taşıyacaksınız?',
                style: GoogleFonts.plusJakartaSans(
                  color: AppTheme.textMuted,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            const SizedBox(height: AppTheme.space2),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: msg.vehicleOptions!.map((v) {
                return _VehicleOptionChip(
                  label: v,
                  onTap: () {
                    onVehicleSelected?.call(
                      v,
                      msg.routeOrigin!,
                      msg.routeDestination!,
                    );
                  },
                );
              }).toList(),
            ),
          ],

          // ─── İlan Kartları ─────────────────────────────────────────
          if (msg.loads.isNotEmpty) ...[
            const SizedBox(height: AppTheme.space2),
            ...msg.loads.map((l) => LoadCard(load: l)),
          ],

          // ─── Hızlı Cevaplar ────────────────────────────────────────
          if (msg.quickReplies.isNotEmpty) ...[
            const SizedBox(height: AppTheme.space2),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: msg.quickReplies
                  .map((r) => _QuickReplyChip(
                        label: r,
                        onTap: () => onQuickReply(r),
                      ))
                  .toList(),
            ),
          ],
        ],
      ),
    );
  }
}

class _VehicleOptionChip extends StatelessWidget {
  final String label;
  final VoidCallback onTap;

  const _VehicleOptionChip({required this.label, required this.onTap});

  IconData get _icon {
    switch (label) {
      case 'Tır':
        return Icons.local_shipping_rounded;
      case 'Kamyon':
        return Icons.local_shipping_outlined;
      case 'Kamyonet':
        return Icons.fire_truck_outlined;
      case 'Kırkayak':
        return Icons.rv_hookup_rounded;
      case 'Minivan':
        return Icons.directions_car_rounded;
      case 'Panelvan':
        return Icons.airport_shuttle_rounded;
      case 'Frigo':
        return Icons.ac_unit_rounded;
      default:
        return Icons.apps_rounded;
    }
  }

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
          border: Border.all(
            color: AppTheme.primaryPurpleLight.withValues(alpha: 0.5),
            width: 1.2,
          ),
          boxShadow: [
            BoxShadow(
              color: AppTheme.primaryPurple.withValues(alpha: 0.15),
              blurRadius: 6,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(_icon, size: 15, color: AppTheme.primaryPurpleLight),
            const SizedBox(width: 6),
            Text(
              label,
              style: GoogleFonts.plusJakartaSans(
                color: Colors.white,
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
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
        padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 7),
        decoration: BoxDecoration(
          color: AppTheme.cardBackground,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: AppTheme.divider, width: 1.2),
        ),
        child: Text(
          label,
          style: GoogleFonts.plusJakartaSans(
            color: AppTheme.textLight,
            fontSize: 12.5,
            fontWeight: FontWeight.w500,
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
      padding: const EdgeInsets.fromLTRB(14, 6, 60, 4),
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
                final opacity =
                    0.3 + 0.7 * (1 - (t - 0.5).abs() * 2).clamp(0.0, 1.0);
                return Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 3),
                  child: Container(
                    width: 7,
                    height: 7,
                    decoration: BoxDecoration(
                      color: AppTheme.primaryPurpleLight
                          .withValues(alpha: opacity),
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

// ─── Girdi Çubuğu (Image 4 referansı: Floating Kapsül Tasarım) ────────────────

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
      padding: const EdgeInsets.fromLTRB(16, 6, 16, 12),
      color: Colors.transparent,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: BoxDecoration(
          color: AppTheme.cardBackground,
          borderRadius: BorderRadius.circular(30),
          border: Border.all(
            color: isListening ? AppTheme.warningOrange : AppTheme.cardBorder,
            width: isListening ? 1.8 : 1.2,
          ),
          boxShadow: [
            BoxShadow(
              color: isListening
                  ? AppTheme.warningOrange.withValues(alpha: 0.25)
                  : Colors.black.withValues(alpha: 0.4),
              blurRadius: isListening ? 20 : 16,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Row(
          children: [
            // Mikrofon Butonu (Aktifken renk ve vurgu değişir)
            Container(
              decoration: BoxDecoration(
                color: isListening
                    ? AppTheme.warningOrange.withValues(alpha: 0.2)
                    : Colors.transparent,
                shape: BoxShape.circle,
              ),
              child: IconButton(
                onPressed: onMic,
                icon: Icon(
                  isListening ? Icons.mic_rounded : Icons.mic_none_rounded,
                  color: isListening ? AppTheme.warningOrange : AppTheme.primaryPurpleLight,
                ),
                iconSize: 22,
                tooltip: isListening ? 'Dinlemeyi bitir ve gönder' : 'Sesli arama',
              ),
            ),

            // Giriş Alanı
            Expanded(
              child: TextField(
                controller: controller,
                focusNode: focus,
                style: GoogleFonts.plusJakartaSans(
                  color: AppTheme.textLight,
                  fontSize: 14.5,
                  fontWeight: FontWeight.w500,
                ),
                minLines: 1,
                maxLines: 3,
                textInputAction: TextInputAction.send,
                onSubmitted: (_) => onSend(),
                decoration: InputDecoration(
                  hintText: isListening
                      ? 'Dinleniyor, konuşun...'
                      : 'örn. İstanbul\'dan Ankara\'ya',
                  hintStyle: GoogleFonts.plusJakartaSans(
                    color: AppTheme.textDim,
                    fontSize: 14,
                  ),
                  border: InputBorder.none,
                  enabledBorder: InputBorder.none,
                  focusedBorder: InputBorder.none,
                  filled: false,
                  contentPadding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
                ),
              ),
            ),

            // Gönder Butonu (Image 4 referansı: Yuvarlak Koyu Buton)
            Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                gradient: AppTheme.primaryGradient,
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: AppTheme.primaryPurple.withValues(alpha: 0.35),
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: IconButton(
                onPressed: onSend,
                icon: const Icon(
                  Icons.send_rounded,
                  color: Colors.white,
                  size: 18,
                ),
                tooltip: 'Gönder',
              ),
            ),
          ],
        ),
      ),
    );
  }
}
