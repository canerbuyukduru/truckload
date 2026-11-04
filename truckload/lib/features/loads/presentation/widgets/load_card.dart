// lib/features/loads/presentation/widgets/load_card.dart
// Modern yük kartı — dikey rota göstergesi + badge row + attribute chips + action footer.

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../../core/models/load_model.dart';
import '../../../../core/services/anti_scraping_service.dart';
import '../../../../core/services/auth_service.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/solid_button.dart';
import '../../../auth/presentation/quick_phone_auth_sheet.dart';
import '../screens/load_detail_screen.dart';

class LoadCard extends StatelessWidget {
  final Load load;
  final bool isNearby;
  final bool showStatusReport;

  const LoadCard({
    super.key,
    required this.load,
    this.isNearby = false,
    this.showStatusReport = false,
  });

  @override
  Widget build(BuildContext context) {
    return SolidPressable(
      onTap: () => LoadDetailScreen.open(context, load),
      scaleDown: 0.98,
      child: Card(
        color: AppTheme.cardBackground,
        margin: const EdgeInsets.symmetric(
          horizontal: AppTheme.space4,
          vertical: AppTheme.space2 + 2,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppTheme.radiusLg),
          side: const BorderSide(color: AppTheme.divider, width: 1.2),
        ),
        child: Padding(
          padding: const EdgeInsets.all(AppTheme.space4),
          child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ─── Üst satır: badge'ler + ilan durumu + zaman damgası ─────────────
            Row(
              children: [
                if (load.isUrgent) ...[
                  const _StatusBadge(
                    label: 'ACİL YÜK',
                    icon: Icons.bolt_rounded,
                    color: Color(0xFFEF4444),
                  ),
                  const SizedBox(width: AppTheme.space2),
                ],
                if (load.source == LoadSource.whatsapp)
                  const _StatusBadge(
                    label: 'WhatsApp İlanı',
                    icon: Icons.chat_bubble_outline_rounded,
                    color: AppTheme.whatsappGreen,
                  ),
                if (isNearby) ...[
                  if (load.source == LoadSource.whatsapp)
                    const SizedBox(width: AppTheme.space2),
                  const _StatusBadge(
                    label: 'Yakın Rota',
                    icon: Icons.near_me_rounded,
                    color: AppTheme.nearbyBlue,
                  ),
                ],
                const Spacer(),
                if (showStatusReport) ...[
                  _FreshnessReportButton(load: load),
                  const SizedBox(width: AppTheme.space2),
                ],
                const Icon(
                  Icons.access_time_rounded,
                  size: 13,
                  color: AppTheme.textDim,
                ),
                const SizedBox(width: AppTheme.space1),
                Text(
                  load.timeAgo,
                  style: GoogleFonts.plusJakartaSans(
                    color: AppTheme.textDim,
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppTheme.space4),
            // ─── Rota (Dikey, Güzergah Hattı) ─────────────────────
            _RouteBlock(
              originCity: load.originCity,
              originDistrict: load.originDistrict,
              destCity: load.destinationCity,
              destDistrict: load.destinationDistrict,
            ),
            const SizedBox(height: AppTheme.space4),
            // ─── Attribute row (Araç, Kasa, Tonaj, Yük) ───────────
            Wrap(
              spacing: AppTheme.space2,
              runSpacing: AppTheme.space2,
              children: [
                if (load.vehicleType != null)
                  _AttrChip(
                    label: load.vehicleTypeLabel,
                    icon: Icons.local_shipping_rounded,
                    highlight: true,
                  ),
                if (load.bodyType != null)
                  _AttrChip(
                    label: load.bodyTypeLabel,
                    icon: Icons.inventory_2_rounded,
                  ),
                if (load.tonnage != null)
                  _AttrChip(
                    label: _formatTonnage(load.tonnage!),
                    icon: Icons.scale_rounded,
                    accentColor: AppTheme.primaryYellow,
                  ),
                if (load.loadType != null && load.loadType!.isNotEmpty)
                  _AttrChip(
                    label: load.loadType!,
                    icon: Icons.category_rounded,
                  ),
              ],
            ),
            // ─── Yükleme Tarihi Vurgusu ────────────────────────────
            if (load.pickupDate != null && load.pickupDate!.isNotEmpty) ...[
              const SizedBox(height: AppTheme.space3),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppTheme.space3,
                  vertical: AppTheme.space2 - 1,
                ),
                decoration: BoxDecoration(
                  color: AppTheme.primaryYellow.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(AppTheme.radiusSm),
                  border: Border.all(
                    color: AppTheme.primaryYellow.withValues(alpha: 0.25),
                    width: 1,
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.event_available_rounded,
                      size: 15,
                      color: AppTheme.primaryYellow,
                    ),
                    const SizedBox(width: AppTheme.space2),
                    Expanded(
                      child: Text(
                        'Yükleme Tarihi: ${load.pickupDate}',
                        style: GoogleFonts.plusJakartaSans(
                          color: AppTheme.primaryYellow,
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
            // ─── Fiyat & Ödeme Durumu ─────────────────────────────
            if (load.price != null ||
                load.paymentType != PaymentType.belirtilmemis) ...[
              const SizedBox(height: AppTheme.space3),
              Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  if (load.price != null) ...[
                    Text(
                      load.price!,
                      style: GoogleFonts.outfit(
                        color: AppTheme.successGreen,
                        fontSize: 19,
                        fontWeight: FontWeight.w700,
                        letterSpacing: -0.2,
                      ),
                    ),
                    const SizedBox(width: AppTheme.space2),
                  ],
                  if (load.paymentType == PaymentType.pesin)
                    const _StatusBadge(
                      label: 'Peşin Ödeme',
                      icon: Icons.payments_rounded,
                      color: AppTheme.successGreen,
                    ),
                  if (load.paymentType == PaymentType.vadeli)
                    const _StatusBadge(
                      label: 'Vadeli',
                      icon: Icons.calendar_month_rounded,
                      color: AppTheme.textMuted,
                    ),
                ],
              ),
            ],
            // ─── Güvenlik & Kapora Dolandırıcılığı Uyarısı (P0) ───
            Container(
              margin: const EdgeInsets.only(top: AppTheme.space3),
              padding: const EdgeInsets.symmetric(
                horizontal: AppTheme.space3,
                vertical: AppTheme.space2 + 1,
              ),
              decoration: BoxDecoration(
                color: AppTheme.warningOrange.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(AppTheme.radiusSm),
                border: Border.all(
                  color: AppTheme.warningOrange.withValues(alpha: 0.35),
                  width: 1,
                ),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(
                    Icons.gpp_maybe_rounded,
                    size: 16,
                    color: AppTheme.warningOrange,
                  ),
                  const SizedBox(width: AppTheme.space2),
                  Expanded(
                    child: Text(
                      'GÜVENLİK UYARISI: Yükü ve evrakları doğrulamadan kesinlikle kapora veya ön ödeme yatırmayın!',
                      style: GoogleFonts.plusJakartaSans(
                        color: const Color(0xFFFDBA74),
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                        height: 1.3,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppTheme.space3),
            // ─── Numara Maskesi & Saatlik Güvenlik Kotası (Anti-Scraping) ──
            if (load.allPhones.isNotEmpty) ...[
              Row(
                children: [
                  const Icon(
                    Icons.lock_outline_rounded,
                    size: 13,
                    color: AppTheme.textDim,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    'İletişim: ${AntiScrapingService().maskPhoneNumber(load.allPhones.first)}',
                    style: GoogleFonts.plusJakartaSans(
                      color: AppTheme.textDim,
                      fontSize: 11.5,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  const Spacer(),
                  FutureBuilder<int>(
                    future: AntiScrapingService().getRemainingQuota(),
                    builder: (_, snap) {
                      final q = snap.data ?? AntiScrapingService.kMaxRevealsPerHour;
                      return Text(
                        'Saatlik Hak: $q/20',
                        style: GoogleFonts.plusJakartaSans(
                          color: q <= 3 ? AppTheme.warningOrange : AppTheme.textDim,
                          fontSize: 11,
                          fontWeight: FontWeight.w500,
                        ),
                      );
                    },
                  ),
                ],
              ),
              const SizedBox(height: AppTheme.space2),
            ],
            const Divider(color: AppTheme.divider, height: 1),
            const SizedBox(height: AppTheme.space3),
            // ─── Action Butonları ─────────────────────────────────
            if (load.allPhones.isNotEmpty) ...[
              Row(
                children: [
                  Expanded(
                    flex: 1,
                    child: _ActionButton(
                      label: load.allPhones.length > 1
                          ? 'Ara (${load.allPhones.length} No)'
                          : 'Hemen Ara',
                      icon: Icons.phone_in_talk_rounded,
                      background: AppTheme.primaryYellow,
                      foreground: AppTheme.primaryBlack,
                      onTap: () => _showPhonePicker(context, action: _call),
                    ),
                  ),
                  const SizedBox(width: AppTheme.space2),
                  Expanded(
                    flex: 1,
                    child: _ActionButton(
                      label: 'WhatsApp',
                      icon: Icons.chat_rounded,
                      background: AppTheme.whatsappGreen,
                      foreground: Colors.white,
                      onTap: () =>
                          _showPhonePicker(context, action: _whatsapp),
                    ),
                  ),
                ],
              ),
              if (load.allPhones.length > 1) ...[
                const SizedBox(height: AppTheme.space2),
                InkWell(
                  onTap: () => _showPhonePicker(context, action: _call),
                  borderRadius: BorderRadius.circular(AppTheme.radiusSm),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 3, horizontal: 6),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(
                          Icons.call_split_rounded,
                          size: 13,
                          color: AppTheme.primaryYellow,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          '${load.allPhones.length} farklı arama numarası var (seçmek için dokunun)',
                          style: GoogleFonts.plusJakartaSans(
                            color: AppTheme.primaryYellow,
                            fontSize: 11.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ] else
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppTheme.space3,
                  vertical: AppTheme.space2 + 2,
                ),
                decoration: BoxDecoration(
                  color: AppTheme.cardBackgroundAlt,
                  borderRadius: BorderRadius.circular(AppTheme.radiusSm),
                  border: Border.all(color: AppTheme.divider, width: 1),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.info_outline_rounded,
                      size: 16,
                      color: AppTheme.textMuted,
                    ),
                    const SizedBox(width: AppTheme.space2),
                    Expanded(
                      child: Text(
                        'İletişim numarası ilan metninde yer alıyor.',
                        style: GoogleFonts.plusJakartaSans(
                          color: AppTheme.textMuted,
                          fontSize: 12,
                        ),
                      ),
                    ),
                  ],
                ),
              ),

            // ─── Yol Haritası & İlan Detayı Butonu ────────────────
            const SizedBox(height: AppTheme.space3),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(
                horizontal: AppTheme.space3 + 2,
                vertical: AppTheme.space2 + 2,
              ),
              decoration: BoxDecoration(
                color: AppTheme.primaryPurpleLight.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(AppTheme.radiusSm),
                border: Border.all(
                  color: AppTheme.primaryPurpleLight.withValues(alpha: 0.35),
                  width: 1,
                ),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.map_rounded,
                    size: 15,
                    color: AppTheme.primaryYellow,
                  ),
                  const SizedBox(width: AppTheme.space2),
                  Expanded(
                    child: Text(
                      'A ➔ B Yol Haritası & Orijinal Mesajı Gör',
                      style: GoogleFonts.plusJakartaSans(
                        color: AppTheme.textLight,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  const Icon(
                    Icons.arrow_forward_ios_rounded,
                    size: 12,
                    color: AppTheme.primaryYellow,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    ),
  );
  }

  Future<void> _showPhonePicker(
    BuildContext context, {
    required Future<void> Function(BuildContext, String) action,
  }) async {
    // ─── Misafir Modu Kontrolü: Yük verenle iletişim için tek seferlik telefon doğrulaması ───
    if (!AuthService().isLoggedIn) {
      final loggedIn = await QuickPhoneAuthSheet.show(
        context,
        title: 'Yük Sahibini Aramak İçin',
        reason: 'Yük verenle doğrudan ve güvenli iletişim kurabilmek için lütfen telefon numaranızı girin.',
        actionLabel: 'Onayla ve Devam Et',
      );
      if (!loggedIn || !context.mounted) return;
    }

    // ─── Anti-Scraping / Bot Kotası Kontrolü ─────────────────────
    final allowed = await AntiScrapingService().canRevealContact();
    if (!allowed) {
      if (context.mounted) {
        showDialog(
          context: context,
          builder: (ctx) => AlertDialog(
            backgroundColor: AppTheme.cardBackground,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppTheme.radiusLg),
              side: const BorderSide(color: AppTheme.warningOrange, width: 1.2),
            ),
            title: Row(
              children: [
                const Icon(
                  Icons.shield_rounded,
                  color: AppTheme.warningOrange,
                  size: 22,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Güvenlik Kotası (Anti-Scraping)',
                    style: GoogleFonts.outfit(
                      color: AppTheme.textLight,
                      fontSize: 16.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
            content: Text(
              'Numara toplama botlarını ve kötü niyetli veri çekimini engellemek için saatte en fazla 20 ilan ile iletişim kurabilirsiniz.\n\nLütfen bir süre bekleyin veya müşteri desteği ile iletişime geçin.',
              style: GoogleFonts.plusJakartaSans(
                color: AppTheme.textMuted,
                fontSize: 13.5,
                height: 1.4,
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
      }
      return;
    }

    final phones = load.allPhones;
    if (phones.isEmpty) return;

    if (phones.length == 1) {
      await AntiScrapingService().recordReveal(phones.first);
      if (context.mounted) {
        await action(context, phones.first);
      }
      return;
    }
    if (!context.mounted) return;
    final selected = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: AppTheme.cardBackground,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(AppTheme.radiusXl)),
      ),
      builder: (ctx) => SafeArea(
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.of(ctx).size.height * 0.78,
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppTheme.space5,
                    AppTheme.space4,
                    AppTheme.space5,
                    AppTheme.space2,
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 38,
                        height: 38,
                        decoration: BoxDecoration(
                          color: AppTheme.primaryYellow.withValues(alpha: 0.15),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.phone_rounded,
                          color: AppTheme.primaryYellow,
                          size: 20,
                        ),
                      ),
                      const SizedBox(width: AppTheme.space3),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Aramak İstediğiniz Numarayı Seçin',
                              style: GoogleFonts.outfit(
                                color: AppTheme.textLight,
                                fontSize: 16.5,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            Text(
                              'Bu ilanda ${phones.length} adet arama numarası kayıtlı',
                              style: GoogleFonts.plusJakartaSans(
                                color: AppTheme.textDim,
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const Divider(color: AppTheme.divider),
                ...phones.asMap().entries.map(
                  (entry) {
                    final idx = entry.key + 1;
                    final p = entry.value;
                    final pretty = _formatPhonePretty(p);
                    return ListTile(
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: AppTheme.space5,
                        vertical: 2,
                      ),
                      leading: Container(
                        width: 38,
                        height: 38,
                        decoration: BoxDecoration(
                          color: AppTheme.primaryYellow.withValues(alpha: 0.12),
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: AppTheme.primaryYellow.withValues(alpha: 0.35),
                            width: 1.2,
                          ),
                        ),
                        child: Center(
                          child: Text(
                            '$idx',
                            style: GoogleFonts.outfit(
                              color: AppTheme.primaryYellow,
                              fontWeight: FontWeight.w800,
                              fontSize: 15,
                            ),
                          ),
                        ),
                      ),
                      title: Text(
                        pretty,
                        style: GoogleFonts.plusJakartaSans(
                          color: AppTheme.textLight,
                          fontWeight: FontWeight.w700,
                          fontSize: 16,
                          letterSpacing: 0.3,
                        ),
                      ),
                      subtitle: Text(
                        idx == 1 ? 'Birincil Numara' : 'Alternatif Numara $idx',
                        style: GoogleFonts.plusJakartaSans(
                          color: AppTheme.textDim,
                          fontSize: 12,
                        ),
                      ),
                      trailing: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 7,
                        ),
                        decoration: BoxDecoration(
                          color: AppTheme.primaryYellow,
                          borderRadius: BorderRadius.circular(AppTheme.radiusSm),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              Icons.phone_in_talk_rounded,
                              size: 14,
                              color: AppTheme.primaryBlack,
                            ),
                            const SizedBox(width: 5),
                            Text(
                              'Ara',
                              style: GoogleFonts.plusJakartaSans(
                                color: AppTheme.primaryBlack,
                                fontWeight: FontWeight.w700,
                                fontSize: 13,
                              ),
                            ),
                          ],
                        ),
                      ),
                      onTap: () => Navigator.pop(ctx, p),
                    );
                  },
                ),
                // 5. numara veya son numara altta sıkışmasın diye ekstra ferah boşluk (gap)
                SizedBox(height: 36 + MediaQuery.of(ctx).padding.bottom),
              ],
            ),
          ),
        ),
      ),
    );
    if (selected != null && context.mounted) {
      await AntiScrapingService().recordReveal(selected);
      if (context.mounted) {
        await action(context, selected);
      }
    }
  }

  Future<void> _call(BuildContext context, String phone) async {
    final digits = phone.replaceAll(RegExp(r'\D'), '');
    if (digits.isEmpty) return;
    final uri = Uri.parse('tel:$digits');
    if (!await launchUrl(uri)) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Arama başlatılamadı.')),
        );
      }
    }
  }

  Future<void> _whatsapp(BuildContext context, String phone) async {
    final digits = phone.replaceAll(RegExp(r'\D'), '');
    final formatted = digits.startsWith('90') ? digits : '90$digits';
    final message = Uri.encodeComponent(
      'Merhaba, ${load.originCity} - ${load.destinationCity} yük ilanınız için yazıyorum.',
    );
    final uri = Uri.parse('https://wa.me/$formatted?text=$message');
    if (!await launchUrl(uri, mode: LaunchMode.externalApplication)) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('WhatsApp açılamadı.')),
        );
      }
    }
  }

  static String _formatPhonePretty(String p) {
    final digits = p.replaceAll(RegExp(r'\D'), '');
    if (digits.length == 11 && digits.startsWith('05')) {
      return '${digits.substring(0, 4)} ${digits.substring(4, 7)} ${digits.substring(7, 9)} ${digits.substring(9)}';
    } else if (digits.length == 10 && digits.startsWith('5')) {
      return '0${digits.substring(0, 3)} ${digits.substring(3, 6)} ${digits.substring(6, 8)} ${digits.substring(8)}';
    }
    return p;
  }

  static String _formatTonnage(double t) {
    if (t < 1) return '${(t * 1000).toStringAsFixed(0)} kg';
    if (t == t.toInt().toDouble()) return '${t.toInt()} ton';
    return '${t.toStringAsFixed(2)} ton';
  }
}

// ─── Dikey Güzergah Göstergesi ──────────────────────────────────────────

class _RouteBlock extends StatelessWidget {
  final String originCity;
  final String? originDistrict;
  final String destCity;
  final String? destDistrict;

  const _RouteBlock({
    required this.originCity,
    required this.originDistrict,
    required this.destCity,
    required this.destDistrict,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Sol dikey güzergah çizgisi & noktaları
        Padding(
          padding: const EdgeInsets.only(top: 4),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Kalkış noktası (Turkuaz glow)
              Container(
                width: 12,
                height: 12,
                decoration: BoxDecoration(
                  color: AppTheme.primaryYellow,
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: AppTheme.primaryYellow.withValues(alpha: 0.4),
                      blurRadius: 6,
                    ),
                  ],
                ),
              ),
              // Bağlantı hattı
              Container(
                width: 2,
                height: 32,
                margin: const EdgeInsets.symmetric(vertical: 2),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      AppTheme.primaryYellow,
                      AppTheme.successGreen.withValues(alpha: 0.6),
                    ],
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                  ),
                ),
              ),
              // Varış noktası (Zümrüt yeşili)
              Container(
                width: 12,
                height: 12,
                decoration: BoxDecoration(
                  color: AppTheme.successGreen,
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: AppTheme.successGreen.withValues(alpha: 0.4),
                      blurRadius: 6,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: AppTheme.space3 + 2),
        // Sağ Şehir & İlçe Bilgileri
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  Text(
                    originCity,
                    style: GoogleFonts.outfit(
                      color: AppTheme.textLight,
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  if (originDistrict != null && originDistrict!.isNotEmpty) ...[
                    const SizedBox(width: AppTheme.space2),
                    Text(
                      '($originDistrict)',
                      style: GoogleFonts.plusJakartaSans(
                        color: AppTheme.textMuted,
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ],
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Text(
                    destCity,
                    style: GoogleFonts.outfit(
                      color: AppTheme.textLight,
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  if (destDistrict != null && destDistrict!.isNotEmpty) ...[
                    const SizedBox(width: AppTheme.space2),
                    Text(
                      '($destDistrict)',
                      style: GoogleFonts.plusJakartaSans(
                        color: AppTheme.textMuted,
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }
}

// ─── Durum Rozeti (Badge Pill) ──────────────────────────────────────────

class _StatusBadge extends StatelessWidget {
  final String label;
  final IconData icon;
  final Color color;

  const _StatusBadge({
    required this.label,
    required this.icon,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppTheme.space2 + 2,
        vertical: 3.5,
      ),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(AppTheme.radiusSm),
        border: Border.all(
          color: color.withValues(alpha: 0.3),
          width: 1,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 12, color: color),
          const SizedBox(width: 4),
          Text(
            label,
            style: GoogleFonts.plusJakartaSans(
              color: color,
              fontSize: 11,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

// ─── Özellik Çipi (Attribute Chip) ──────────────────────────────────────

class _AttrChip extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool highlight;
  final Color? accentColor;

  const _AttrChip({
    required this.label,
    required this.icon,
    this.highlight = false,
    this.accentColor,
  });

  @override
  Widget build(BuildContext context) {
    final iconColor = accentColor ?? (highlight ? AppTheme.primaryYellow : AppTheme.textMuted);
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppTheme.space3,
        vertical: AppTheme.space1 + 2,
      ),
      decoration: BoxDecoration(
        color: AppTheme.cardBackgroundAlt,
        borderRadius: BorderRadius.circular(AppTheme.radiusMd),
        border: Border.all(
          color: highlight ? AppTheme.primaryYellow.withValues(alpha: 0.25) : AppTheme.divider,
          width: 1,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: iconColor),
          const SizedBox(width: AppTheme.space1 + 2),
          Text(
            label,
            style: GoogleFonts.plusJakartaSans(
              color: AppTheme.textLight,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

// ─── Aksiyon Butonu (Thumb-friendly CTA) ─────────────────────────────────

class _ActionButton extends StatelessWidget {
  final String label;
  final IconData icon;
  final Color background;
  final Color foreground;
  final VoidCallback onTap;

  const _ActionButton({
    required this.label,
    required this.icon,
    required this.background,
    required this.foreground,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return SolidButton(
      label: label,
      icon: icon,
      background: background,
      foreground: foreground,
      onTap: onTap,
    );
  }
}

// ─── İlan Güncellik / Bağlandı Bildirimi (P0 TTL & Bayat İlan Kontrolü) ─────

class _FreshnessReportButton extends StatelessWidget {
  final Load load;
  const _FreshnessReportButton({required this.load});

  void _showReportDialog(BuildContext context) {
    showModalBottomSheet(
      context: context,
      backgroundColor: AppTheme.cardBackground,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(AppTheme.radiusXl)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(AppTheme.space5),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 38,
                  height: 4,
                  decoration: BoxDecoration(
                    color: AppTheme.divider,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: AppTheme.space4),
              Row(
                children: [
                  const Icon(
                    Icons.verified_outlined,
                    color: AppTheme.primaryPurpleLight,
                    size: 22,
                  ),
                  const SizedBox(width: AppTheme.space2),
                  Text(
                    'İlan Güncellik Bildirimi',
                    style: GoogleFonts.outfit(
                      color: AppTheme.textLight,
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppTheme.space2),
              Text(
                'Bu yük için araç bulundu mu veya sefer bağlandı mı? Diğer şoförlerin vakit kaybetmemesi için durumu bildirin:',
                style: GoogleFonts.plusJakartaSans(
                  color: AppTheme.textMuted,
                  fontSize: 13,
                  height: 1.4,
                ),
              ),
              const SizedBox(height: AppTheme.space4),
              ElevatedButton.icon(
                onPressed: () {
                  Navigator.pop(ctx);
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Teşekkürler! İlan "Bağlandı" olarak işaretlenecek.'),
                      backgroundColor: AppTheme.primaryPurpleDark,
                    ),
                  );
                },
                icon: const Icon(Icons.check_circle_outline_rounded, size: 18),
                label: const Text('Evet, Yük Bağlandı (Kapat)'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.primaryPurple,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 13),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AppTheme.radiusMd),
                  ),
                ),
              ),
              const SizedBox(height: AppTheme.space2),
              OutlinedButton.icon(
                onPressed: () {
                  Navigator.pop(ctx);
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('İlanın aktifliği doğrulandı.'),
                      backgroundColor: AppTheme.successGreen,
                    ),
                  );
                },
                icon: const Icon(Icons.refresh_rounded, size: 18),
                label: const Text('Hayır, Hâlâ Aktif'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppTheme.textLight,
                  side: const BorderSide(color: AppTheme.divider),
                  padding: const EdgeInsets.symmetric(vertical: 13),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AppTheme.radiusMd),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: () => _showReportDialog(context),
      borderRadius: BorderRadius.circular(AppTheme.radiusSm),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
        decoration: BoxDecoration(
          color: AppTheme.cardBackgroundAlt,
          borderRadius: BorderRadius.circular(AppTheme.radiusSm),
          border: Border.all(color: AppTheme.divider, width: 0.9),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.flag_outlined,
              size: 11,
              color: AppTheme.textDim,
            ),
            const SizedBox(width: 4),
            Text(
              'Durum',
              style: GoogleFonts.plusJakartaSans(
                color: AppTheme.textDim,
                fontSize: 11,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

