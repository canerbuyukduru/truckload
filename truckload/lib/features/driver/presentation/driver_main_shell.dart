// lib/features/driver/presentation/driver_main_shell.dart
// Taşıyıcı Ana Kabuğu (Shell) — 3 Sekmeli Gezinme: [Sohbet, Özel, Profil]
// Tasarım: Image 4, Image 6 ve Image 7 ile birebir uyumlu.
// Üst barda "İş arıyorum" toggle ve Bildirimler butonu; alt barda 3 sekmeli menü.

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../core/services/auth_service.dart';
import '../../../core/theme/app_theme.dart';
import '../../chat/presentation/chatbot_screen.dart';
import '../../loads/presentation/screens/all_loads_screen.dart';
import '../../notifications/presentation/notifications_sheet.dart';
import '../../profile/presentation/profile_screen.dart';

class DriverMainShell extends StatefulWidget {
  final int initialIndex;

  const DriverMainShell({
    super.key,
    this.initialIndex = 0,
  });

  @override
  State<DriverMainShell> createState() => _DriverMainShellState();
}

class _DriverMainShellState extends State<DriverMainShell> {
  late int _currentIndex;
  final AuthService _auth = AuthService();
  late bool _isJobSeeking;

  // Chatbot'u sıfırlamak için GlobalKey
  final GlobalKey<ChatbotScreenState> _chatKey = GlobalKey<ChatbotScreenState>();

  @override
  void initState() {
    super.initState();
    _currentIndex = widget.initialIndex;
    _isJobSeeking = _auth.isJobSeeking;
  }

  void _onTabTapped(int index) {
    setState(() => _currentIndex = index);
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
          bottom: false,
          child: Column(
            children: [
              // ─── Üst Bar (Navbar): "İş arıyorum" Switch & Bildirimler Butonu ───
              _buildTopNavBar(),

              // ─── 3 Sekmenin İçeriği (IndexedStack) ─────────────────
              Expanded(
                child: IndexedStack(
                  index: _currentIndex,
                  children: [
                    ChatbotScreen(key: _chatKey),
                    const AllLoadsScreen(),
                    ProfileScreen(
                      onClearChat: () {
                        _chatKey.currentState?.clearHistory();
                      },
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
      bottomNavigationBar: _buildBottomBar(),
    );
  }

  Widget _buildTopNavBar() {
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppTheme.space5,
        vertical: AppTheme.space2,
      ),
      child: Row(
        children: [
          // "İş arıyorum" ve Switch
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'İş arıyorum',
                style: GoogleFonts.outfit(
                  color: AppTheme.textLight,
                  fontSize: 17,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(width: AppTheme.space2),
              Transform.scale(
                scale: 0.82,
                child: Switch(
                  value: _isJobSeeking,
                  activeThumbColor: Colors.white,
                  activeTrackColor: AppTheme.primaryPurpleLight,
                  inactiveThumbColor: AppTheme.textMuted,
                  inactiveTrackColor: AppTheme.cardBackgroundAlt,
                  onChanged: (val) {
                    setState(() => _isJobSeeking = val);
                    _auth.setJobSeeking(val);
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(val
                            ? 'İş arıyorum modu aktif. Yük sahipleri sizi görebilir.'
                            : 'İş arıyorum modu kapatıldı.'),
                        duration: const Duration(seconds: 2),
                        backgroundColor: AppTheme.cardBackgroundAlt,
                      ),
                    );
                  },
                ),
              ),
            ],
          ),

          const Spacer(),

          // ─── Bildirimler Pill Butonu (Kırmızı Rozet ile) ───────────
          InkWell(
            onTap: () => NotificationsSheet.show(context),
            borderRadius: BorderRadius.circular(AppTheme.radiusXl),
            child: Container(
              padding: const EdgeInsets.symmetric(
                horizontal: AppTheme.space3 + 2,
                vertical: AppTheme.space2,
              ),
              decoration: BoxDecoration(
                color: AppTheme.cardBackground,
                borderRadius: BorderRadius.circular(AppTheme.radiusXl),
                border: Border.all(color: AppTheme.divider, width: 1.2),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Stack(
                    clipBehavior: Clip.none,
                    children: [
                      const Icon(
                        Icons.notifications_none_rounded,
                        color: AppTheme.textLight,
                        size: 20,
                      ),
                      Positioned(
                        top: -5,
                        right: -7,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 5,
                            vertical: 1,
                          ),
                          decoration: BoxDecoration(
                            color: AppTheme.errorRed,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Text(
                            '11',
                            style: GoogleFonts.plusJakartaSans(
                              color: Colors.white,
                              fontSize: 9,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(width: AppTheme.space2 + 2),
                  Text(
                    'Bildirimler',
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
        ],
      ),
    );
  }

  Widget _buildBottomBar() {
    return Container(
      decoration: BoxDecoration(
        color: AppTheme.bgDeep,
        border: const Border(
          top: BorderSide(color: Color(0xFF23103D), width: 1.2),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.5),
            blurRadius: 16,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      child: SafeArea(
        child: SizedBox(
          height: 64,
          child: Row(
            children: [
              // 1. Sekme: Sohbet (Sol)
              Expanded(
                child: _NavBarItem(
                  icon: Icons.chat_bubble_outline_rounded,
                  activeIcon: Icons.chat_bubble_rounded,
                  label: 'Sohbet',
                  isSelected: _currentIndex == 0,
                  onTap: () => _onTabTapped(0),
                ),
              ),

              // 2. Sekme: Özel (Orta - Rozet ile)
              Expanded(
                child: _NavBarItem(
                  icon: Icons.local_shipping_outlined,
                  activeIcon: Icons.local_shipping_rounded,
                  label: 'Özel',
                  badgeText: '30',
                  isSelected: _currentIndex == 1,
                  onTap: () => _onTabTapped(1),
                ),
              ),

              // 3. Sekme: Profil (Sağ)
              Expanded(
                child: _NavBarItem(
                  icon: Icons.person_outline_rounded,
                  activeIcon: Icons.person_rounded,
                  label: 'Profil',
                  isSelected: _currentIndex == 2,
                  onTap: () => _onTabTapped(2),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _NavBarItem extends StatelessWidget {
  final IconData icon;
  final IconData activeIcon;
  final String label;
  final String? badgeText;
  final bool isSelected;
  final VoidCallback onTap;

  const _NavBarItem({
    required this.icon,
    required this.activeIcon,
    required this.label,
    this.badgeText,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      splashColor: AppTheme.primaryPurple.withValues(alpha: 0.15),
      highlightColor: Colors.transparent,
      child: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          mainAxisSize: MainAxisSize.min,
          children: [
            Stack(
              clipBehavior: Clip.none,
              children: [
                AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  padding: isSelected
                      ? const EdgeInsets.symmetric(horizontal: 14, vertical: 3)
                      : EdgeInsets.zero,
                  decoration: isSelected
                      ? BoxDecoration(
                          color: AppTheme.cardBackgroundAlt,
                          borderRadius: BorderRadius.circular(16),
                        )
                      : null,
                  child: Icon(
                    isSelected ? activeIcon : icon,
                    size: 22,
                    color: isSelected ? Colors.white : AppTheme.textDim,
                  ),
                ),
                if (badgeText != null)
                  Positioned(
                    top: -4,
                    right: -10,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 5,
                        vertical: 1.5,
                      ),
                      decoration: BoxDecoration(
                        color: AppTheme.errorRed,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        badgeText!,
                        style: GoogleFonts.plusJakartaSans(
                          color: Colors.white,
                          fontSize: 9,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 3),
            Text(
              label,
              style: GoogleFonts.plusJakartaSans(
                color: isSelected ? Colors.white : AppTheme.textDim,
                fontSize: 12,
                fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
