// lib/features/notifications/presentation/notifications_sheet.dart
// Bildirimler ve yeni düşen ilanlar modal sayfası.

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../core/models/load_model.dart';
import '../../../core/services/load_service.dart';
import '../../../core/theme/app_theme.dart';

class NotificationsSheet extends StatelessWidget {
  const NotificationsSheet({super.key});

  static Future<void> show(BuildContext context) {
    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => const NotificationsSheet(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final loads = LoadService.active().all.take(10).toList();

    return Container(
      height: MediaQuery.of(context).size.height * 0.75,
      decoration: const BoxDecoration(
        color: AppTheme.cardBackground,
        borderRadius: BorderRadius.vertical(top: Radius.circular(AppTheme.radiusXl)),
        border: Border(
          top: BorderSide(color: AppTheme.cardBorder, width: 1.5),
          left: BorderSide(color: AppTheme.cardBorder, width: 1.5),
          right: BorderSide(color: AppTheme.cardBorder, width: 1.5),
        ),
      ),
      child: Column(
        children: [
          // Drag Handle
          const SizedBox(height: AppTheme.space3),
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
          const SizedBox(height: AppTheme.space3),

          // Header
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppTheme.space5),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(AppTheme.space2),
                  decoration: BoxDecoration(
                    color: AppTheme.primaryPurpleDark.withValues(alpha: 0.3),
                    borderRadius: BorderRadius.circular(AppTheme.radiusSm),
                  ),
                  child: const Icon(
                    Icons.notifications_active_rounded,
                    color: AppTheme.primaryPurpleLight,
                    size: 20,
                  ),
                ),
                const SizedBox(width: AppTheme.space3),
                Text(
                  'Bildirimler & Yeni İlanlar',
                  style: GoogleFonts.outfit(
                    color: AppTheme.textLight,
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const Spacer(),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: AppTheme.errorRed,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    '${loads.length} yeni',
                    style: GoogleFonts.plusJakartaSans(
                      color: Colors.white,
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: AppTheme.space4),
          const Divider(color: AppTheme.divider, height: 1),

          // List
          Expanded(
            child: ListView.separated(
              padding: const EdgeInsets.symmetric(
                horizontal: AppTheme.space4,
                vertical: AppTheme.space4,
              ),
              itemCount: loads.length,
              separatorBuilder: (_, _) => const SizedBox(height: AppTheme.space2 + 2),
              itemBuilder: (context, index) {
                final load = loads[index];
                return Container(
                  padding: const EdgeInsets.all(AppTheme.space4),
                  decoration: BoxDecoration(
                    color: AppTheme.cardBackgroundAlt,
                    borderRadius: BorderRadius.circular(AppTheme.radiusMd),
                    border: Border.all(
                      color: index == 0
                          ? AppTheme.primaryPurple.withValues(alpha: 0.4)
                          : AppTheme.divider,
                      width: 1,
                    ),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        width: 36,
                        height: 36,
                        decoration: BoxDecoration(
                          color: AppTheme.cardBackground,
                          borderRadius: BorderRadius.circular(AppTheme.radiusSm),
                        ),
                        alignment: Alignment.center,
                        child: Icon(
                          load.source == LoadSource.whatsapp
                              ? Icons.chat_bubble_outline_rounded
                              : Icons.local_shipping_rounded,
                          color: load.source == LoadSource.whatsapp
                              ? AppTheme.whatsappGreen
                              : AppTheme.primaryPurpleLight,
                          size: 18,
                        ),
                      ),
                      const SizedBox(width: AppTheme.space3),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    '${load.originCity} ➔ ${load.destinationCity}',
                                    style: GoogleFonts.plusJakartaSans(
                                      color: AppTheme.textLight,
                                      fontSize: 14,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                                Text(
                                  load.timeAgo,
                                  style: GoogleFonts.plusJakartaSans(
                                    color: AppTheme.textDim,
                                    fontSize: 11,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 3),
                            Text(
                              '${load.vehicleTypeLabel} • ${load.bodyTypeLabel}${load.loadType != null ? " • ${load.loadType}" : ""}',
                              style: GoogleFonts.plusJakartaSans(
                                color: AppTheme.textMuted,
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
