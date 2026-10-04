// lib/features/loads/presentation/widgets/load_card.dart
// Modern yük kartı — dikey rota göstergesi + badge row + action footer.

import 'package:flutter/material.dart';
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
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          AppTheme.space4,
          AppTheme.space4,
          AppTheme.space4,
          AppTheme.space3,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ─── Üst satır: badge + süre ──────────────────────────
            Row(
              children: [
                if (load.source == LoadSource.whatsapp)
                  _StatusBadge(
                    label: 'WhatsApp',
                    icon: Icons.message_rounded,
                    color: AppTheme.whatsappGreen,
                  ),
                if (isNearby) ...[
                  if (load.source == LoadSource.whatsapp)
                    const SizedBox(width: AppTheme.space2),
                  _StatusBadge(
                    label: 'Yakın',
                    icon: Icons.near_me_rounded,
                    color: AppTheme.nearbyBlue,
                  ),
                ],
                const Spacer(),
                Icon(
                  Icons.schedule_rounded,
                  size: 13,
                  color: AppTheme.textDim,
                ),
                const SizedBox(width: AppTheme.space1),
                Text(
                  load.timeAgo,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: AppTheme.textDim,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppTheme.space3),
            // ─── Rota (dikey, trip-style) ─────────────────────────
            _RouteBlock(
              originCity: load.originCity,
              originDistrict: load.originDistrict,
              destCity: load.destinationCity,
              destDistrict: load.destinationDistrict,
            ),
            const SizedBox(height: AppTheme.space4),
            // ─── Attribute row ────────────────────────────────────
            Wrap(
              spacing: AppTheme.space2,
              runSpacing: AppTheme.space2,
              children: [
                if (load.vehicleType != null)
                  _AttrChip(
                    label: load.vehicleTypeLabel,
                    icon: Icons.local_shipping_rounded,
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
                  ),
                if (load.loadType != null && load.loadType!.isNotEmpty)
                  _AttrChip(
                    label: load.loadType!,
                    icon: Icons.category_rounded,
                  ),
              ],
            ),
            // ─── Pickup date highlight ────────────────────────────
            if (load.pickupDate != null && load.pickupDate!.isNotEmpty) ...[
              const SizedBox(height: AppTheme.space3),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppTheme.space3,
                  vertical: AppTheme.space2,
                ),
                decoration: BoxDecoration(
                  color: AppTheme.primaryYellow.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(AppTheme.radiusSm),
                  border: Border.all(
                    color: AppTheme.primaryYellow.withValues(alpha: 0.3),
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
                        'Yükleme ${load.pickupDate}',
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: AppTheme.primaryYellow,
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
            // ─── Fiyat / Ödeme ────────────────────────────────────
            if (load.price != null ||
                load.paymentType != PaymentType.belirtilmemis) ...[
              const SizedBox(height: AppTheme.space3),
              Row(
                children: [
                  if (load.price != null) ...[
                    Text(
                      load.price!,
                      style: theme.textTheme.titleLarge?.copyWith(
                        color: AppTheme.primaryYellow,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(width: AppTheme.space2),
                  ],
                  if (load.paymentType == PaymentType.pesin)
                    _StatusBadge(
                      label: 'Peşin',
                      icon: Icons.payments_rounded,
                      color: AppTheme.successGreen,
                    ),
                  if (load.paymentType == PaymentType.vadeli)
                    _StatusBadge(
                      label: 'Vadeli',
                      icon: Icons.calendar_month_rounded,
                      color: AppTheme.textMuted,
                    ),
                ],
              ),
            ],
            const SizedBox(height: AppTheme.space4),
            const Divider(height: 1),
            const SizedBox(height: AppTheme.space3),
            // ─── Action footer ────────────────────────────────────
            if (load.contactPhone.isNotEmpty) ...[
              Row(
                children: [
                  Expanded(
                    flex: 3,
                    child: _ActionButton(
                      label: 'Ara',
                      icon: Icons.phone_rounded,
                      background: AppTheme.primaryYellow,
                      foreground: AppTheme.primaryBlack,
                      onTap: () =>
                          _showPhonePicker(context, action: _call),
                    ),
                  ),
                  const SizedBox(width: AppTheme.space2),
                  Expanded(
                    flex: 3,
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
                    '+${load.contactPhones.length - 1} ek numara mevcut',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: AppTheme.textDim,
                      fontSize: 11,
                    ),
                  ),
                ),
              ],
            ] else
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppTheme.space3,
                  vertical: AppTheme.space3,
                ),
                decoration: BoxDecoration(
                  color: AppTheme.cardBackgroundAlt,
                  borderRadius: BorderRadius.circular(AppTheme.radiusSm),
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
                        'İletişim ilan metninde — detaylara bak.',
                        style: theme.textTheme.bodyMedium?.copyWith(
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
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Padding(
              padding: EdgeInsets.fromLTRB(
                AppTheme.space5,
                AppTheme.space4,
                AppTheme.space5,
                AppTheme.space2,
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.phone_rounded,
                    color: AppTheme.primaryYellow,
                    size: 22,
                  ),
                  SizedBox(width: AppTheme.space3),
                  Text(
                    'Hangi numarayı arayalım?',
                    style: TextStyle(
                      color: AppTheme.textLight,
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
            ...phones.map(
              (p) => ListTile(
                leading: const Icon(
                  Icons.phone_rounded,
                  color: AppTheme.successGreen,
                ),
                title: Text(
                  p,
                  style: const TextStyle(
                    color: AppTheme.textLight,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                trailing: const Icon(
                  Icons.arrow_forward_rounded,
                  color: AppTheme.textDim,
                  size: 18,
                ),
                onTap: () => Navigator.pop(ctx, p),
              ),
            ),
            const SizedBox(height: AppTheme.space3),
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
      'Merhaba, ${load.originCity} - ${load.destinationCity} ilanınız için arıyorum.',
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

// ─── Dikey rota göstergesi ──────────────────────────────────────────────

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
    final theme = Theme.of(context);
    return Row(
      children: [
        // Sol dikey timeline
        Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 10,
              height: 10,
              decoration: BoxDecoration(
                color: AppTheme.primaryYellow,
                shape: BoxShape.circle,
                border: Border.all(
                  color: AppTheme.primaryYellow.withValues(alpha: 0.3),
                  width: 3,
                ),
              ),
            ),
            Container(
              width: 2,
              height: 28,
              color: AppTheme.divider,
            ),
            Container(
              width: 10,
              height: 10,
              decoration: BoxDecoration(
                color: AppTheme.accentIndigo,
                shape: BoxShape.circle,
                border: Border.all(
                  color: AppTheme.accentIndigo.withValues(alpha: 0.3),
                  width: 3,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(width: AppTheme.space3),
        // Sağ başlıklar
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                originCity,
                style: theme.textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              if (originDistrict != null)
                Text(
                  originDistrict!,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: AppTheme.textMuted,
                    fontSize: 12,
                  ),
                ),
              const SizedBox(height: AppTheme.space3),
              Text(
                destCity,
                style: theme.textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              if (destDistrict != null)
                Text(
                  destDistrict!,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: AppTheme.textMuted,
                    fontSize: 12,
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

// ─── Status badge (küçük renkli pill) ─────────────────────────────────────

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
        horizontal: AppTheme.space2,
        vertical: 3,
      ),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(AppTheme.radiusSm),
        border: Border.all(color: color.withValues(alpha: 0.3), width: 1),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 11, color: color),
          const SizedBox(width: 4),
          Text(
            label,
            style: TextStyle(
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

// ─── Attribute chip (nötr, chip-tema üstü) ────────────────────────────────

class _AttrChip extends StatelessWidget {
  final String label;
  final IconData icon;

  const _AttrChip({required this.label, required this.icon});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppTheme.space3,
        vertical: AppTheme.space1 + 2,
      ),
      decoration: BoxDecoration(
        color: AppTheme.cardBackgroundAlt,
        borderRadius: BorderRadius.circular(AppTheme.radiusXl),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: AppTheme.textMuted),
          const SizedBox(width: AppTheme.space1 + 2),
          Text(
            label,
            style: const TextStyle(
              color: AppTheme.textLight,
              fontSize: 12,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}

// ─── Action button (filled, 48px touch) ──────────────────────────────────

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
      height: 44,
      child: ElevatedButton(
        onPressed: onTap,
        style: ElevatedButton.styleFrom(
          backgroundColor: background,
          foregroundColor: foreground,
          minimumSize: const Size(0, 44),
          padding: const EdgeInsets.symmetric(horizontal: AppTheme.space3),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppTheme.radiusMd),
          ),
          elevation: 0,
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 17, color: foreground),
            const SizedBox(width: AppTheme.space2),
            Text(
              label,
              style: TextStyle(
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
