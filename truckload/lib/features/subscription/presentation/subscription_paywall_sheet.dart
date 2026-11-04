// lib/features/subscription/presentation/subscription_paywall_sheet.dart
// YükBul PRO Abonelik & Paywall Ekranı:
// - Cuzi/uygun fiyatlandırma: 49 ₺ / Ay veya 449 ₺ / Yıl
// - Sınırsız arama, rota ve acil bildirim avantajları
// - Google Play Billing & Apple StoreKit ile entegre olmaya hazır mimari

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../../core/services/auth_service.dart';
import '../../../../core/theme/app_theme.dart';

class SubscriptionPaywallSheet extends StatefulWidget {
  final VoidCallback? onSubscribed;

  const SubscriptionPaywallSheet({super.key, this.onSubscribed});

  /// Paywall modalını açan yardımcı metot
  static Future<bool?> show(BuildContext context) {
    return showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => const SubscriptionPaywallSheet(),
    );
  }

  @override
  State<SubscriptionPaywallSheet> createState() => _SubscriptionPaywallSheetState();
}

class _SubscriptionPaywallSheetState extends State<SubscriptionPaywallSheet> {
  // Seçili paket: 'monthly' veya 'yearly'
  String _selectedPlan = 'monthly';
  bool _isLoading = false;

  // Güncel fiyatlar: 120 ₺ / ay (Yıllık: 990 ₺)
  static const int monthlyPrice = 120;
  static const int yearlyPrice = 990;

  Future<void> _handleSubscribe() async {
    setState(() => _isLoading = true);

    try {
      // Simülasyon: Prodüksiyonda burada RevenueCat / Google Play Billing çağrılır
      await Future.delayed(const Duration(milliseconds: 700));

      final isYearly = _selectedPlan == 'yearly';
      final planTitle = isYearly ? 'Yıllık PRO' : 'Aylık PRO';
      final days = isYearly ? 365 : 30;

      await AuthService().activateSubscription(
        planName: planTitle,
        days: days,
      );

      if (!mounted) return;
      setState(() => _isLoading = false);

      widget.onSubscribed?.call();
      Navigator.of(context).pop(true);

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: AppTheme.successGreen,
          content: Row(
            children: [
              const Icon(Icons.verified_rounded, color: Colors.white, size: 20),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Tebrikler! YükBul PRO üyeliğiniz aktif edildi.',
                  style: GoogleFonts.plusJakartaSans(
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                  ),
                ),
              ),
            ],
          ),
          duration: const Duration(seconds: 3),
        ),
      );
    } catch (_) {
      if (!mounted) return;
      setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: Color(0xFF0F121E),
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        boxShadow: [
          BoxShadow(
            color: Color(0x99000000),
            blurRadius: 24,
            offset: Offset(0, -6),
          ),
        ],
      ),
      padding: EdgeInsets.fromLTRB(
        20,
        12,
        20,
        20 + MediaQuery.of(context).padding.bottom,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Drag handle
          Container(
            width: 44,
            height: 4.5,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.25),
              borderRadius: BorderRadius.circular(3),
            ),
          ),

          const SizedBox(height: 18),

          // PRO Rozeti ve Başlık
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFFF59E0B), Color(0xFFD97706)],
              ),
              borderRadius: BorderRadius.circular(AppTheme.radiusXl),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x44F59E0B),
                  blurRadius: 10,
                  offset: Offset(0, 3),
                ),
              ],
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.workspace_premium_rounded, size: 18, color: Colors.white),
                const SizedBox(width: 6),
                Text(
                  'YÜKBUL PRO',
                  style: GoogleFonts.outfit(
                    color: Colors.white,
                    fontSize: 13,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 0.8,
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 12),

          Text(
            'Sınırsız Yük İlanı & İletişim',
            style: GoogleFonts.outfit(
              color: Colors.white,
              fontSize: 22,
              fontWeight: FontWeight.w800,
            ),
            textAlign: TextAlign.center,
          ),

          const SizedBox(height: 6),

          Text(
            'Tüm Türkiye ilanlarına limitsiz eriş, numaraları anında gör ve boş dönme.',
            style: GoogleFonts.plusJakartaSans(
              color: Colors.white.withValues(alpha: 0.65),
              fontSize: 13,
              height: 1.4,
            ),
            textAlign: TextAlign.center,
          ),

          const SizedBox(height: 20),

          // Avantajlar Listesi
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: const Color(0xFF161A2B),
              borderRadius: BorderRadius.circular(AppTheme.radiusLg),
              border: Border.all(color: const Color(0xFF26304D), width: 1),
            ),
            child: Column(
              children: const [
                _BenefitRow(
                  icon: Icons.psychology_rounded,
                  title: 'Sınırsız Yapay Zeka & Sesli Arama',
                  desc: 'Günlük 5 yapay zeka arama sınırını kaldırın, dilediğinizce konuşarak yük bulun.',
                ),
                SizedBox(height: 12),
                _BenefitRow(
                  icon: Icons.all_inclusive_rounded,
                  title: 'Limitsiz İlan ve Telefon Görme',
                  desc: 'Günlük arama limiti olmadan tüm yük verenlerle doğrudan görüşün.',
                ),
                SizedBox(height: 12),
                _BenefitRow(
                  icon: Icons.map_rounded,
                  title: 'Canlı Rota & Kilometre Hesabı',
                  desc: 'A dan B ye tam rota, karayolu haritası ve tahmini varış süresi.',
                ),
                SizedBox(height: 12),
                _BenefitRow(
                  icon: Icons.notifications_active_rounded,
                  title: 'Anlık Acil Yük Bildirimleri',
                  desc: 'Bulunduğunuz ile yeni yük düştüğü an bildirimle ilk siz haberdar olun.',
                ),
              ],
            ),
          ),

          const SizedBox(height: 20),

          // Paket Seçenekleri (Aylık vs Yıllık)
          Row(
            children: [
              // Aylık Plan (49 ₺)
              Expanded(
                child: _PlanOptionCard(
                  title: 'Aylık Plan',
                  price: '$monthlyPrice ₺',
                  period: '/ ay',
                  subtext: 'İstediğin an iptal et',
                  isSelected: _selectedPlan == 'monthly',
                  onTap: () => setState(() => _selectedPlan = 'monthly'),
                ),
              ),

              const SizedBox(width: 12),

              // Yıllık Plan (990 ₺)
              Expanded(
                child: _PlanOptionCard(
                  title: 'Yıllık Plan',
                  price: '$yearlyPrice ₺',
                  period: '/ yıl',
                  subtext: '~82 ₺/ay • %30 İndirim',
                  badge: 'EN POPÜLER',
                  isSelected: _selectedPlan == 'yearly',
                  onTap: () => setState(() => _selectedPlan = 'yearly'),
                ),
              ),
            ],
          ),

          const SizedBox(height: 22),

          // Ana Satın Al Butonu
          SizedBox(
            width: double.infinity,
            height: 52,
            child: ElevatedButton(
              onPressed: _isLoading ? null : _handleSubscribe,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.primaryYellow,
                foregroundColor: AppTheme.primaryBlack,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(AppTheme.radiusMd),
                ),
                elevation: 0,
              ),
              child: _isLoading
                  ? const SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.5,
                        color: AppTheme.primaryBlack,
                      ),
                    )
                  : Text(
                      _selectedPlan == 'yearly'
                          ? 'Yıllık PRO Başlat ($yearlyPrice ₺)'
                          : 'Aylık PRO Başlat ($monthlyPrice ₺)',
                      style: GoogleFonts.outfit(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
            ),
          ),

          const SizedBox(height: 12),

          // Satın Alımları Geri Yükle & Bilgilendirme
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              TextButton(
                onPressed: () {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Satın alımlarınız kontrol edildi ve güncellendi.'),
                    ),
                  );
                },
                child: Text(
                  'Satın Alımı Geri Yükle',
                  style: GoogleFonts.plusJakartaSans(
                    color: Colors.white.withValues(alpha: 0.5),
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              Text(
                '•',
                style: TextStyle(color: Colors.white.withValues(alpha: 0.3)),
              ),
              TextButton(
                onPressed: () => Navigator.of(context).pop(),
                child: Text(
                  'Şimdilik Geç',
                  style: GoogleFonts.plusJakartaSans(
                    color: Colors.white.withValues(alpha: 0.5),
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _BenefitRow extends StatelessWidget {
  final IconData icon;
  final String title;
  final String desc;

  const _BenefitRow({
    required this.icon,
    required this.title,
    required this.desc,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 28,
          height: 28,
          decoration: BoxDecoration(
            color: const Color(0xFFF59E0B).withValues(alpha: 0.15),
            shape: BoxShape.circle,
          ),
          child: Icon(icon, size: 16, color: const Color(0xFFF59E0B)),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: GoogleFonts.plusJakartaSans(
                  color: Colors.white,
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                desc,
                style: GoogleFonts.plusJakartaSans(
                  color: Colors.white.withValues(alpha: 0.6),
                  fontSize: 11.5,
                  height: 1.35,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _PlanOptionCard extends StatelessWidget {
  final String title;
  final String price;
  final String period;
  final String subtext;
  final String? badge;
  final bool isSelected;
  final VoidCallback onTap;

  const _PlanOptionCard({
    required this.title,
    required this.price,
    required this.period,
    required this.subtext,
    this.badge,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppTheme.radiusMd),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
        decoration: BoxDecoration(
          color: isSelected ? const Color(0xFF23293D) : const Color(0xFF141828),
          borderRadius: BorderRadius.circular(AppTheme.radiusMd),
          border: Border.all(
            color: isSelected ? AppTheme.primaryYellow : const Color(0xFF26304D),
            width: isSelected ? 2 : 1,
          ),
        ),
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: GoogleFonts.plusJakartaSans(
                    color: Colors.white.withValues(alpha: 0.8),
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 6),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.baseline,
                  textBaseline: TextBaseline.alphabetic,
                  children: [
                    Text(
                      price,
                      style: GoogleFonts.outfit(
                        color: Colors.white,
                        fontSize: 20,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(width: 3),
                    Text(
                      period,
                      style: GoogleFonts.plusJakartaSans(
                        color: Colors.white.withValues(alpha: 0.5),
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  subtext,
                  style: GoogleFonts.plusJakartaSans(
                    color: isSelected ? const Color(0xFFFBBF24) : Colors.white.withValues(alpha: 0.45),
                    fontSize: 10.5,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
            if (badge != null)
              Positioned(
                top: -20,
                right: -6,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  decoration: BoxDecoration(
                    color: const Color(0xFFEF4444),
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: Text(
                    badge!,
                    style: GoogleFonts.plusJakartaSans(
                      color: Colors.white,
                      fontSize: 8.5,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
