// lib/features/settings/presentation/api_key_screen.dart
// Kullanıcı LLM sağlayıcı seçer + ilgili API anahtarını girer.
// AI'yı tamamen kapatma toggle'ı da burada.

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../core/config/llm_config.dart';
import '../../../core/services/ai_chat_service.dart';
import '../../../core/theme/app_theme.dart';

class ApiKeyScreen extends StatefulWidget {
  const ApiKeyScreen({super.key});

  @override
  State<ApiKeyScreen> createState() => _ApiKeyScreenState();
}

class _ApiKeyScreenState extends State<ApiKeyScreen> {
  final _anthropicCtrl = TextEditingController();
  final _geminiCtrl = TextEditingController();
  final _config = LlmConfig();
  bool _obscure = true;
  late LlmProvider _provider;
  late bool _aiEnabled;

  @override
  void initState() {
    super.initState();
    _provider = _config.provider;
    _anthropicCtrl.text = _config.anthropicKey ?? '';
    _geminiCtrl.text = _config.geminiKey ?? '';
    _aiEnabled = _config.isAiEnabled ||
        (_config.anthropicKey?.isNotEmpty == true) ||
        (_config.geminiKey?.isNotEmpty == true);
  }

  @override
  void dispose() {
    _anthropicCtrl.dispose();
    _geminiCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    await _config.setProvider(_provider);
    await _config.setAnthropicKey(_anthropicCtrl.text);
    await _config.setGeminiKey(_geminiCtrl.text);
    AiChatService().reset();
    if (!mounted) return;

    final activeKey = _provider == LlmProvider.anthropic
        ? _anthropicCtrl.text.trim()
        : _geminiCtrl.text.trim();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          activeKey.isEmpty
              ? 'Seçili sağlayıcı için anahtar yok — temel modda çalışacak.'
              : '✅ Kaydedildi. ${_provider == LlmProvider.gemini ? "Gemini" : "Claude"} hazır.',
        ),
      ),
    );
  }

  Future<void> _pasteInto(TextEditingController ctrl) async {
    final data = await Clipboard.getData(Clipboard.kTextPlain);
    final text = data?.text?.trim();
    if (text != null && text.isNotEmpty) {
      setState(() => ctrl.text = text);
    }
  }

  Future<void> _toggleAi(bool v) async {
    setState(() => _aiEnabled = v);
    await _config.setAiEnabled(v);
    AiChatService().reset();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('AI AYARLARI')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // AI On/Off toggle
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppTheme.cardBackground,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: AppTheme.divider),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(Icons.auto_awesome,
                            color: AppTheme.primaryYellow, size: 20),
                        const SizedBox(width: 8),
                        const Text(
                          'AI Asistan',
                          style: TextStyle(
                            color: AppTheme.textLight,
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const Spacer(),
                        Switch(
                          value: _aiEnabled,
                          activeThumbColor: AppTheme.primaryYellow,
                          onChanged: _toggleAi,
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      _aiEnabled
                          ? 'Doğal konuşma açık. Anahtar yoksa temel moda düşer.'
                          : 'AI kapalı. Chatbot sabit intent kalıplarıyla cevap verir.',
                      style: const TextStyle(
                        color: AppTheme.textMuted,
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 20),

              // Provider picker
              const Text(
                'SAĞLAYICI',
                style: TextStyle(
                  color: AppTheme.textMuted,
                  fontSize: 12,
                  letterSpacing: 1.2,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 8),
              _ProviderCard(
                title: 'Google Gemini',
                subtitle: 'Ücretsiz — kart gerekmez. Günde 1500 istek. ✅ Önerilen',
                icon: Icons.diamond_outlined,
                selected: _provider == LlmProvider.gemini,
                onTap: () => setState(() => _provider = LlmProvider.gemini),
              ),
              const SizedBox(height: 10),
              _ProviderCard(
                title: 'Anthropic Claude',
                subtitle:
                    'Kaliteli ama önce hesabına ödeme yöntemi eklemen gerekir.',
                icon: Icons.psychology_outlined,
                selected: _provider == LlmProvider.anthropic,
                onTap: () => setState(() => _provider = LlmProvider.anthropic),
              ),

              const SizedBox(height: 20),

              // Active provider key
              if (_provider == LlmProvider.gemini) ...[
                const _KeyLabel(text: 'GEMINI API ANAHTARI'),
                const SizedBox(height: 8),
                _KeyField(
                  controller: _geminiCtrl,
                  hint: 'AIzaSy...',
                  obscure: _obscure,
                  onPaste: () => _pasteInto(_geminiCtrl),
                  onToggleObscure: () => setState(() => _obscure = !_obscure),
                ),
                const SizedBox(height: 8),
                _HelpBlock(
                  icon: Icons.info_outline,
                  color: AppTheme.accentIndigo,
                  title: 'Nasıl alınır (2 dk)',
                  body:
                      '1) aistudio.google.com/apikey → Google hesabınla giriş\n'
                      '2) "Create API key" → "Create API key in new project"\n'
                      '3) AIzaSy... ile başlayan anahtarı buraya yapıştır\n\n'
                      'Ödeme bilgisi VE kart istemiyor. Free tier: 1500 req/gün.',
                ),
              ] else ...[
                const _KeyLabel(text: 'ANTHROPIC API ANAHTARI'),
                const SizedBox(height: 8),
                _KeyField(
                  controller: _anthropicCtrl,
                  hint: 'sk-ant-...',
                  obscure: _obscure,
                  onPaste: () => _pasteInto(_anthropicCtrl),
                  onToggleObscure: () => setState(() => _obscure = !_obscure),
                ),
                const SizedBox(height: 8),
                _HelpBlock(
                  icon: Icons.warning_amber_outlined,
                  color: AppTheme.warningOrange,
                  title: '"Invalid API key" alıyor musun?',
                  body:
                      'Anthropic yeni hesaplarda API kullanmadan önce ödeme '
                      'yöntemi eklenmesini ister (\$5 kredi verse bile).\n\n'
                      'console.anthropic.com > Plans & Billing > Add Payment Method\n\n'
                      'Ödeme eklemek istemiyorsan yukarıdan Gemini\'ye geç — o ücretsiz.',
                ),
              ],

              const SizedBox(height: 16),
              ElevatedButton.icon(
                onPressed: _save,
                icon: const Icon(Icons.save_outlined),
                label: const Text('KAYDET'),
              ),
              const SizedBox(height: 12),
              const Text(
                'Anahtar bu cihazda saklanır. Üretim için sunucu proxy önerilir.',
                style: TextStyle(color: AppTheme.textDim, fontSize: 12),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ProviderCard extends StatelessWidget {
  final String title;
  final String subtitle;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  const _ProviderCard({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppTheme.cardBackground,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: selected ? AppTheme.primaryYellow : AppTheme.divider,
            width: selected ? 2 : 1,
          ),
        ),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: (selected ? AppTheme.primaryYellow : AppTheme.textMuted)
                    .withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon,
                  color: selected
                      ? AppTheme.primaryYellow
                      : AppTheme.textMuted,
                  size: 22),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      color: AppTheme.textLight,
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: const TextStyle(
                      color: AppTheme.textMuted,
                      fontSize: 12,
                      height: 1.35,
                    ),
                  ),
                ],
              ),
            ),
            Icon(
              selected
                  ? Icons.radio_button_checked
                  : Icons.radio_button_unchecked,
              color: selected ? AppTheme.primaryYellow : AppTheme.textDim,
              size: 22,
            ),
          ],
        ),
      ),
    );
  }
}

class _KeyLabel extends StatelessWidget {
  final String text;
  const _KeyLabel({required this.text});

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: const TextStyle(
        color: AppTheme.textMuted,
        fontSize: 12,
        letterSpacing: 1.2,
        fontWeight: FontWeight.w700,
      ),
    );
  }
}

class _KeyField extends StatelessWidget {
  final TextEditingController controller;
  final String hint;
  final bool obscure;
  final VoidCallback onPaste;
  final VoidCallback onToggleObscure;

  const _KeyField({
    required this.controller,
    required this.hint,
    required this.obscure,
    required this.onPaste,
    required this.onToggleObscure,
  });

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      obscureText: obscure,
      style: const TextStyle(color: AppTheme.textLight, fontSize: 14),
      decoration: InputDecoration(
        hintText: hint,
        prefixIcon: const Icon(Icons.vpn_key_outlined),
        suffixIcon: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            IconButton(
              tooltip: 'Yapıştır',
              icon: const Icon(Icons.paste),
              onPressed: onPaste,
            ),
            IconButton(
              tooltip: obscure ? 'Göster' : 'Gizle',
              icon: Icon(obscure
                  ? Icons.visibility_outlined
                  : Icons.visibility_off_outlined),
              onPressed: onToggleObscure,
            ),
          ],
        ),
      ),
    );
  }
}

class _HelpBlock extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String title;
  final String body;

  const _HelpBlock({
    required this.icon,
    required this.color,
    required this.title,
    required this.body,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withValues(alpha: 0.4)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: color, size: 18),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  title,
                  style: TextStyle(
                    color: color,
                    fontWeight: FontWeight.w700,
                    fontSize: 14,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            body,
            style: const TextStyle(
              color: AppTheme.textLight,
              fontSize: 12,
              height: 1.5,
            ),
          ),
        ],
      ),
    );
  }
}
