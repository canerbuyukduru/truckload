// lib/features/auth/presentation/role_selection_screen.dart
// Rol seçim ekranı — Tamamen mor & siyah tonları, geçişli arka plan
// Tasarım: "Taşıyıcıyım" vs "Yük göndermek istiyorum", şık rozetler ve CTA butonu.

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../core/services/user_service.dart';
import '../../../core/theme/app_theme.dart';
import 'phone_otp_screen.dart';

class RoleSelectionScreen extends StatefulWidget {
  const RoleSelectionScreen({super.key});

  @override
  State<RoleSelectionScreen> createState() => _RoleSelectionScreenState();
}

class _RoleSelectionScreenState extends State<RoleSelectionScreen> {
  UserRole _selectedRole = UserRole.carrier;

  void _proceed() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => PhoneOtpScreen(role: _selectedRole),
      ),
    );
  }

  Future<void> _callSupport() async {
    final uri = Uri.parse('tel:08500000000');
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.bgSurface,
      body: Container(
        decoration: const BoxDecoration(
          gradient: AppTheme.bgGradient,
        ),
        child: SafeArea(
          child: LayoutBuilder(
            builder: (context, constraints) {
              return SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    minHeight: constraints.maxHeight,
                  ),
                  child: IntrinsicHeight(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppTheme.space6,
                        vertical: AppTheme.space4,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          const SizedBox(height: AppTheme.space4),

                // ─── Logo & Slogan ─────────────────────────────────────────
                Center(
                  child: Column(
                    children: [
                      Container(
                        width: 76,
                        height: 76,
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            colors: [Color(0xFF281347), Color(0xFF15082B)],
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
                              color: AppTheme.primaryPurple.withValues(alpha: 0.3),
                              blurRadius: 24,
                              offset: const Offset(0, 8),
                            ),
                          ],
                        ),
                        alignment: Alignment.center,
                        child: const Icon(
                          Icons.local_shipping_rounded,
                          color: AppTheme.textLight,
                          size: 38,
                        ),
                      ),
                      const SizedBox(height: AppTheme.space3),
                      Text(
                        'YükBul',
                        style: GoogleFonts.outfit(
                          color: AppTheme.textLight,
                          fontSize: 28,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -0.5,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Lojistiğe Yeni Bakış',
                        style: GoogleFonts.plusJakartaSans(
                          color: AppTheme.textMuted,
                          fontSize: 14,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: AppTheme.space8),

                // ─── Başlık ───────────────────────────────────────────────
                Text(
                  'Rolünü seç',
                  style: GoogleFonts.outfit(
                    color: AppTheme.textLight,
                    fontSize: 22,
                    fontWeight: FontWeight.w700,
                  ),
                  textAlign: TextAlign.center,
                ),

                const SizedBox(height: AppTheme.space5),

                // ─── 1. Rol Kartı: Taşıyıcıyım ─────────────────────────────
                _RoleOptionCard(
                  title: 'Taşıyıcıyım',
                  subtitle: 'Yük bul, güzergah bildirimleri al ve yük sahiplerini ara.',
                  isSelected: _selectedRole == UserRole.carrier,
                  icon: Icons.local_shipping_rounded,
                  onTap: () {
                    setState(() => _selectedRole = UserRole.carrier);
                  },
                ),

                const SizedBox(height: AppTheme.space4),

                // ─── 2. Rol Kartı: Yük Göndermek İstiyorum ─────────────────
                _RoleOptionCard(
                  title: 'Yük göndermek\nistiyorum',
                  subtitle: 'İlanını paylaş, müsait taşıyıcılara ulaş.',
                  isSelected: _selectedRole == UserRole.shipper,
                  icon: Icons.inventory_2_rounded,
                  onTap: () {
                    setState(() => _selectedRole = UserRole.shipper);
                  },
                ),

                const SizedBox(height: AppTheme.space8),

                // ─── Devam Et Butonu (Mor Pill) ───────────────────────────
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
                    onPressed: _proceed,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.transparent,
                      shadowColor: Colors.transparent,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(AppTheme.radiusXl),
                      ),
                    ),
                    child: Text(
                      _selectedRole == UserRole.carrier
                          ? 'Taşıyıcı olarak devam et'
                          : 'Yük sahibi olarak devam et',
                      style: GoogleFonts.plusJakartaSans(
                        color: Colors.white,
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),

                const SizedBox(height: AppTheme.space4),

                // ─── Destek Bağlantısı ─────────────────────────────────────
                Center(
                  child: TextButton(
                    onPressed: _callSupport,
                    child: Text(
                      'Yardım mı lazım? YükBul Destek\'i ara',
                      style: GoogleFonts.plusJakartaSans(
                        color: AppTheme.textMuted,
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ),

                        ],
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}

class _RoleOptionCard extends StatelessWidget {
  final String title;
  final String subtitle;
  final bool isSelected;
  final IconData icon;
  final VoidCallback onTap;

  const _RoleOptionCard({
    required this.title,
    required this.subtitle,
    required this.isSelected,
    required this.icon,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppTheme.radiusLg),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.all(AppTheme.space5),
        decoration: BoxDecoration(
          color: isSelected
              ? const Color(0xFF1F103A)
              : AppTheme.cardBackground,
          borderRadius: BorderRadius.circular(AppTheme.radiusLg),
          border: Border.all(
            color: isSelected
                ? AppTheme.primaryPurple
                : AppTheme.divider,
            width: isSelected ? 1.8 : 1.2,
          ),
          boxShadow: isSelected
              ? [
                  BoxShadow(
                    color: AppTheme.primaryPurple.withValues(alpha: 0.2),
                    blurRadius: 14,
                    offset: const Offset(0, 4),
                  ),
                ]
              : null,
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            // Metin alanı
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: GoogleFonts.outfit(
                      color: AppTheme.textLight,
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      height: 1.25,
                    ),
                  ),
                  const SizedBox(height: AppTheme.space2),
                  Text(
                    subtitle,
                    style: GoogleFonts.plusJakartaSans(
                      color: AppTheme.textMuted,
                      fontSize: 13,
                      height: 1.4,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: AppTheme.space4),

            // İkon & Seçim İndikatörü
            Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Seçim işareti
                Container(
                  width: 22,
                  height: 22,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: isSelected
                        ? AppTheme.primaryPurple
                        : Colors.transparent,
                    border: Border.all(
                      color: isSelected
                          ? AppTheme.primaryPurple
                          : AppTheme.textDim,
                      width: 1.5,
                    ),
                  ),
                  child: isSelected
                      ? const Icon(
                          Icons.check,
                          color: Colors.white,
                          size: 14,
                        )
                      : null,
                ),
                const SizedBox(height: AppTheme.space3),
                // 3D tarzı yumuşak kutu veya tır ikonu
                Container(
                  width: 52,
                  height: 52,
                  decoration: BoxDecoration(
                    color: AppTheme.cardBackgroundAlt,
                    borderRadius: BorderRadius.circular(AppTheme.radiusMd),
                    border: Border.all(
                      color: AppTheme.divider,
                      width: 1,
                    ),
                  ),
                  alignment: Alignment.center,
                  child: Icon(
                    icon,
                    size: 28,
                    color: isSelected
                        ? AppTheme.primaryPurpleLight
                        : AppTheme.textMuted,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
