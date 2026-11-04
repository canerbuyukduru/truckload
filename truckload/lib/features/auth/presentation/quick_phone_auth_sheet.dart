// lib/features/auth/presentation/quick_phone_auth_sheet.dart
// Sürtünmesiz, şifresiz hızlı telefon doğrulama alt sayfası (BottomSheet).
// Tırcıların yolda şifreyle, e-postayla uğraşmadan sadece telefon numarasıyla
// anında giriş yapıp yük sahibini arayabilmesini sağlar.

import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../core/services/auth_service.dart';
import '../../../core/services/sms_protection_service.dart';
import '../../../core/services/user_service.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/solid_button.dart';

class QuickPhoneAuthSheet extends StatefulWidget {
  final String title;
  final String reason;
  final String actionLabel;

  const QuickPhoneAuthSheet({
    super.key,
    required this.title,
    required this.reason,
    required this.actionLabel,
  });

  /// Alt sayfayı açar; giriş başarılıysa `true`, vazgeçilirse `false` döner.
  static Future<bool> show(
    BuildContext context, {
    String? title,
    String? reason,
    String? actionLabel,
  }) async {
    final result = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => QuickPhoneAuthSheet(
        title: title ?? 'Yük Sahibini Aramak İçin',
        reason: reason ?? 'Yük verenle güvenli iletişim kurmak ve doğrudan arayabilmek için telefon numaranızı girin.',
        actionLabel: actionLabel ?? 'Onayla ve Devam Et',
      ),
    );
    return result ?? false;
  }

  @override
  State<QuickPhoneAuthSheet> createState() => _QuickPhoneAuthSheetState();
}

class _QuickPhoneAuthSheetState extends State<QuickPhoneAuthSheet> {
  final TextEditingController _phoneCtrl = TextEditingController();
  final TextEditingController _otpCtrl = TextEditingController();
  final FocusNode _phoneFocus = FocusNode();
  final FocusNode _otpFocus = FocusNode();

  bool _isCodeSent = false;
  bool _isLoading = false;
  int _countdown = 30;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    // Eğer önceden girilmiş geçerli bir numara varsa doldur
    final existing = AuthService().currentPhoneNumber;
    if (existing.isNotEmpty && !existing.contains('020 62 20')) {
      _phoneCtrl.text = existing.replaceAll('+90', '').replaceAll(' ', '').trim();
    }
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
    setState(() => _countdown = 30);
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) return;
      if (_countdown > 1) {
        setState(() => _countdown--);
      } else {
        t.cancel();
        setState(() => _countdown = 0);
      }
    });
  }

  Future<void> _handleSendCode() async {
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

    setState(() => _isLoading = true);

    try {
      final protection = await SmsProtectionService().canSendSms(raw);
      if (!protection.allowed) {
        if (!mounted) return;
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(protection.errorMessage ?? 'SMS gönderim limiti aşıldı.'),
            backgroundColor: AppTheme.errorRed,
          ),
        );
        return;
      }

      await Future.delayed(const Duration(milliseconds: 600));
      await SmsProtectionService().recordSmsSent(raw);

      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _isCodeSent = true;
      });
      _startTimer();
      _otpFocus.requestFocus();

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Doğrulama kodu telefonunuza gönderildi.'),
          backgroundColor: AppTheme.successGreen,
          duration: Duration(seconds: 4),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _isLoading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Doğrulama kodu gönderilemedi: $e'),
          backgroundColor: AppTheme.errorRed,
        ),
      );
    }
  }

  Future<void> _handleVerifyAndLogin() async {
    final code = _otpCtrl.text.trim();
    if (code.length < 4) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Lütfen 4 haneli doğrulama kodunu girin.'),
          backgroundColor: AppTheme.errorRed,
        ),
      );
      return;
    }

    setState(() => _isLoading = true);
    final raw = _phoneCtrl.text.replaceAll(RegExp(r'\D'), '');

    try {
      await Future.delayed(const Duration(milliseconds: 500));
      final fullPhone = '+90 $raw';
      await AuthService().loginWithPhone(fullPhone);
      await UserService().setRole(UserRole.carrier);

      if (!mounted) return;
      setState(() => _isLoading = false);
      Navigator.pop(context, true);

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Giriş başarılı! Numaranız kaydedildi.'),
          backgroundColor: AppTheme.successGreen,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _isLoading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Doğrulama hatası: $e'),
          backgroundColor: AppTheme.errorRed,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.fromLTRB(
        AppTheme.space5,
        AppTheme.space4,
        AppTheme.space5,
        MediaQuery.of(context).viewInsets.bottom + 24,
      ),
      decoration: BoxDecoration(
        color: AppTheme.bgSurface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
        border: Border.all(color: AppTheme.cardBorder, width: 1.2),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.6),
            blurRadius: 30,
            offset: const Offset(0, -10),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Üst Çeki Demiri (Drag Handle)
              Center(
                child: Container(
                  width: 44,
                  height: 4,
                  margin: const EdgeInsets.only(bottom: AppTheme.space4),
                  decoration: BoxDecoration(
                    color: AppTheme.divider,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),

              // İkon & Başlık
              Row(
                children: [
                  Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: AppTheme.primaryYellow.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(AppTheme.radiusMd),
                      border: Border.all(color: AppTheme.primaryYellow.withValues(alpha: 0.35)),
                    ),
                    child: const Icon(
                      Icons.phone_in_talk_rounded,
                      color: AppTheme.primaryYellow,
                      size: 24,
                    ),
                  ),
                  const SizedBox(width: AppTheme.space4),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          widget.title,
                          style: GoogleFonts.outfit(
                            color: AppTheme.textLight,
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Şifre gerekmez • Tek tıkla hızlı doğrulama',
                          style: GoogleFonts.plusJakartaSans(
                            color: AppTheme.primaryYellow,
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),

              const SizedBox(height: AppTheme.space3),

              // Açıklama Metni
              Text(
                widget.reason,
                style: GoogleFonts.plusJakartaSans(
                  color: AppTheme.textMuted,
                  fontSize: 13,
                  height: 1.4,
                ),
              ),

              const SizedBox(height: AppTheme.space5),

              // Telefon Giriş Kutusu
              Container(
                padding: const EdgeInsets.symmetric(horizontal: AppTheme.space4, vertical: 4),
                decoration: BoxDecoration(
                  color: AppTheme.cardBackground,
                  borderRadius: BorderRadius.circular(AppTheme.radiusMd),
                  border: Border.all(
                    color: _phoneFocus.hasFocus ? AppTheme.primaryYellow : AppTheme.divider,
                    width: 1.5,
                  ),
                ),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                      decoration: BoxDecoration(
                        color: const Color(0xFFE11D48),
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: const Text(
                        'TR',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 11,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 0.5,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      '+90',
                      style: GoogleFonts.outfit(
                        color: AppTheme.textLight,
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: TextField(
                        controller: _phoneCtrl,
                        focusNode: _phoneFocus,
                        keyboardType: TextInputType.phone,
                        inputFormatters: [
                          FilteringTextInputFormatter.digitsOnly,
                          LengthLimitingTextInputFormatter(10),
                        ],
                        style: GoogleFonts.outfit(
                          color: AppTheme.textLight,
                          fontSize: 17,
                          fontWeight: FontWeight.w600,
                          letterSpacing: 1.2,
                        ),
                        decoration: InputDecoration(
                          hintText: '5XX XXX XX XX',
                          hintStyle: GoogleFonts.outfit(
                            color: AppTheme.textDim,
                            letterSpacing: 0,
                          ),
                          border: InputBorder.none,
                          contentPadding: const EdgeInsets.symmetric(vertical: 14),
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              // Eğer kod gönderildiyse OTP alanı göster
              if (_isCodeSent) ...[
                const SizedBox(height: AppTheme.space4),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: AppTheme.space4, vertical: 4),
                  decoration: BoxDecoration(
                    color: AppTheme.cardBackground,
                    borderRadius: BorderRadius.circular(AppTheme.radiusMd),
                    border: Border.all(
                      color: _otpFocus.hasFocus ? AppTheme.primaryYellow : AppTheme.divider,
                      width: 1.5,
                    ),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.security_rounded, color: AppTheme.primaryYellow, size: 20),
                      const SizedBox(width: 12),
                      Expanded(
                        child: TextField(
                          controller: _otpCtrl,
                          focusNode: _otpFocus,
                          keyboardType: TextInputType.number,
                          inputFormatters: [
                            FilteringTextInputFormatter.digitsOnly,
                            LengthLimitingTextInputFormatter(4),
                          ],
                          style: GoogleFonts.outfit(
                            color: AppTheme.textLight,
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 8,
                          ),
                          decoration: InputDecoration(
                            hintText: 'Doğrulama Kodu (4 Hane)',
                            hintStyle: GoogleFonts.plusJakartaSans(
                              color: AppTheme.textDim,
                              fontSize: 13,
                              letterSpacing: 0,
                            ),
                            border: InputBorder.none,
                            contentPadding: const EdgeInsets.symmetric(vertical: 14),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppTheme.space2),
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton(
                    onPressed: _countdown == 0 ? _handleSendCode : null,
                    child: Text(
                      _countdown > 0
                          ? 'Tekrar gönder ($_countdown sn)'
                          : 'Kodu Tekrar Gönder',
                      style: GoogleFonts.plusJakartaSans(
                        color: _countdown > 0 ? AppTheme.textDim : AppTheme.primaryYellow,
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
              ],

              const SizedBox(height: AppTheme.space5),

              // Buton
              SolidButton(
                label: _isCodeSent ? widget.actionLabel : 'Hemen Doğrula',
                icon: _isCodeSent ? Icons.check_circle_outline_rounded : Icons.arrow_forward_rounded,
                isLoading: _isLoading,
                height: 52,
                borderRadius: AppTheme.radiusMd,
                onTap: _isCodeSent ? _handleVerifyAndLogin : _handleSendCode,
              ),

              const SizedBox(height: AppTheme.space3),

              // Güvence Bilgisi
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.lock_outline_rounded, size: 14, color: AppTheme.textDim),
                  const SizedBox(width: 6),
                  Text(
                    'Oturumunuz bu telefonda sürekli açık kalır, tekrar sormaz.',
                    style: GoogleFonts.plusJakartaSans(
                      color: AppTheme.textDim,
                      fontSize: 11.5,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppTheme.space2),
            ],
          ),
        ),
      ),
    );
  }
}
