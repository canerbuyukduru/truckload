// lib/features/auth/presentation/phone_otp_screen.dart
// Telefon numarası ve SMS OTP doğrulama ekranı.
// Tasarım: Mor & Siyah gradyan, şık pin kutuları, KVKK onayı ve demo SMS desteği.

import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../core/services/auth_service.dart';
import '../../../core/services/sms_protection_service.dart';
import '../../../core/services/user_service.dart';
import '../../../core/theme/app_theme.dart';
import '../../driver/presentation/driver_main_shell.dart';
import '../../loads/presentation/screens/shipper_home_screen.dart';

class PhoneOtpScreen extends StatefulWidget {
  final UserRole role;

  const PhoneOtpScreen({
    super.key,
    required this.role,
  });

  @override
  State<PhoneOtpScreen> createState() => _PhoneOtpScreenState();
}

class _PhoneOtpScreenState extends State<PhoneOtpScreen> {
  final TextEditingController _phoneCtrl = TextEditingController();
  final TextEditingController _otpCtrl = TextEditingController();
  final FocusNode _phoneFocus = FocusNode();
  final FocusNode _otpFocus = FocusNode();

  bool _isOtpSent = false;
  bool _agreedToTerms = true;
  bool _isLoading = false;
  int _resendCountdown = 45;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _phoneCtrl.text = '506 020 62 20'; // Kolay test için hazır doldurulmuş
  }

  @override
  void dispose() {
    _timer?.cancel();
    _phoneCtrl.dispose();
    _otpCtrl.dispose();
    _phoneFocus.dispose();
    _otpFocus.dispose();
    super.dispose();
  }

  void _startTimer() {
    _timer?.cancel();
    setState(() => _resendCountdown = 45);
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) return;
      if (_resendCountdown > 1) {
        setState(() => _resendCountdown--);
      } else {
        t.cancel();
        setState(() => _resendCountdown = 0);
      }
    });
  }

  Future<void> _sendCode() async {
    final raw = _phoneCtrl.text.replaceAll(RegExp(r'\D'), '');
    if (raw.length < 10) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Lütfen geçerli 10 haneli bir telefon numarası girin (5XX...)'),
          backgroundColor: AppTheme.errorRed,
        ),
      );
      return;
    }
    if (!_agreedToTerms) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Lütfen sözleşmeyi ve KVKK onayını kabul edin.'),
          backgroundColor: AppTheme.errorRed,
        ),
      );
      return;
    }

    // ─── SMS Bombing & Maliyet Koruması Kontrolü ─────────────────────
    final protection = await SmsProtectionService().canSendSms(_phoneCtrl.text);
    if (!protection.allowed) {
      if (!mounted) return;
      showDialog(
        context: context,
        builder: (ctx) => AlertDialog(
          backgroundColor: AppTheme.cardBackground,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppTheme.radiusLg),
            side: const BorderSide(color: AppTheme.errorRed, width: 1.2),
          ),
          title: Row(
            children: [
              const Icon(Icons.shield_outlined, color: AppTheme.errorRed, size: 22),
              const SizedBox(width: AppTheme.space2),
              Text(
                'SMS Güvenlik Limiti',
                style: GoogleFonts.outfit(
                  color: AppTheme.textLight,
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          content: Text(
            protection.errorMessage ?? 'SMS gönderim limitine ulaşıldı.',
            style: GoogleFonts.plusJakartaSans(
              color: AppTheme.textMuted,
              fontSize: 14,
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Anladım'),
            ),
          ],
        ),
      );
      return;
    }

    setState(() {
      _isLoading = true;
    });

    await Future.delayed(const Duration(milliseconds: 600));
    await SmsProtectionService().recordSmsSent(_phoneCtrl.text);

    if (!mounted) return;
    setState(() {
      _isLoading = false;
      _isOtpSent = true;
      _otpCtrl.text = '123456'; // Hızlı demo deneyimi için otomatik hazır kod
    });
    _startTimer();
    _otpFocus.requestFocus();

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            const Icon(Icons.sms_rounded, color: AppTheme.textLight, size: 20),
            const SizedBox(width: AppTheme.space3),
            const Expanded(
              child: Text('SMS Gönderildi! Demo Kodunuz: 123456'),
            ),
          ],
        ),
        backgroundColor: AppTheme.primaryPurpleDark,
        duration: const Duration(seconds: 4),
      ),
    );
  }

  Future<void> _verifyOtp() async {
    final code = _otpCtrl.text.trim();
    if (code.length < 6) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Lütfen 6 haneli doğrulama kodunu girin.'),
          backgroundColor: AppTheme.errorRed,
        ),
      );
      return;
    }

    setState(() => _isLoading = true);

    await Future.delayed(const Duration(milliseconds: 500));
    final fullPhone = '+90 ${_phoneCtrl.text.trim()}';
    await AuthService().loginWithPhone(fullPhone);
    await UserService().setRole(widget.role);

    if (!mounted) return;
    setState(() => _isLoading = false);

    // Taşıyıcı ise doğrudan 3 sekmeli Driver Shell'e (Chatbot'a), yük sahibi ise ShipperHomeScreen'e yönlendir
    Widget nextScreen = widget.role == UserRole.carrier
        ? const DriverMainShell()
        : const ShipperHomeScreen();

    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (_) => nextScreen),
      (route) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    final roleName = widget.role == UserRole.carrier ? 'Taşıyıcı' : 'Yük Sahibi';

    return Scaffold(
      backgroundColor: AppTheme.bgSurface,
      body: Container(
        decoration: const BoxDecoration(
          gradient: AppTheme.bgGradient,
        ),
        child: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(
              horizontal: AppTheme.space6,
              vertical: AppTheme.space4,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // ─── Geri Butonu ───────────────────────────────────────────
                Align(
                  alignment: Alignment.centerLeft,
                  child: InkWell(
                    onTap: () {
                      if (_isOtpSent) {
                        setState(() => _isOtpSent = false);
                      } else {
                        Navigator.pop(context);
                      }
                    },
                    borderRadius: BorderRadius.circular(AppTheme.radiusXl),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppTheme.space3 + 2,
                        vertical: AppTheme.space2,
                      ),
                      decoration: BoxDecoration(
                        color: AppTheme.cardBackgroundAlt,
                        borderRadius: BorderRadius.circular(AppTheme.radiusXl),
                        border: Border.all(color: AppTheme.divider, width: 1),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.arrow_back_ios_new_rounded,
                              size: 14, color: AppTheme.textLight),
                          const SizedBox(width: AppTheme.space2),
                          Text(
                            'Geri',
                            style: GoogleFonts.plusJakartaSans(
                              color: AppTheme.textLight,
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),

                const SizedBox(height: AppTheme.space4),

                // ─── Logo & Slogan ─────────────────────────────────────────
                Center(
                  child: Column(
                    children: [
                      Container(
                        width: 72,
                        height: 72,
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            colors: [Color(0xFF261245), Color(0xFF140828)],
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          ),
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: AppTheme.primaryPurpleLight.withValues(alpha: 0.5),
                            width: 1.5,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: AppTheme.primaryPurple.withValues(alpha: 0.25),
                              blurRadius: 20,
                              offset: const Offset(0, 6),
                            ),
                          ],
                        ),
                        alignment: Alignment.center,
                        child: const Icon(
                          Icons.local_shipping_rounded,
                          color: AppTheme.textLight,
                          size: 34,
                        ),
                      ),
                      const SizedBox(height: AppTheme.space3),
                      Text(
                        'YükBul',
                        style: GoogleFonts.outfit(
                          color: AppTheme.textLight,
                          fontSize: 26,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -0.5,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Lojistiğe Yeni Bakış',
                        style: GoogleFonts.plusJakartaSans(
                          color: AppTheme.textMuted,
                          fontSize: 13,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      const SizedBox(height: AppTheme.space3),
                      // Rol Rozeti
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppTheme.space4,
                          vertical: AppTheme.space1 + 1,
                        ),
                        decoration: BoxDecoration(
                          color: AppTheme.cardBackgroundAlt,
                          borderRadius: BorderRadius.circular(AppTheme.radiusXl),
                          border: Border.all(
                            color: AppTheme.primaryPurpleLight.withValues(alpha: 0.3),
                            width: 1,
                          ),
                        ),
                        child: Text(
                          roleName,
                          style: GoogleFonts.plusJakartaSans(
                            color: AppTheme.primaryPurpleLight,
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: AppTheme.space6),

                // ─── Ekran 1: Telefon Numarası Girişi ──────────────────────
                if (!_isOtpSent) ...[
                  Text(
                    'Telefonunla giriş yap',
                    style: GoogleFonts.outfit(
                      color: AppTheme.textLight,
                      fontSize: 22,
                      fontWeight: FontWeight.w700,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: AppTheme.space5),

                  Text(
                    'Telefon Numarası *',
                    style: GoogleFonts.plusJakartaSans(
                      color: AppTheme.textLight,
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: AppTheme.space2),

                  // Telefon Input Kutusu
                  Container(
                    decoration: BoxDecoration(
                      color: AppTheme.cardBackground,
                      borderRadius: BorderRadius.circular(AppTheme.radiusMd),
                      border: Border.all(color: AppTheme.cardBorder, width: 1.2),
                    ),
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppTheme.space4,
                      vertical: AppTheme.space1,
                    ),
                    child: Row(
                      children: [
                        Text('🇹🇷', style: const TextStyle(fontSize: 20)),
                        const SizedBox(width: AppTheme.space2),
                        Text(
                          '+90',
                          style: GoogleFonts.plusJakartaSans(
                            color: AppTheme.textLight,
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(width: AppTheme.space3),
                        Container(
                          width: 1,
                          height: 24,
                          color: AppTheme.divider,
                        ),
                        const SizedBox(width: AppTheme.space3),
                        Expanded(
                          child: TextField(
                            controller: _phoneCtrl,
                            focusNode: _phoneFocus,
                            keyboardType: TextInputType.phone,
                            inputFormatters: [
                              FilteringTextInputFormatter.digitsOnly,
                              LengthLimitingTextInputFormatter(10),
                            ],
                            style: GoogleFonts.plusJakartaSans(
                              color: AppTheme.textLight,
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                              letterSpacing: 1.2,
                            ),
                            decoration: InputDecoration(
                              hintText: '5XX XXX XX XX',
                              hintStyle: GoogleFonts.plusJakartaSans(
                                color: AppTheme.textDim,
                                fontSize: 15,
                              ),
                              border: InputBorder.none,
                              enabledBorder: InputBorder.none,
                              focusedBorder: InputBorder.none,
                              filled: false,
                              contentPadding: EdgeInsets.zero,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: AppTheme.space4),

                  // KVKK ve Onay Kutusu
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SizedBox(
                        width: 24,
                        height: 24,
                        child: Checkbox(
                          value: _agreedToTerms,
                          activeColor: AppTheme.primaryPurple,
                          checkColor: Colors.white,
                          side: const BorderSide(color: AppTheme.textDim, width: 1.5),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(4),
                          ),
                          onChanged: (v) => setState(() => _agreedToTerms = v ?? false),
                        ),
                      ),
                      const SizedBox(width: AppTheme.space3),
                      Expanded(
                        child: Text.rich(
                          TextSpan(
                            text: 'KVKK, Gizlilik Politikası ',
                            style: GoogleFonts.plusJakartaSans(
                              color: AppTheme.textMuted,
                              fontSize: 12,
                              decoration: TextDecoration.underline,
                            ),
                            children: [
                              TextSpan(
                                text: 've ',
                                style: GoogleFonts.plusJakartaSans(
                                  decoration: TextDecoration.none,
                                ),
                              ),
                              const TextSpan(
                                text: 'Kullanıcı Sözleşmesi',
                                style: TextStyle(decoration: TextDecoration.underline),
                              ),
                              const TextSpan(
                                text: '\'ni okudum ve kabul ediyorum.',
                                style: TextStyle(decoration: TextDecoration.none),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: AppTheme.space6),

                  // Kod Gönder Butonu (Mor Gradyan Pill)
                  Container(
                    height: 52,
                    decoration: BoxDecoration(
                      gradient: _agreedToTerms
                          ? AppTheme.primaryGradient
                          : LinearGradient(
                              colors: [
                                AppTheme.cardBackgroundAlt,
                                AppTheme.cardBackgroundAlt
                              ],
                            ),
                      borderRadius: BorderRadius.circular(AppTheme.radiusXl),
                      boxShadow: _agreedToTerms
                          ? [
                              BoxShadow(
                                color: AppTheme.primaryPurple.withValues(alpha: 0.35),
                                blurRadius: 16,
                                offset: const Offset(0, 6),
                              ),
                            ]
                          : null,
                    ),
                    child: ElevatedButton(
                      onPressed: (_agreedToTerms && !_isLoading) ? _sendCode : null,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.transparent,
                        shadowColor: Colors.transparent,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(AppTheme.radiusXl),
                        ),
                      ),
                      child: _isLoading
                          ? const SizedBox(
                              width: 22,
                              height: 22,
                              child: CircularProgressIndicator(
                                strokeWidth: 2.2,
                                color: Colors.white,
                              ),
                            )
                          : Text(
                              'Kod Gönder',
                              style: GoogleFonts.plusJakartaSans(
                                color: _agreedToTerms
                                    ? Colors.white
                                    : AppTheme.textDim,
                                fontSize: 16,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                    ),
                  ),
                ]

                // ─── Ekran 2: SMS OTP Doğrulama ───────────────────────────
                else ...[
                  Text(
                    'Doğrulama',
                    style: GoogleFonts.outfit(
                      color: AppTheme.textLight,
                      fontSize: 24,
                      fontWeight: FontWeight.w800,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: AppTheme.space2),
                  Text(
                    'Numaranıza gönderilen 6 haneli doğrulama kodunu girin.\nKod birkaç dakika içinde gelebilir.',
                    style: GoogleFonts.plusJakartaSans(
                      color: AppTheme.textMuted,
                      fontSize: 13,
                      height: 1.45,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: AppTheme.space2),
                  Text(
                    '+90 ${_phoneCtrl.text.trim()}',
                    style: GoogleFonts.plusJakartaSans(
                      color: AppTheme.textLight,
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                    ),
                    textAlign: TextAlign.center,
                  ),

                  const SizedBox(height: AppTheme.space6),

                  // 6 Haneli PIN Kutuları
                  _buildPinInput(),

                  const SizedBox(height: AppTheme.space4),

                  // Demo İpucu
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppTheme.space4,
                      vertical: AppTheme.space2,
                    ),
                    decoration: BoxDecoration(
                      color: AppTheme.primaryPurpleDark.withValues(alpha: 0.25),
                      borderRadius: BorderRadius.circular(AppTheme.radiusMd),
                      border: Border.all(
                        color: AppTheme.primaryPurpleLight.withValues(alpha: 0.3),
                        width: 1,
                      ),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(
                          Icons.verified_user_rounded,
                          size: 16,
                          color: AppTheme.primaryPurpleLight,
                        ),
                        const SizedBox(width: AppTheme.space2),
                        Text(
                          'Test SMS Kodu: 123456',
                          style: GoogleFonts.plusJakartaSans(
                            color: AppTheme.textLight,
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: AppTheme.space6),

                  // Doğrula Butonu
                  Container(
                    height: 52,
                    decoration: BoxDecoration(
                      gradient: AppTheme.primaryGradient,
                      borderRadius: BorderRadius.circular(AppTheme.radiusXl),
                      boxShadow: [
                        BoxShadow(
                          color: AppTheme.primaryPurple.withValues(alpha: 0.35),
                          blurRadius: 16,
                          offset: const Offset(0, 6),
                        ),
                      ],
                    ),
                    child: ElevatedButton(
                      onPressed: _isLoading ? null : _verifyOtp,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.transparent,
                        shadowColor: Colors.transparent,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(AppTheme.radiusXl),
                        ),
                      ),
                      child: _isLoading
                          ? const SizedBox(
                              width: 22,
                              height: 22,
                              child: CircularProgressIndicator(
                                strokeWidth: 2.2,
                                color: Colors.white,
                              ),
                            )
                          : Text(
                              'Doğrula',
                              style: GoogleFonts.plusJakartaSans(
                                color: Colors.white,
                                fontSize: 16,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                    ),
                  ),

                  const SizedBox(height: AppTheme.space4),

                  // Tekrar Kod Gönder
                  Center(
                    child: TextButton(
                      onPressed: _resendCountdown == 0 ? _sendCode : null,
                      child: Text(
                        _resendCountdown > 0
                            ? 'Tekrar Kod Gönder (${_resendCountdown}s)'
                            : 'Kodu Tekrar Gönder',
                        style: GoogleFonts.plusJakartaSans(
                          color: _resendCountdown > 0
                              ? AppTheme.textDim
                              : AppTheme.primaryPurpleLight,
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildPinInput() {
    final text = _otpCtrl.text;
    return GestureDetector(
      onTap: () => _otpFocus.requestFocus(),
      child: Stack(
        alignment: Alignment.center,
        children: [
          // Görünmez gerçek TextField
          Opacity(
            opacity: 0.0,
            child: TextField(
              controller: _otpCtrl,
              focusNode: _otpFocus,
              keyboardType: TextInputType.number,
              inputFormatters: [
                FilteringTextInputFormatter.digitsOnly,
                LengthLimitingTextInputFormatter(6),
              ],
              onChanged: (val) {
                setState(() {});
                if (val.length == 6) {
                  _verifyOtp();
                }
              },
            ),
          ),

          // 6 Ayrı Kutu
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: List.generate(6, (index) {
              final isFilled = index < text.length;
              final isCurrent = index == text.length;
              final digit = isFilled ? text[index] : '';

              return Container(
                width: 48,
                height: 54,
                decoration: BoxDecoration(
                  color: AppTheme.cardBackground,
                  borderRadius: BorderRadius.circular(AppTheme.radiusMd),
                  border: Border.all(
                    color: isCurrent
                        ? AppTheme.primaryPurpleLight
                        : isFilled
                            ? AppTheme.cardBorder
                            : AppTheme.divider,
                    width: isCurrent ? 2 : 1.2,
                  ),
                  boxShadow: isCurrent
                      ? [
                          BoxShadow(
                            color: AppTheme.primaryPurple.withValues(alpha: 0.25),
                            blurRadius: 8,
                            offset: const Offset(0, 2),
                          ),
                        ]
                      : null,
                ),
                alignment: Alignment.center,
                child: Text(
                  digit,
                  style: GoogleFonts.outfit(
                    color: AppTheme.textLight,
                    fontSize: 22,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              );
            }),
          ),
        ],
      ),
    );
  }
}
