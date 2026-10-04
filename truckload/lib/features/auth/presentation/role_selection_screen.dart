// lib/features/auth/presentation/role_selection_screen.dart
// Uygulama ilk açıldığında kullanıcı rolünü seçer: yük veren mi, taşıyıcı mı?

import 'package:flutter/material.dart';
import '../../../core/services/auth_service.dart';
import '../../../core/services/user_service.dart';
import '../../../core/theme/app_theme.dart';
import '../../chat/presentation/chatbot_screen.dart';
import '../../loads/presentation/screens/shipper_home_screen.dart';
import 'login_screen.dart';

class RoleSelectionScreen extends StatelessWidget {
  const RoleSelectionScreen({super.key});

  Future<void> _pick(BuildContext context, UserRole role) async {
    await UserService().setRole(role);
    if (!context.mounted) return;
    Widget next;
    if (role == UserRole.carrier) {
      next = const ChatbotScreen();
    } else {
      // Yük veren: zaten giriş yaptıysa doğrudan ana sayfa, yoksa login.
      next = AuthService().isLoggedIn
          ? const ShipperHomeScreen()
          : const LoginScreen();
    }
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (_) => next),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SizedBox(height: 20),
              const Center(
                child: Text('🚛',
                    style: TextStyle(fontSize: 64)),
              ),
              const SizedBox(height: 12),
              const Text(
                'YÜKBUL\'a Hoş Geldin',
                style: TextStyle(
                  color: AppTheme.primaryYellow,
                  fontSize: 26,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 1.2,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),
              const Text(
                'Kendini nasıl tanımlarsın?',
                style: TextStyle(color: AppTheme.textLight, fontSize: 16),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 32),
              _RoleCard(
                emoji: '📦',
                title: 'Yük Veren',
                subtitle: 'Taşıtacak yüküm var, ilan paylaşmak istiyorum',
                onTap: () => _pick(context, UserRole.shipper),
              ),
              const SizedBox(height: 16),
              _RoleCard(
                emoji: '🚚',
                title: 'Taşıyıcı (Şoför)',
                subtitle: 'Aracım var, taşıyacak yük arıyorum',
                onTap: () => _pick(context, UserRole.carrier),
              ),
              const Spacer(),
              const Text(
                'Bu seçimi daha sonra ayarlardan değiştirebilirsin.',
                style: TextStyle(color: AppTheme.textMuted, fontSize: 12),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 12),
            ],
          ),
        ),
      ),
    );
  }
}

class _RoleCard extends StatelessWidget {
  final String emoji;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const _RoleCard({
    required this.emoji,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: AppTheme.cardBackground,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: const Color(0xFF3A3A3A), width: 1.5),
        ),
        child: Row(
          children: [
            Container(
              width: 64,
              height: 64,
              decoration: BoxDecoration(
                color: AppTheme.primaryYellow.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(12),
              ),
              alignment: Alignment.center,
              child: Text(emoji, style: const TextStyle(fontSize: 32)),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      color: AppTheme.textLight,
                      fontSize: 20,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    subtitle,
                    style: const TextStyle(
                      color: AppTheme.textMuted,
                      fontSize: 13,
                      height: 1.4,
                    ),
                  ),
                ],
              ),
            ),
            const Icon(Icons.chevron_right,
                color: AppTheme.primaryYellow, size: 28),
          ],
        ),
      ),
    );
  }
}
