// lib/features/auth/presentation/register_screen.dart
// Yük veren kayıt ekranı — ad, telefon, e-posta, şirket, şifre (güçlü).

import 'package:flutter/material.dart';
import '../../../core/services/auth_service.dart';
import '../../../core/theme/app_theme.dart';
import '../../loads/presentation/screens/shipper_home_screen.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _companyCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();
  final _passwordConfirmCtrl = TextEditingController();

  bool _loading = false;
  bool _obscure = true;
  bool _obscureConfirm = true;
  PasswordStrength _strength = const PasswordStrength(
    hasMinLength: false,
    hasUpper: false,
    hasLower: false,
    hasDigit: false,
    hasSpecial: false,
  );

  @override
  void initState() {
    super.initState();
    _passwordCtrl.addListener(() {
      setState(() {
        _strength = AuthService.evaluatePassword(_passwordCtrl.text);
      });
    });
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _phoneCtrl.dispose();
    _emailCtrl.dispose();
    _companyCtrl.dispose();
    _passwordCtrl.dispose();
    _passwordConfirmCtrl.dispose();
    super.dispose();
  }

  Future<void> _register() async {
    if (!_formKey.currentState!.validate()) return;
    if (!_strength.isStrong) {
      _snack('Şifre yeterince güçlü değil. Aşağıdaki tüm kriterleri sağlamalı.');
      return;
    }
    if (_passwordCtrl.text != _passwordConfirmCtrl.text) {
      _snack('Şifreler eşleşmiyor.');
      return;
    }

    setState(() => _loading = true);
    try {
      await AuthService().register(
        name: _nameCtrl.text.trim(),
        phone: _phoneCtrl.text.trim(),
        email: _emailCtrl.text.trim(),
        company: _companyCtrl.text.trim().isEmpty ? null : _companyCtrl.text.trim(),
        password: _passwordCtrl.text,
      );
      if (!mounted) return;
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(builder: (_) => const ShipperHomeScreen()),
        (route) => false,
      );
    } on AuthException catch (e) {
      _snack(e.message);
    } catch (_) {
      _snack('Kayıt sırasında bir hata oluştu.');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _snack(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('KAYIT OL')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 8, 24, 32),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const SizedBox(height: 8),
                const Text(
                  'Yük Veren Hesabı',
                  style: TextStyle(
                    color: AppTheme.primaryYellow,
                    fontSize: 24,
                    fontWeight: FontWeight.w900,
                    letterSpacing: -0.3,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 6),
                const Text(
                  'İlan paylaşmak için birkaç bilgi.',
                  style: TextStyle(color: AppTheme.textMuted, fontSize: 14),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 24),
                TextFormField(
                  controller: _nameCtrl,
                  textCapitalization: TextCapitalization.words,
                  style: const TextStyle(color: AppTheme.textLight, fontSize: 16),
                  decoration: const InputDecoration(
                    labelText: 'Ad Soyad',
                    prefixIcon: Icon(Icons.person_outline),
                  ),
                  validator: (v) =>
                      (v == null || v.trim().length < 2) ? 'Ad soyad gerekli' : null,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _phoneCtrl,
                  keyboardType: TextInputType.phone,
                  style: const TextStyle(color: AppTheme.textLight, fontSize: 16),
                  decoration: const InputDecoration(
                    labelText: 'Telefon',
                    hintText: '05XX XXX XX XX',
                    prefixIcon: Icon(Icons.phone_outlined),
                  ),
                  validator: (v) {
                    final t = (v ?? '').replaceAll(RegExp(r'\D'), '');
                    if (t.length < 10) return 'Geçerli bir telefon giriniz';
                    return null;
                  },
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _emailCtrl,
                  keyboardType: TextInputType.emailAddress,
                  style: const TextStyle(color: AppTheme.textLight, fontSize: 16),
                  decoration: const InputDecoration(
                    labelText: 'E-posta',
                    hintText: 'ornek@sirket.com',
                    prefixIcon: Icon(Icons.mail_outline),
                  ),
                  validator: (v) {
                    final t = (v ?? '').trim();
                    final re = RegExp(r'^[\w.\-+]+@[\w\-]+\.[\w\-.]+$');
                    if (!re.hasMatch(t)) return 'Geçerli bir e-posta giriniz';
                    return null;
                  },
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _companyCtrl,
                  textCapitalization: TextCapitalization.words,
                  style: const TextStyle(color: AppTheme.textLight, fontSize: 16),
                  decoration: const InputDecoration(
                    labelText: 'Şirket (opsiyonel)',
                    prefixIcon: Icon(Icons.business_outlined),
                  ),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _passwordCtrl,
                  obscureText: _obscure,
                  style: const TextStyle(color: AppTheme.textLight, fontSize: 16),
                  decoration: InputDecoration(
                    labelText: 'Şifre',
                    prefixIcon: const Icon(Icons.lock_outline),
                    suffixIcon: IconButton(
                      icon: Icon(_obscure ? Icons.visibility_outlined : Icons.visibility_off_outlined),
                      onPressed: () => setState(() => _obscure = !_obscure),
                    ),
                  ),
                  validator: (v) {
                    if (v == null || v.isEmpty) return 'Şifre gerekli';
                    if (!AuthService.evaluatePassword(v).isStrong) {
                      return 'Şifre yeterince güçlü değil';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 8),
                _PasswordStrengthBar(strength: _strength),
                const SizedBox(height: 4),
                _StrengthChecklist(strength: _strength),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _passwordConfirmCtrl,
                  obscureText: _obscureConfirm,
                  style: const TextStyle(color: AppTheme.textLight, fontSize: 16),
                  decoration: InputDecoration(
                    labelText: 'Şifre (Tekrar)',
                    prefixIcon: const Icon(Icons.lock_outline),
                    suffixIcon: IconButton(
                      icon: Icon(_obscureConfirm ? Icons.visibility_outlined : Icons.visibility_off_outlined),
                      onPressed: () => setState(() => _obscureConfirm = !_obscureConfirm),
                    ),
                  ),
                  validator: (v) {
                    if (v != _passwordCtrl.text) return 'Şifreler eşleşmiyor';
                    return null;
                  },
                ),
                const SizedBox(height: 24),
                ElevatedButton.icon(
                  onPressed: _loading ? null : _register,
                  icon: _loading
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                              color: AppTheme.primaryBlack, strokeWidth: 2),
                        )
                      : const Icon(Icons.check_circle_outline),
                  label: const Text('KAYIT OL VE DEVAM ET'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ── Güç Barı ─────────────────────────────────────────────────────────────────

class _PasswordStrengthBar extends StatelessWidget {
  final PasswordStrength strength;
  const _PasswordStrengthBar({required this.strength});

  @override
  Widget build(BuildContext context) {
    final score = strength.score;
    Color color;
    String label;
    if (score <= 1) {
      color = AppTheme.errorRed;
      label = 'Çok zayıf';
    } else if (score == 2) {
      color = AppTheme.warningOrange;
      label = 'Zayıf';
    } else if (score == 3) {
      color = AppTheme.warningOrange;
      label = 'Orta';
    } else if (score == 4) {
      color = AppTheme.accentIndigo;
      label = 'İyi';
    } else {
      color = AppTheme.successGreen;
      label = 'Güçlü';
    }

    return Row(
      children: [
        Expanded(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: LinearProgressIndicator(
              value: score / 5,
              minHeight: 6,
              backgroundColor: AppTheme.cardBackgroundAlt,
              valueColor: AlwaysStoppedAnimation(color),
            ),
          ),
        ),
        const SizedBox(width: 10),
        Text(label,
            style: TextStyle(color: color, fontSize: 12, fontWeight: FontWeight.w700)),
      ],
    );
  }
}

class _StrengthChecklist extends StatelessWidget {
  final PasswordStrength strength;
  const _StrengthChecklist({required this.strength});

  @override
  Widget build(BuildContext context) {
    Widget row(String label, bool ok) => Row(
          children: [
            Icon(
              ok ? Icons.check_circle : Icons.radio_button_unchecked,
              color: ok ? AppTheme.successGreen : AppTheme.textDim,
              size: 14,
            ),
            const SizedBox(width: 6),
            Text(
              label,
              style: TextStyle(
                color: ok ? AppTheme.textLight : AppTheme.textMuted,
                fontSize: 12,
              ),
            ),
          ],
        );
    return Wrap(
      spacing: 12,
      runSpacing: 4,
      children: [
        row('8+ karakter', strength.hasMinLength),
        row('Büyük harf', strength.hasUpper),
        row('Küçük harf', strength.hasLower),
        row('Rakam', strength.hasDigit),
        row('Özel karakter', strength.hasSpecial),
      ],
    );
  }
}
