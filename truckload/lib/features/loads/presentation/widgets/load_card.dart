// lib/features/loads/presentation/widgets/load_card.dart
// Yük ilanı kartı — tek bakışta tüm bilgiler + HEMEN ARA + WHATSAPP butonları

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
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ── Güzergah Satırı ─────────────────────────────────────────
            Row(
              children: [
                // Kaynak rozeti (WhatsApp / Uygulama)
                if (load.source == LoadSource.whatsapp)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                    decoration: BoxDecoration(
                      color: AppTheme.whatsappGreen.withValues(alpha: 0.2),
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: const Text(
                      'WA',
                      style: TextStyle(
                        color: AppTheme.whatsappGreen,
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                if (isNearby) ...[
                  const SizedBox(width: 4),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                    decoration: BoxDecoration(
                      color: AppTheme.nearbyBlue.withValues(alpha: 0.2),
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: const Text(
                      'YAKIN',
                      style: TextStyle(
                        color: AppTheme.nearbyBlue,
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ],
                const Spacer(),
                // İlan yaşı
                Text(
                  load.timeAgo,
                  style: const TextStyle(
                    color: AppTheme.textMuted,
                    fontSize: 12,
                  ),
                ),
              ],
            ),

            const SizedBox(height: 8),

            // Çıkış ➔ Varış (büyük, belirgin)
            Text(
              _routeText,
              style: const TextStyle(
                color: AppTheme.textLight,
                fontSize: 20,
                fontWeight: FontWeight.w900,
                letterSpacing: 0.5,
              ),
            ),

            const SizedBox(height: 6),

            // Araç / Kasa / Tonaj / Yük cinsi satırı
            Wrap(
              spacing: 8,
              runSpacing: 4,
              children: [
                if (load.vehicleType != null)
                  _InfoChip(load.vehicleTypeLabel, Icons.local_shipping),
                if (load.bodyType != null)
                  _InfoChip(load.bodyTypeLabel, Icons.inventory_2),
                if (load.tonnage != null)
                  _InfoChip(_formatTonnage(load.tonnage!), Icons.scale),
                if (load.loadType != null && load.loadType!.isNotEmpty)
                  _InfoChip(load.loadType!, Icons.category),
              ],
            ),

            if (load.pickupDate != null && load.pickupDate!.isNotEmpty) ...[
              const SizedBox(height: 6),
              Row(
                children: [
                  const Icon(Icons.event, size: 14, color: AppTheme.primaryYellow),
                  const SizedBox(width: 4),
                  Expanded(
                    child: Text(
                      'Yükleme: ${load.pickupDate}',
                      style: const TextStyle(
                        color: AppTheme.primaryYellow,
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ],

            const SizedBox(height: 6),

            // Fiyat / Ödeme
            if (load.price != null || load.paymentType != PaymentType.belirtilmemis)
              Row(
                children: [
                  if (load.price != null) ...[
                    const Icon(Icons.attach_money, color: AppTheme.primaryYellow, size: 16),
                    Text(
                      load.price!,
                      style: const TextStyle(
                        color: AppTheme.primaryYellow,
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(width: 8),
                  ],
                  if (load.paymentType == PaymentType.pesin)
                    const _InfoChip('Peşin', Icons.payments, color: AppTheme.successGreen),
                  if (load.paymentType == PaymentType.vadeli)
                    const _InfoChip('Vadeli', Icons.calendar_today),
                ],
              ),

            const SizedBox(height: 12),

            // ── İletişim Butonları ──────────────────────────────────────
            if (load.contactPhone.isNotEmpty) ...[
              Row(
                children: [
                  Expanded(
                    child: _ContactButton(
                      label: 'HEMEN ARA',
                      icon: Icons.phone,
                      color: AppTheme.successGreen,
                      onTap: () => _showPhonePicker(context, action: _call),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _ContactButton(
                      label: 'WHATSAPP',
                      icon: Icons.chat,
                      color: AppTheme.whatsappGreen,
                      onTap: () => _showPhonePicker(context, action: _whatsapp),
                    ),
                  ),
                ],
              ),
              if (load.contactPhones.length > 1) ...[
                const SizedBox(height: 6),
                Text(
                  '+${load.contactPhones.length - 1} ek numara',
                  style: const TextStyle(
                    color: AppTheme.textMuted,
                    fontSize: 11,
                    fontStyle: FontStyle.italic,
                  ),
                ),
              ],
            ] else
              Container(
                padding: const EdgeInsets.symmetric(
                    horizontal: 12, vertical: 10),
                decoration: BoxDecoration(
                  color: AppTheme.textMuted.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: AppTheme.textMuted.withValues(alpha: 0.25),
                  ),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.info_outline,
                        size: 16, color: AppTheme.textMuted),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'İletişim bilgisi ilan metninde — yukarıya bak.',
                        style: const TextStyle(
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

  // Güzergah metni — ilçe varsa parantez içinde
  String get _routeText {
    final origin = load.originDistrict != null
        ? '${load.originCity} (${load.originDistrict})'
        : load.originCity;
    final dest = load.destinationDistrict != null
        ? '${load.destinationCity} (${load.destinationDistrict})'
        : load.destinationCity;
    return '$origin  ➔  $dest';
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
    // Birden fazla numara → bottom sheet'ten seç
    final selected = await showModalBottomSheet<String>(
      context: context,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Padding(
              padding: EdgeInsets.all(12),
              child: Text(
                'Hangi numaradan iletişim?',
                style: TextStyle(
                  color: AppTheme.textLight,
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            ...phones.map(
              (p) => ListTile(
                leading: const Icon(Icons.phone,
                    color: AppTheme.successGreen),
                title: Text(p,
                    style: const TextStyle(color: AppTheme.textLight)),
                onTap: () => Navigator.pop(ctx, p),
              ),
            ),
            const SizedBox(height: 8),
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
    // 3.75 → "3.750 Kg" ; 20.0 → "20 Ton"
    if (t < 1) return '${(t * 1000).toStringAsFixed(0)} Kg';
    if (t == t.toInt().toDouble()) return '${t.toInt()} Ton';
    return '${t.toStringAsFixed(2)} Ton';
  }
}

// ── Bilgi Chip'i ──────────────────────────────────────────────────────────────

class _InfoChip extends StatelessWidget {
  final String label;
  final IconData icon;
  final Color color;

  const _InfoChip(this.label, this.icon, {this.color = AppTheme.textMuted});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 13, color: color),
        const SizedBox(width: 3),
        Text(
          label,
          style: TextStyle(color: color, fontSize: 13, fontWeight: FontWeight.w600),
        ),
      ],
    );
  }
}

// ── İletişim Butonu ───────────────────────────────────────────────────────────

class _ContactButton extends StatelessWidget {
  final String label;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;

  const _ContactButton({
    required this.label,
    required this.icon,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return ElevatedButton.icon(
      onPressed: onTap,
      icon: Icon(icon, size: 18, color: Colors.white),
      label: Text(
        label,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 14,
          fontWeight: FontWeight.w800,
        ),
      ),
      style: ElevatedButton.styleFrom(
        backgroundColor: color,
        minimumSize: const Size(0, 48),
        padding: const EdgeInsets.symmetric(horizontal: 8),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
    );
  }
}
