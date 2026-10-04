// lib/features/auth/presentation/role_selection_screen.dart
// Modern açılış ekranı — hero header + iki role kartı.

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
          padding: const EdgeInsets.fromLTRB(
            AppTheme.space6,
            AppTheme.space4,
            AppTheme.space6,
            AppTheme.space4,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SizedBox(height: AppTheme.space6),
              // ─── Logo bloğu ───────────────────────────────────────
              Center(
                child: Container(
                  width: 72,
                  height: 72,
                  decoration: BoxDecoration(
                    color: AppTheme.primaryYellow.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(AppTheme.radiusLg),
                    border: Border.all(
                      color: AppTheme.primaryYellow.withValues(alpha: 0.35),
                      width: 1,
                    ),
                  ),
                  child: const Icon(
                    Icons.local_shipping_rounded,
                    color: AppTheme.primaryYellow,
                    size: 36,
                  ),
                ),
              ),
              const SizedBox(height: AppTheme.space5),
              // ─── Başlık ───────────────────────────────────────────
              Text(
                'YükBul',
                style: Theme.of(context).textTheme.headlineLarge?.copyWith(
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.5,
                    ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: AppTheme.space2),
              Text(
                'Türkiye\'nin yük–taşıyıcı eşleştirme ağı',
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: AppTheme.textMuted,
                      height: 1.4,
                    ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: AppTheme.space8),
              // ─── Rol kartları ─────────────────────────────────────
              _RoleCard(
                icon: Icons.inventory_2_rounded,
                badgeColor: AppTheme.primaryYellow,
                title: 'Yük Veren',
                subtitle: 'Taşıtacak yükün var',
                description: 'İlan paylaş, teklifleri karşılaştır, en uygun taşıyıcıyı seç.',
                onTap: () => _pick(context, UserRole.shipper),
              ),
              const SizedBox(height: AppTheme.space3),
              _RoleCard(
                icon: Icons.local_shipping_rounded,
                badgeColor: AppTheme.accentIndigo,
                title: 'Taşıyıcı',
                subtitle: 'Aracın var, yük arıyorsun',
                description: 'Rotana uygun yükleri bul, firmayla doğrudan iletişime geç.',
                onTap: () => _pick(context, UserRole.carrier),
              ),
              const Spacer(),
              // ─── Alt bilgi ────────────────────────────────────────
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.info_outline_rounded,
                    size: 14,
                    color: AppTheme.textDim,
                  ),
                  const SizedBox(width: AppTheme.space1 + 2),
                  Flexible(
                    child: Text(
                      'Bu seçimi ayarlardan değiştirebilirsin',
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                            color: AppTheme.textDim,
                            fontSize: 12,
                          ),
                      textAlign: TextAlign.center,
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

class _RoleCard extends StatelessWidget {
  final IconData icon;
  final Color badgeColor;
  final String title;
  final String subtitle;
  final String description;
  final VoidCallback onTap;

  const _RoleCard({
    required this.icon,
    required this.badgeColor,
    required this.title,
    required this.subtitle,
    required this.description,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppTheme.cardBackground,
      borderRadius: BorderRadius.circular(AppTheme.radiusLg),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppTheme.radiusLg),
        splashColor: badgeColor.withValues(alpha: 0.06),
        highlightColor: badgeColor.withValues(alpha: 0.04),
        child: Container(
          padding: const EdgeInsets.all(AppTheme.space5),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppTheme.radiusLg),
            border: Border.all(color: AppTheme.divider, width: 1),
          ),
          child: Row(
            children: [
              Container(
                width: 56,
                height: 56,
                decoration: BoxDecoration(
                  color: badgeColor.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(AppTheme.radiusMd),
                ),
                alignment: Alignment.center,
                child: Icon(icon, color: badgeColor, size: 28),
              ),
              const SizedBox(width: AppTheme.space4),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      title,
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                            color: AppTheme.textMuted,
                            fontSize: 13,
                            fontWeight: FontWeight.w500,
                          ),
                    ),
                    const SizedBox(height: AppTheme.space2),
                    Text(
                      description,
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                            color: AppTheme.textDim,
                            fontSize: 12,
                            height: 1.5,
                          ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AppTheme.space2),
              Icon(
                Icons.arrow_forward_rounded,
                color: badgeColor,
                size: 22,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
