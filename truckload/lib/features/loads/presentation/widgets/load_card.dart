// lib/features/loads/presentation/widgets/load_card.dart
// Modern yük kartı — dikey rota göstergesi + badge row + attribute chips + action footer.

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../../core/models/load_model.dart';
import '../../../../core/theme/app_theme.dart';

class LoadCard extends StatelessWidget {
  final Load load;
  final bool isNearby;

  const LoadCard({
    super.key,
    required this.load,
    this.isNearby = false,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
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
            // ─── Üst satır: badge'ler + zaman damgası ─────────────
            Row(
              children: [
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
            const SizedBox(height: AppTheme.space3),
            const Divider(color: AppTheme.divider, height: 1),
            const SizedBox(height: AppTheme.space3),
            // ─── Action Butonları ─────────────────────────────────
            if (load.contactPhone.isNotEmpty) ...[
              Row(
                children: [
                  Expanded(
                    flex: 1,
                    child: _ActionButton(
                      label: 'Hemen Ara',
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
              if (load.contactPhones.length > 1) ...[
                const SizedBox(height: AppTheme.space2),
                Center(
                  child: Text(
                    '+${load.contactPhones.length - 1} alternatif numara kayıtlı',
                    style: GoogleFonts.plusJakartaSans(
                      color: AppTheme.textDim,
                      fontSize: 11,
                      fontWeight: FontWeight.w500,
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
          ],
        ),
      ),
    );
  }

  Future<void> _showPhonePicker(
    BuildContext context, {
    required Future<void> Function(BuildContext, String) action,
  }) async {
    final phones = load.contactPhones.isNotEmpty
        ? load.contactPhones
        : [load.contactPhone];
    if (phones.length == 1) {
      await action(context, phones.first);
      return;
    }
    final selected = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: AppTheme.cardBackground,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(AppTheme.radiusXl)),
      ),
      builder: (ctx) => SafeArea(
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
                  const Icon(
                    Icons.phone_rounded,
                    color: AppTheme.primaryYellow,
                    size: 22,
                  ),
                  const SizedBox(width: AppTheme.space3),
                  Text(
                    'İletişim Numarasını Seçin',
                    style: GoogleFonts.outfit(
                      color: AppTheme.textLight,
                      fontSize: 17,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
            const Divider(color: AppTheme.divider),
            ...phones.map(
              (p) => ListTile(
                leading: Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: AppTheme.primaryYellow.withValues(alpha: 0.12),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.phone_rounded,
                    color: AppTheme.primaryYellow,
                    size: 18,
                  ),
                ),
                title: Text(
                  p,
                  style: GoogleFonts.plusJakartaSans(
                    color: AppTheme.textLight,
                    fontWeight: FontWeight.w600,
                    fontSize: 15,
                  ),
                ),
                trailing: const Icon(
                  Icons.arrow_forward_ios_rounded,
                  color: AppTheme.textDim,
                  size: 14,
                ),
                onTap: () => Navigator.pop(ctx, p),
              ),
            ),
            const SizedBox(height: AppTheme.space4),
          ],
        ),
      ),
    );
    if (selected != null && context.mounted) {
      await action(context, selected);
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
    return SizedBox(
      height: 48,
      child: ElevatedButton(
        onPressed: onTap,
        style: ElevatedButton.styleFrom(
          backgroundColor: background,
          foregroundColor: foreground,
          minimumSize: const Size(0, 48),
          padding: const EdgeInsets.symmetric(horizontal: AppTheme.space3),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppTheme.radiusMd),
          ),
          elevation: 2,
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 18, color: foreground),
            const SizedBox(width: AppTheme.space2),
            Text(
              label,
              style: GoogleFonts.plusJakartaSans(
                color: foreground,
                fontSize: 14,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
