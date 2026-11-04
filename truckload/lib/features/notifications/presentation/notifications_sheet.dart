// lib/features/notifications/presentation/notifications_sheet.dart
// Bildirimler ve yeni düşen ilanlar modal sayfası.

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../core/models/load_model.dart';
import '../../../core/services/auth_service.dart';
import '../../../core/services/load_service.dart';
import '../../../core/theme/app_theme.dart';
import '../../loads/presentation/screens/load_detail_screen.dart';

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
    final loads = LoadService.active().all;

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
                    color: AuthService().isJobSeeking && loads.isNotEmpty
                        ? AppTheme.errorRed
                        : AppTheme.cardBackgroundAlt,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    AuthService().isJobSeeking
                        ? (loads.isNotEmpty ? '${loads.length} yeni' : '0 yeni')
                        : 'Durduruldu',
                    style: GoogleFonts.plusJakartaSans(
                      color: AuthService().isJobSeeking && loads.isNotEmpty
                          ? Colors.white
                          : AppTheme.textDim,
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

          // List or Disabled / Empty State
          Expanded(
            child: !AuthService().isJobSeeking
                ? Center(
                    child: Padding(
                      padding: const EdgeInsets.all(AppTheme.space5),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            padding: const EdgeInsets.all(AppTheme.space4),
                            decoration: const BoxDecoration(
                              color: AppTheme.cardBackgroundAlt,
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(
                              Icons.notifications_off_rounded,
                              size: 40,
                              color: AppTheme.textDim,
                            ),
                          ),
                          const SizedBox(height: AppTheme.space3),
                          Text(
                            'Bildirimler Kapalı',
                            style: GoogleFonts.outfit(
                              color: AppTheme.textLight,
                              fontSize: 18,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: AppTheme.space2),
                          Text(
                            'Sol üstteki "İş arıyorum" modu kapalı olduğu için yük bildirimleri durduruldu.\nYeni yükleri alabilmek için ana ekrandaki modu açabilirsiniz.',
                            textAlign: TextAlign.center,
                            style: GoogleFonts.plusJakartaSans(
                              color: AppTheme.textMuted,
                              fontSize: 13,
                              height: 1.45,
                            ),
                          ),
                        ],
                      ),
                    ),
                  )
                : loads.isEmpty
                    ? Center(
                        child: Padding(
                          padding: const EdgeInsets.all(AppTheme.space6),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Container(
                                width: 64,
                                height: 64,
                                decoration: BoxDecoration(
                                  color: AppTheme.cardBackgroundAlt,
                                  borderRadius: BorderRadius.circular(AppTheme.radiusXl),
                                ),
                                alignment: Alignment.center,
                                child: const Icon(
                                  Icons.notifications_none_rounded,
                                  color: AppTheme.textDim,
                                  size: 32,
                                ),
                              ),
                              const SizedBox(height: AppTheme.space3),
                              Text(
                                'Henüz Yeni İlan Yok',
                                style: GoogleFonts.outfit(
                                  color: AppTheme.textLight,
                                  fontSize: 17,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(height: AppTheme.space2),
                              Text(
                                'WhatsApp veya sisteme yeni yük ilanı düştüğünde burada anlık olarak listelenecektir.',
                                textAlign: TextAlign.center,
                                style: GoogleFonts.plusJakartaSans(
                                  color: AppTheme.textMuted,
                                  fontSize: 13,
                                  height: 1.45,
                                ),
                              ),
                            ],
                          ),
                        ),
                      )
                    : ListView.separated(
                    padding: const EdgeInsets.fromLTRB(
                      AppTheme.space4,
                      AppTheme.space4,
                      AppTheme.space4,
                      56, // Alt kısımdaki boşluk (Item 11)
                    ),
                    itemCount: loads.length,
                    separatorBuilder: (_, _) =>
                        const SizedBox(height: AppTheme.space2 + 2),
                    itemBuilder: (context, index) {
                      final load = loads[index];
                      return InkWell(
                        onTap: () {
                          Navigator.pop(context); // Modal sayfayı kapat
                          LoadDetailScreen.open(context, load); // Doğrudan ilana git (Item 1)
                        },
                        borderRadius: BorderRadius.circular(AppTheme.radiusMd),
                        child: Container(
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
                              const SizedBox(width: AppTheme.space2),
                              const Icon(
                                Icons.chevron_right_rounded,
                                color: AppTheme.textDim,
                                size: 18,
                              ),
                            ],
                          ),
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
