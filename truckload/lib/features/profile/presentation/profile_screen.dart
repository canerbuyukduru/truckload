// lib/features/profile/presentation/profile_screen.dart
// Profil Ekranı — Image 6 referansı ile birebir mor/siyah tasarım.
// Telefon numarası, rozetler, metrikler ve kapsamlı Ayarlar modalı (bildirim aç/kapa,
// sohbet geçmişini temizle, hesabı sil, çıkış yap).

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../core/services/auth_service.dart';
import '../../../core/services/user_service.dart';
import '../../../core/theme/app_theme.dart';
import '../../auth/presentation/role_selection_screen.dart';

class ProfileScreen extends StatefulWidget {
  final VoidCallback? onClearChat;

  const ProfileScreen({super.key, this.onClearChat});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final AuthService _auth = AuthService();

  void _openSettings() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _SettingsSheet(onClearChat: widget.onClearChat),
    );
  }

  void _showInfoSnack(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: AppTheme.cardBackgroundAlt,
        duration: const Duration(seconds: 2),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final phone = _auth.currentPhoneNumber;

    return ListView(
      padding: const EdgeInsets.fromLTRB(
        AppTheme.space5,
        AppTheme.space3,
        AppTheme.space5,
        100,
      ),
      children: [
        // ─── Başlık ───────────────────────────────────────────────
        Text(
          'Profilim',
          style: GoogleFonts.outfit(
            color: AppTheme.textLight,
            fontSize: 24,
            fontWeight: FontWeight.w800,
          ),
        ),

        const SizedBox(height: AppTheme.space4),

        // ─── Kullanıcı Kartı (Avatar + Numara + Düzenle) ───────────
        Container(
          padding: const EdgeInsets.all(AppTheme.space4),
          decoration: BoxDecoration(
            color: AppTheme.cardBackground,
            borderRadius: BorderRadius.circular(AppTheme.radiusLg),
            border: Border.all(color: AppTheme.cardBorder, width: 1.2),
          ),
          child: Row(
            children: [
              Container(
                width: 52,
                height: 52,
                decoration: const BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: AppTheme.primaryGradient,
                ),
                alignment: Alignment.center,
                child: const Icon(
                  Icons.person_rounded,
                  color: Colors.white,
                  size: 28,
                ),
              ),
              const SizedBox(width: AppTheme.space4),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      phone,
                      style: GoogleFonts.plusJakartaSans(
                        color: AppTheme.textLight,
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Row(
                      children: [
                        const Icon(
                          Icons.verified_rounded,
                          color: AppTheme.successGreen,
                          size: 14,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          'Doğrulanmış Taşıyıcı',
                          style: GoogleFonts.plusJakartaSans(
                            color: AppTheme.textMuted,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              IconButton(
                onPressed: () => _showInfoSnack('Numara bilgisi güncellenebilir'),
                icon: const Icon(
                  Icons.edit_outlined,
                  color: AppTheme.textMuted,
                  size: 20,
                ),
              ),
            ],
          ),
        ),

        const SizedBox(height: AppTheme.space3),

        // ─── Premium Deneme Kartı ──────────────────────────────────
        InkWell(
          onTap: () => _showInfoSnack('Premium deneme sürümünüz aktif.'),
          borderRadius: BorderRadius.circular(AppTheme.radiusMd),
          child: Container(
            padding: const EdgeInsets.symmetric(
              horizontal: AppTheme.space4,
              vertical: AppTheme.space3,
            ),
            decoration: BoxDecoration(
              color: AppTheme.cardBackgroundAlt,
              borderRadius: BorderRadius.circular(AppTheme.radiusMd),
              border: Border.all(color: AppTheme.divider, width: 1),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.timer_outlined,
                  color: AppTheme.warningOrange,
                  size: 20,
                ),
                const SizedBox(width: AppTheme.space3),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Premium Deneme Sürüyor',
                        style: GoogleFonts.plusJakartaSans(
                          color: AppTheme.textLight,
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      Text(
                        'Ücretsiz deneme sürümündesiniz.',
                        style: GoogleFonts.plusJakartaSans(
                          color: AppTheme.textMuted,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
                const Icon(
                  Icons.chevron_right_rounded,
                  color: AppTheme.textDim,
                  size: 20,
                ),
              ],
            ),
          ),
        ),

        const SizedBox(height: AppTheme.space4),

        // ─── İş Alma Başarısı Kartı ────────────────────────────────
        Container(
          padding: const EdgeInsets.all(AppTheme.space5),
          decoration: BoxDecoration(
            color: AppTheme.cardBackground,
            borderRadius: BorderRadius.circular(AppTheme.radiusLg),
            border: Border.all(color: AppTheme.divider, width: 1.2),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Text(
                    'İş Alma Başarısı',
                    style: GoogleFonts.plusJakartaSans(
                      color: AppTheme.textLight,
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(width: AppTheme.space1),
                  const Icon(
                    Icons.help_outline_rounded,
                    color: AppTheme.textDim,
                    size: 15,
                  ),
                  const Spacer(),
                  Text(
                    '0',
                    style: GoogleFonts.outfit(
                      color: AppTheme.primaryPurpleLight,
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  Text(
                    '/100',
                    style: GoogleFonts.outfit(
                      color: AppTheme.textDim,
                      fontSize: 14,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppTheme.space2),
              Align(
                alignment: Alignment.centerRight,
                child: Text(
                  'En iyi %100\'lik dilimdesin',
                  style: GoogleFonts.plusJakartaSans(
                    color: AppTheme.successGreen,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              const SizedBox(height: AppTheme.space2),
              // İlerleme çubuğu
              ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: LinearProgressIndicator(
                  value: 0.1,
                  minHeight: 6,
                  backgroundColor: AppTheme.cardBackgroundAlt,
                  color: AppTheme.primaryPurpleLight,
                ),
              ),
              const SizedBox(height: AppTheme.space4),
              Text(
                'Bugün 100 puan daha kazanabilirsin\nİş alma ihtimalinizi artırmak için bunları yapın',
                style: GoogleFonts.plusJakartaSans(
                  color: AppTheme.textMuted,
                  fontSize: 12,
                  height: 1.4,
                ),
              ),
              const SizedBox(height: AppTheme.space3),
              // Aksiyon butonu
              InkWell(
                onTap: () => _showInfoSnack('Manuel rota bildirimi oluşturuldu!'),
                borderRadius: BorderRadius.circular(AppTheme.radiusMd),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppTheme.space3,
                    vertical: AppTheme.space2,
                  ),
                  decoration: BoxDecoration(
                    color: AppTheme.cardBackgroundAlt,
                    borderRadius: BorderRadius.circular(AppTheme.radiusMd),
                    border: Border.all(
                      color: AppTheme.primaryPurpleLight.withValues(alpha: 0.3),
                      width: 1,
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                        decoration: BoxDecoration(
                          color: AppTheme.primaryPurpleDark,
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: Text(
                          '+20',
                          style: GoogleFonts.plusJakartaSans(
                            color: Colors.white,
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      const SizedBox(width: AppTheme.space2),
                      Text(
                        'Manuel bildirim oluştur',
                        style: GoogleFonts.plusJakartaSans(
                          color: AppTheme.textLight,
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),

        const SizedBox(height: AppTheme.space5),

        // ─── Menü Listesi ──────────────────────────────────────────
        Container(
          decoration: BoxDecoration(
            color: AppTheme.cardBackground,
            borderRadius: BorderRadius.circular(AppTheme.radiusLg),
            border: Border.all(color: AppTheme.divider, width: 1.2),
          ),
          child: Column(
            children: [
              _MenuItem(
                icon: Icons.description_outlined,
                title: 'Belgelerim',
                onTap: () => _showInfoSnack('Belgelerim sayfası'),
              ),
              const Divider(color: AppTheme.divider, height: 1),
              _MenuItem(
                icon: Icons.notifications_none_rounded,
                title: 'Bildirimlerim',
                onTap: () => _showInfoSnack('Bildirim geçmişi'),
              ),
              const Divider(color: AppTheme.divider, height: 1),
              _MenuItem(
                icon: Icons.bar_chart_rounded,
                title: 'Yoğun Saatler',
                badgeText: 'YENİ',
                onTap: () => _showInfoSnack('Yoğun saatler analizi'),
              ),
              const Divider(color: AppTheme.divider, height: 1),
              _MenuItem(
                icon: Icons.shield_outlined,
                title: 'İndirimli Sigorta',
                badgeText: 'YENİ',
                onTap: () => _showInfoSnack('Sigorta fırsatları'),
              ),
              const Divider(color: AppTheme.divider, height: 1),
              _MenuItem(
                icon: Icons.settings_outlined,
                title: 'Ayarlar',
                onTap: _openSettings,
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _MenuItem extends StatelessWidget {
  final IconData icon;
  final String title;
  final String? badgeText;
  final VoidCallback onTap;

  const _MenuItem({
    required this.icon,
    required this.title,
    this.badgeText,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: Icon(icon, color: AppTheme.textLight, size: 20),
      title: Row(
        children: [
          Text(
            title,
            style: GoogleFonts.plusJakartaSans(
              color: AppTheme.textLight,
              fontSize: 14,
              fontWeight: FontWeight.w600,
            ),
          ),
          if (badgeText != null) ...[
            const SizedBox(width: AppTheme.space2),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
              decoration: BoxDecoration(
                color: const Color(0xFFF43F5E),
                borderRadius: BorderRadius.circular(4),
              ),
              child: Text(
                badgeText!,
                style: GoogleFonts.plusJakartaSans(
                  color: Colors.white,
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ],
      ),
      trailing: const Icon(
        Icons.chevron_right_rounded,
        color: AppTheme.textDim,
        size: 20,
      ),
      onTap: onTap,
    );
  }
}

// ─── Ayarlar Modal Sayfası ───────────────────────────────────────────────────

class _SettingsSheet extends StatefulWidget {
  final VoidCallback? onClearChat;

  const _SettingsSheet({this.onClearChat});

  @override
  State<_SettingsSheet> createState() => _SettingsSheetState();
}

class _SettingsSheetState extends State<_SettingsSheet> {
  final AuthService _auth = AuthService();

  late bool _notifEnabled;
  late bool _jobSeeking;

  @override
  void initState() {
    super.initState();
    _notifEnabled = _auth.notificationsEnabled;
    _jobSeeking = _auth.isJobSeeking;
  }

  Future<void> _logout() async {
    Navigator.pop(context);
    await _auth.logout();
    await UserService().resetRole();
    if (!mounted) return;
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (_) => const RoleSelectionScreen()),
      (route) => false,
    );
  }

  Future<void> _deleteAccount() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppTheme.cardBackground,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppTheme.radiusLg),
          side: const BorderSide(color: AppTheme.errorRed, width: 1.2),
        ),
        title: Text(
          'Hesabı Sil',
          style: GoogleFonts.outfit(
            color: AppTheme.textLight,
            fontSize: 18,
            fontWeight: FontWeight.w700,
          ),
        ),
        content: Text(
          'Hesabınızı ve kayıtlı telefon numaranızı silmek istediğinize emin misiniz? Bu işlem geri alınamaz.',
          style: GoogleFonts.plusJakartaSans(
            color: AppTheme.textMuted,
            fontSize: 14,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('İptal'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.errorRed,
              foregroundColor: Colors.white,
            ),
            child: const Text('Evet, Sil'),
          ),
        ],
      ),
    );

    if (confirm == true) {
      if (!mounted) return;
      Navigator.pop(context);
      await _auth.deleteAccount();
      await UserService().resetRole();
      if (!mounted) return;
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(builder: (_) => const RoleSelectionScreen()),
        (route) => false,
      );
    }
  }

  void _confirmClearChat() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppTheme.cardBackground,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppTheme.radiusLg),
          side: const BorderSide(color: AppTheme.divider, width: 1.2),
        ),
        title: Text(
          'Sohbet Geçmişini Temizle',
          style: GoogleFonts.outfit(
            color: AppTheme.textLight,
            fontSize: 18,
            fontWeight: FontWeight.w700,
          ),
        ),
        content: Text(
          'Asistan ile yapılan tüm mesajlaşma geçmişi silinecektir. Emin misiniz?',
          style: GoogleFonts.plusJakartaSans(
            color: AppTheme.textMuted,
            fontSize: 14,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('İptal'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(ctx);
              widget.onClearChat?.call();
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Sohbet geçmişi temizlendi.'),
                  backgroundColor: AppTheme.primaryPurpleDark,
                ),
              );
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.primaryPurple,
              foregroundColor: Colors.white,
            ),
            child: const Text('Temizle'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: AppTheme.cardBackground,
        borderRadius: BorderRadius.vertical(top: Radius.circular(AppTheme.radiusXl)),
        border: Border(
          top: BorderSide(color: AppTheme.cardBorder, width: 1.5),
          left: BorderSide(color: AppTheme.cardBorder, width: 1.5),
          right: BorderSide(color: AppTheme.cardBorder, width: 1.5),
        ),
      ),
      padding: const EdgeInsets.all(AppTheme.space5),
      child: SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: AppTheme.divider,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: AppTheme.space4),
            Text(
              'Ayarlar',
              style: GoogleFonts.outfit(
                color: AppTheme.textLight,
                fontSize: 20,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: AppTheme.space4),

            // Bildirim Aç / Kapa Switch
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(
                'Bildirimler',
                style: GoogleFonts.plusJakartaSans(
                  color: AppTheme.textLight,
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                ),
              ),
              subtitle: Text(
                'Yeni yük ve rota bildirimlerini al',
                style: GoogleFonts.plusJakartaSans(
                  color: AppTheme.textMuted,
                  fontSize: 12,
                ),
              ),
              activeThumbColor: AppTheme.primaryPurpleLight,
              value: _notifEnabled,
              onChanged: (v) {
                setState(() => _notifEnabled = v);
                _auth.setNotificationsEnabled(v);
              },
            ),

            const Divider(color: AppTheme.divider),

            // İş Arıyorum Switch
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(
                'İş Arıyorum Modu',
                style: GoogleFonts.plusJakartaSans(
                  color: AppTheme.textLight,
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                ),
              ),
              subtitle: Text(
                'Yük sahiplerine müsait olarak görün',
                style: GoogleFonts.plusJakartaSans(
                  color: AppTheme.textMuted,
                  fontSize: 12,
                ),
              ),
              activeThumbColor: AppTheme.primaryPurpleLight,
              value: _jobSeeking,
              onChanged: (v) {
                setState(() => _jobSeeking = v);
                _auth.setJobSeeking(v);
              },
            ),

            const Divider(color: AppTheme.divider),

            // Sohbet Geçmişini Temizle
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.delete_sweep_rounded, color: AppTheme.primaryPurpleLight),
              title: Text(
                'Sohbet Geçmişini Temizle',
                style: GoogleFonts.plusJakartaSans(
                  color: AppTheme.textLight,
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                ),
              ),
              onTap: _confirmClearChat,
            ),

            const Divider(color: AppTheme.divider),

            // Rol Değiştir
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.swap_horiz_rounded, color: AppTheme.textLight),
              title: Text(
                'Rol Değiştir (Yük Sahibi / Taşıyıcı)',
                style: GoogleFonts.plusJakartaSans(
                  color: AppTheme.textLight,
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                ),
              ),
              onTap: () {
                Navigator.pop(context);
                Navigator.pushReplacement(
                  context,
                  MaterialPageRoute(builder: (_) => const RoleSelectionScreen()),
                );
              },
            ),

            const Divider(color: AppTheme.divider),

            // Hesabı Sil (Danger)
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.person_remove_rounded, color: AppTheme.errorRed),
              title: Text(
                'Hesabı Sil',
                style: GoogleFonts.plusJakartaSans(
                  color: AppTheme.errorRed,
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                ),
              ),
              onTap: _deleteAccount,
            ),

            const SizedBox(height: AppTheme.space3),

            // Çıkış Yap Butonu
            OutlinedButton.icon(
              onPressed: _logout,
              icon: const Icon(Icons.logout_rounded, size: 18),
              label: const Text('Çıkış Yap'),
              style: OutlinedButton.styleFrom(
                foregroundColor: AppTheme.errorRed,
                side: const BorderSide(color: AppTheme.errorRed, width: 1.2),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(AppTheme.radiusMd),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
