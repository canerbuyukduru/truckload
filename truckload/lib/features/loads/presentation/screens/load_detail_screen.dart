// lib/features/loads/presentation/screens/load_detail_screen.dart
// İlan Detay Sayfası:
// 1. Üst Kısım: CartoDB Dark Matter (@2x Retina) koyu gece haritası + gerçek OSRM karayolu rotası
// 2. Harita Üzerinde Şeffaf "Geri" ve "Arkadaşına Gönder" butonları
// 3. Alt Kısım: Yuvarlak köşeli koyu içerik kartı (Kullanıcı referans görseli ile birebir)
// 4. Kalkış (A) ve Varış (B) dikey gösterimi
// 5. KM ve Tahmini Süre kalkış/varış container'ında
// 6. Birleşik çift sütunlu Yük & Araç kartı + Orijinal WhatsApp mesajı
// 7. Sabit alt Şimdi Ara / WhatsApp barı (telefonun altına yapışmaz)

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../../core/models/load_model.dart';
import '../../../../core/services/anti_scraping_service.dart';
import '../../../../core/services/auth_service.dart';
import '../../../../core/services/city_service.dart';
import '../../../../core/services/route_service.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/solid_button.dart';
import '../../../auth/presentation/quick_phone_auth_sheet.dart';
import '../../../subscription/presentation/subscription_paywall_sheet.dart';
import '../widgets/route_map_preview.dart';

class LoadDetailScreen extends StatefulWidget {
  final Load load;

  const LoadDetailScreen({
    super.key,
    required this.load,
  });

  /// Detay sayfasına geçiş için yardımcı metot
  static void open(BuildContext context, Load load) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => LoadDetailScreen(load: load),
      ),
    );
  }

  @override
  State<LoadDetailScreen> createState() => _LoadDetailScreenState();
}

class _LoadDetailScreenState extends State<LoadDetailScreen> {
  int _distanceKm = 0;
  int _durationMinutes = 0;

  @override
  void initState() {
    super.initState();
    _initRouteInfo();
  }

  Future<void> _initRouteInfo() async {
    final fallbackDist = CityService().calculateRoadDistanceKm(
      widget.load.originCity,
      widget.load.destinationCity,
    );
    setState(() {
      _distanceKm = fallbackDist;
      _durationMinutes = fallbackDist > 0 ? (fallbackDist / 75.0 * 60).round() : 0;
    });

    final route = await RouteService().getRoute(
      widget.load.originCity,
      widget.load.destinationCity,
    );
    if (mounted && route.distanceKm > 0) {
      setState(() {
        _distanceKm = route.distanceKm;
        _durationMinutes = route.durationMinutes;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final load = widget.load;
    final hours = _durationMinutes ~/ 60;
    final minutes = _durationMinutes % 60;

    final screenHeight = MediaQuery.of(context).size.height;
    final mapHeight = screenHeight * 0.42;

    final displayName = load.source == LoadSource.whatsapp ? 'Trukker' : 'YükBul Doğrulanmış';

    return PopScope(
      canPop: true,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        Navigator.of(context).maybePop();
      },
      child: Scaffold(
      backgroundColor: const Color(0xFF090C15),
      body: Stack(
        children: [
          // ─── 1. Üst Harita Katmanı (CartoDB Dark Matter) ────────────
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            height: mapHeight,
            child: RouteMapPreview(load: load),
          ),

          // ─── 2. Harita Üzerindeki Şeffaf Kontroller (Geri & Arkadaşına Gönder) ───
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: SafeArea(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    _HeaderPillButton(
                      icon: Icons.arrow_back_rounded,
                      label: 'Geri',
                      onTap: () => Navigator.of(context).pop(),
                    ),
                    _HeaderPillButton(
                      icon: Icons.reply_rounded, // Eğimli paylaşım oku
                      label: 'Arkadaşına Gönder',
                      onTap: () => _shareWithFriend(context),
                    ),
                  ],
                ),
              ),
            ),
          ),

          // ─── 3. Alt Detay Kartı (Kullanıcı görseli ile birebir tasarım) ───
          Positioned(
            top: mapHeight - 24,
            left: 0,
            right: 0,
            bottom: 0,
            child: Container(
              decoration: const BoxDecoration(
                color: Color(0xFF0F121E),
                borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
                boxShadow: [
                  BoxShadow(
                    color: Color(0xCC000000),
                    blurRadius: 24,
                    offset: Offset(0, -8),
                  ),
                ],
              ),
              child: Column(
                children: [
                  // Üst Çekme Çubuğu (Drag Handle)
                  Container(
                    margin: const EdgeInsets.only(top: 10, bottom: 8),
                    width: 44,
                    height: 4.5,
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.22),
                      borderRadius: BorderRadius.circular(3),
                    ),
                  ),

                  // Kaydırılabilir İçerik
                  Expanded(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.fromLTRB(20, 6, 20, 24),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // ─── Başlık Satırı: "Trukker ✓" & "Hata Bildir" ─────
                          Row(
                            children: [
                              Text(
                                displayName,
                                style: GoogleFonts.outfit(
                                  color: Colors.white,
                                  fontSize: 22,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              const SizedBox(width: 8),
                              const Icon(
                                Icons.check_circle_rounded,
                                size: 20,
                                color: Color(0xFF10B981), // Yeşil Onay Rozeti
                              ),
                              const Spacer(),
                              // Hata Bildir Butonu (Görseldeki bordo/pembe buton)
                              _ReportErrorButton(
                                onTap: () {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(
                                      content: Text('Bildiriminiz alındı, inceleniyor.'),
                                      duration: Duration(seconds: 2),
                                    ),
                                  );
                                },
                              ),
                            ],
                          ),

                          const SizedBox(height: 18),

                          // ─── Kalkış (A) ve Varış (B) Dikey Rota Gösterimi ───
                          _VerticalRouteView(load: load),

                          const SizedBox(height: 14),

                          // ─── ACİL Rozeti ve KM / Süre (Container İçinde) ───
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              if (load.isUrgent) ...[
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFF2F1420),
                                    borderRadius: BorderRadius.circular(AppTheme.radiusSm),
                                    border: Border.all(
                                      color: const Color(0xFFEF4444).withValues(alpha: 0.45),
                                      width: 1,
                                    ),
                                  ),
                                  child: Text(
                                    'ACİL',
                                    style: GoogleFonts.plusJakartaSans(
                                      color: const Color(0xFFF87171),
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w800,
                                      letterSpacing: 0.5,
                                    ),
                                  ),
                                ),
                              ],

                              // KM & Tahmini Süre Rozeti (Görseldeki koyu lacivert pill)
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
                                decoration: BoxDecoration(
                                  color: const Color(0xFF191B33),
                                  borderRadius: BorderRadius.circular(AppTheme.radiusXl),
                                  border: Border.all(
                                    color: const Color(0xFF2C3258),
                                    width: 1,
                                  ),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    const Icon(
                                      Icons.near_me_rounded,
                                      size: 14,
                                      color: Color(0xFFA5B4FC),
                                    ),
                                    const SizedBox(width: 6),
                                    Text(
                                      _distanceKm > 0 ? '$_distanceKm KM' : 'Hesaplanıyor...',
                                      style: GoogleFonts.outfit(
                                        color: Colors.white,
                                        fontSize: 13.5,
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                    if (hours > 0 || minutes > 0) ...[
                                      Text(
                                        '  •  ~$hours sa${minutes > 0 ? " $minutes dk" : ""}',
                                        style: GoogleFonts.plusJakartaSans(
                                          color: Colors.white.withValues(alpha: 0.75),
                                          fontSize: 12,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ],
                                  ],
                                ),
                              ),
                            ],
                          ),

                          const SizedBox(height: 20),

                          // ─── 2'li Yük & Araç Grid Kartı (Görseldeki tek parça kutu) ───
                          _SpecCard(load: load),

                          // Fiyat & Ödeme (varsa)
                          if (load.price != null && load.price!.isNotEmpty) ...[
                            const SizedBox(height: 12),
                            Container(
                              width: double.infinity,
                              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                              decoration: BoxDecoration(
                                color: const Color(0xFF141928),
                                borderRadius: BorderRadius.circular(AppTheme.radiusMd),
                                border: Border.all(color: const Color(0xFF26304D), width: 1),
                              ),
                              child: Row(
                                children: [
                                  const Icon(Icons.payments_rounded, size: 18, color: AppTheme.successGreen),
                                  const SizedBox(width: 8),
                                  Text(
                                    '${load.price}  •  ${_paymentLabel(load.paymentType)}',
                                    style: GoogleFonts.plusJakartaSans(
                                      color: Colors.white,
                                      fontSize: 13.5,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],

                          // ─── Orijinal WhatsApp Mesajı ──────────────────────
                          if (load.originalRawText.isNotEmpty) ...[
                            const SizedBox(height: 16),
                            _OriginalMessageBox(load: load),
                          ],

                          const SizedBox(height: 18),

                          // ─── Yasal Uyarı / Sorumluluk Reddi (Disclaimer) ──
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Icon(
                                Icons.info_outline_rounded,
                                size: 15,
                                color: Colors.white.withValues(alpha: 0.45),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  'YükBul, taşıyıcı ile yük veren arasında yalnızca aracılık eder; bu taşımanın gerçekleşmesini garanti etmez ve nakliyenin sorumlusu değildir.',
                                  style: GoogleFonts.plusJakartaSans(
                                    color: Colors.white.withValues(alpha: 0.45),
                                    fontSize: 11,
                                    height: 1.45,
                                  ),
                                ),
                              ),
                            ],
                          ),

                          const SizedBox(height: 12),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),

      // ─── Sabit Alt Arama ve İletişim Barı (Telefonun Altına Yapışmaz) ───
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: const Color(0xFF0F121E),
          border: Border(
            top: BorderSide(color: Colors.white.withValues(alpha: 0.08), width: 1.2),
          ),
          boxShadow: const [
            BoxShadow(
              color: Color(0x66000000),
              blurRadius: 16,
              offset: Offset(0, -4),
            ),
          ],
        ),
        padding: EdgeInsets.fromLTRB(
          16,
          12,
          16,
          16 + MediaQuery.of(context).padding.bottom,
        ),
        child: Row(
          children: [
            Expanded(
              flex: 1,
              child: SolidButton(
                onTap: () => _handleCall(context),
                icon: Icons.phone_in_talk_rounded,
                label: load.allPhones.length > 1
                    ? 'Ara (${load.allPhones.length})'
                    : 'Şimdi Ara',
                background: AppTheme.primaryYellow,
                foreground: AppTheme.primaryBlack,
                height: 52,
                borderRadius: AppTheme.radiusXl,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              flex: 1,
              child: SolidButton(
                onTap: () => _handleWhatsApp(context),
                icon: Icons.chat_rounded,
                label: 'WhatsApp',
                background: AppTheme.whatsappGreen,
                foreground: Colors.white,
                height: 52,
                borderRadius: AppTheme.radiusXl,
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

  /// Arkadaşına Gönder (Share) Mantığı
  void _shareWithFriend(BuildContext context) {
    final phone = widget.load.allPhones.isNotEmpty ? widget.load.allPhones.first : widget.load.contactPhone;
    final shareText = '''
🚛 *YükBul İlan Fırsatı*
📍 *Güzergah:* ${widget.load.originCity} ➔ ${widget.load.destinationCity}
🚚 *Araç:* ${widget.load.vehicleTypeLabel} • ${widget.load.bodyTypeLabel}
📦 *Tonaj:* ${widget.load.tonnage != null ? "${widget.load.tonnage} Ton" : "Belirtilmedi"} ${widget.load.loadType != null ? "(${widget.load.loadType})" : ""}
💰 *Fiyat:* ${widget.load.price ?? "Görüşülecek"} (${_paymentLabel(widget.load.paymentType)})
📅 *Tarih:* ${widget.load.pickupDate ?? "Hemen"}
📞 *İletişim:* $phone

📝 *Orijinal Mesaj:*
"${widget.load.originalRawText}"

📲 YükBul uygulamasından paylaşıldı.
'''.trim();

    SharePlus.instance.share(
      ShareParams(
        text: shareText,
        subject: 'Yük İlanı: ${widget.load.originCity} ➔ ${widget.load.destinationCity}',
      ),
    );
  }

  Future<bool> _verifyProQuota(BuildContext context) async {
    final auth = AuthService();
    if (!auth.canViewContact()) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Günlük 3 ücretsiz arama hakkınız doldu. Sınırsız aramak için YükBul PRO\'ya geçin.'),
          duration: Duration(seconds: 3),
        ),
      );
      await SubscriptionPaywallSheet.show(context);
      return false;
    }
    await auth.recordContactView();
    return true;
  }

  Future<void> _handleCall(BuildContext context) async {
    // ─── Misafir Modu Kontrolü: Yük verenle iletişim için tek seferlik telefon doğrulaması ───
    if (!AuthService().isLoggedIn) {
      final loggedIn = await QuickPhoneAuthSheet.show(
        context,
        title: 'Yük Sahibini Aramak İçin',
        reason: 'Yük verenle doğrudan ve güvenli iletişim kurabilmek için lütfen telefon numaranızı girin.',
        actionLabel: 'Onayla ve Hemen Ara',
      );
      if (!loggedIn || !context.mounted) return;
    }

    if (!await _verifyProQuota(context)) return;
    if (!context.mounted) return;

    final phones = widget.load.allPhones;
    if (phones.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Bu ilanda telefon numarası bulunamadı.')),
      );
      return;
    }

    if (phones.length == 1) {
      _dialPhone(context, phones.first);
      return;
    }

    _showPhoneSelectorSheet(context, phones, (phone) => _dialPhone(context, phone));
  }

  Future<void> _handleWhatsApp(BuildContext context) async {
    // ─── Misafir Modu Kontrolü: Yük verenle iletişim için tek seferlik telefon doğrulaması ───
    if (!AuthService().isLoggedIn) {
      final loggedIn = await QuickPhoneAuthSheet.show(
        context,
        title: 'Yük Sahibine Yazmak İçin',
        reason: 'Yük verenle WhatsApp üzerinden iletişim kurabilmek için lütfen telefon numaranızı girin.',
        actionLabel: 'Onayla ve WhatsApp Aç',
      );
      if (!loggedIn || !context.mounted) return;
    }

    if (!await _verifyProQuota(context)) return;
    if (!context.mounted) return;

    final phones = widget.load.allPhones;
    if (phones.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Bu ilanda telefon numarası bulunamadı.')),
      );
      return;
    }

    if (phones.length == 1) {
      _openWhatsApp(context, phones.first);
      return;
    }

    _showPhoneSelectorSheet(context, phones, (phone) => _openWhatsApp(context, phone));
  }

  Future<void> _dialPhone(BuildContext context, String phone) async {
    await AntiScrapingService().recordReveal(phone);
    final digits = phone.replaceAll(RegExp(r'\D'), '');
    if (digits.isEmpty) return;
    final uri = Uri.parse('tel:$digits');
    try {
      if (await canLaunchUrl(uri)) {
        await launchUrl(uri);
      }
    } catch (_) {}
  }

  Future<void> _openWhatsApp(BuildContext context, String phone) async {
    await AntiScrapingService().recordReveal(phone);
    final digits = phone.replaceAll(RegExp(r'\D'), '');
    final formatted = digits.startsWith('90') ? digits : '90$digits';
    final message = Uri.encodeComponent(
      'Merhaba, ${widget.load.originCity} - ${widget.load.destinationCity} yük ilanınız için yazıyorum.',
    );
    final uri = Uri.parse('https://wa.me/$formatted?text=$message');
    try {
      if (await canLaunchUrl(uri)) {
        await launchUrl(uri, mode: LaunchMode.externalApplication);
      }
    } catch (_) {}
  }

  void _showPhoneSelectorSheet(
    BuildContext context,
    List<String> phones,
    void Function(String phone) onSelected,
  ) {
    showModalBottomSheet<void>(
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
                  padding: const EdgeInsets.fromLTRB(AppTheme.space5, AppTheme.space4, AppTheme.space5, AppTheme.space2),
                  child: Row(
                    children: [
                      Container(
                        width: 38,
                        height: 38,
                        decoration: BoxDecoration(
                          color: AppTheme.primaryYellow.withValues(alpha: 0.15),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(Icons.contact_phone_rounded, color: AppTheme.primaryYellow, size: 20),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'İletişim Numarası Seçin',
                              style: GoogleFonts.outfit(
                                color: AppTheme.textLight,
                                fontSize: 16,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            Text(
                              'Bu ilanda birden fazla numara tespit edildi (${phones.length} numara)',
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
                ...phones.asMap().entries.map((entry) {
                  final idx = entry.key + 1;
                  final phone = entry.value;
                  final masked = AntiScrapingService().maskPhoneNumber(phone);
                  return ListTile(
                    contentPadding: const EdgeInsets.symmetric(horizontal: AppTheme.space5, vertical: 3),
                    leading: Container(
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(
                        color: AppTheme.primaryYellow.withValues(alpha: 0.12),
                        shape: BoxShape.circle,
                        border: Border.all(color: AppTheme.primaryYellow.withValues(alpha: 0.35)),
                      ),
                      child: Center(
                        child: Text(
                          '$idx',
                          style: GoogleFonts.outfit(
                            color: AppTheme.primaryYellow,
                            fontWeight: FontWeight.w800,
                            fontSize: 14,
                          ),
                        ),
                      ),
                    ),
                    title: Text(
                      masked,
                      style: GoogleFonts.plusJakartaSans(
                        color: AppTheme.textLight,
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    trailing: const Icon(Icons.arrow_forward_ios_rounded, size: 14, color: AppTheme.textDim),
                    onTap: () {
                      Navigator.of(ctx).pop();
                      onSelected(phone);
                    },
                  );
                }),
                // 5. numara veya son numara için ferah alt boşluk (gap)
                SizedBox(height: 36 + MediaQuery.of(ctx).padding.bottom),
              ],
            ),
          ),
        ),
      ),
    );
  }

  static String _paymentLabel(PaymentType paymentType) {
    switch (paymentType) {
      case PaymentType.pesin:
        return 'Peşin';
      case PaymentType.vadeli:
        return 'Vadeli';
      case PaymentType.belirtilmemis:
        return 'Belirtilmedi';
    }
  }
}

// ─── Harita Üzerindeki Şeffaf Başlık Butonu ──────────────────────────────────
class _HeaderPillButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  const _HeaderPillButton({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(24),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: const Color(0xFF0F172A).withValues(alpha: 0.72),
          borderRadius: BorderRadius.circular(24),
          border: Border.all(
            color: Colors.white.withValues(alpha: 0.15),
            width: 1,
          ),
          boxShadow: const [
            BoxShadow(
              color: Color(0x66000000),
              blurRadius: 10,
              offset: Offset(0, 3),
            ),
          ],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 16, color: Colors.white),
            const SizedBox(width: 6),
            Text(
              label,
              style: GoogleFonts.plusJakartaSans(
                color: Colors.white,
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ─── Dikey Rota Akışı (🟢 A Adana | 🟣 B Denizli) ──────────────────────────────
class _VerticalRouteView extends StatelessWidget {
  final Load load;

  const _VerticalRouteView({required this.load});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Kalkış Noktası (A)
        Row(
          children: [
            Container(
              width: 24,
              height: 24,
              decoration: const BoxDecoration(
                color: Color(0xFF22C55E), // Canlı Yeşil
                shape: BoxShape.circle,
              ),
              child: const Center(
                child: Text(
                  'A',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Text(
              load.originCity,
              style: GoogleFonts.outfit(
                color: Colors.white,
                fontSize: 22,
                fontWeight: FontWeight.w800,
              ),
            ),
            if (load.originDistrict != null && load.originDistrict!.isNotEmpty) ...[
              const SizedBox(width: 6),
              Text(
                '(${load.originDistrict})',
                style: GoogleFonts.plusJakartaSans(
                  color: Colors.white.withValues(alpha: 0.5),
                  fontSize: 13,
                ),
              ),
            ],
          ],
        ),

        // Bağlantı Çizgisi
        Container(
          margin: const EdgeInsets.only(left: 11, top: 4, bottom: 4),
          width: 2,
          height: 16,
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.22),
            borderRadius: BorderRadius.circular(1),
          ),
        ),

        // Varış Noktası (B)
        Row(
          children: [
            Container(
              width: 24,
              height: 24,
              decoration: const BoxDecoration(
                color: Color(0xFF8B5CF6), // Canlı Mor
                shape: BoxShape.circle,
              ),
              child: const Center(
                child: Text(
                  'B',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Text(
              load.destinationCity,
              style: GoogleFonts.outfit(
                color: Colors.white,
                fontSize: 22,
                fontWeight: FontWeight.w800,
              ),
            ),
            if (load.destinationDistrict != null && load.destinationDistrict!.isNotEmpty) ...[
              const SizedBox(width: 6),
              Text(
                '(${load.destinationDistrict})',
                style: GoogleFonts.plusJakartaSans(
                  color: Colors.white.withValues(alpha: 0.5),
                  fontSize: 13,
                ),
              ),
            ],
          ],
        ),
      ],
    );
  }
}

// ─── Hata Bildir Butonu (Bordo/Kırmızı Görseldeki ile birebir) ─────────────────
class _ReportErrorButton extends StatelessWidget {
  final VoidCallback onTap;

  const _ReportErrorButton({required this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppTheme.radiusSm),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: const Color(0xFF281521),
          borderRadius: BorderRadius.circular(AppTheme.radiusSm),
          border: Border.all(
            color: const Color(0xFF4C1D38),
            width: 1,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.outlined_flag_rounded,
              size: 14,
              color: Color(0xFFF87171),
            ),
            const SizedBox(width: 5),
            Text(
              'Hata Bildir',
              style: GoogleFonts.plusJakartaSans(
                color: const Color(0xFFF87171),
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ─── 2'li Yük & Araç Grid Kartı (Tek Parça Kutu + Dikey Çizgi) ───────────────
class _SpecCard extends StatelessWidget {
  final Load load;

  const _SpecCard({required this.load});

  @override
  Widget build(BuildContext context) {
    final loadValue = load.tonnage != null
        ? '${load.tonnage} ton'
        : (load.loadType ?? 'Belirtilmedi');
    final vehicleValue = load.vehicleTypeLabel;

    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFF161B2E),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: const Color(0xFF252D48),
          width: 1,
        ),
      ),
      child: IntrinsicHeight(
        child: Row(
          children: [
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 18, horizontal: 12),
                child: Column(
                  children: [
                    const Icon(Icons.inventory_2_rounded, size: 26, color: Colors.white),
                    const SizedBox(height: 8),
                    Text(
                      loadValue,
                      style: GoogleFonts.plusJakartaSans(
                        color: Colors.white,
                        fontSize: 15.5,
                        fontWeight: FontWeight.w700,
                      ),
                      textAlign: TextAlign.center,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Yük',
                      style: GoogleFonts.plusJakartaSans(
                        color: Colors.white.withValues(alpha: 0.5),
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Container(
              width: 1,
              margin: const EdgeInsets.symmetric(vertical: 14),
              color: const Color(0xFF252D48),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 18, horizontal: 12),
                child: Column(
                  children: [
                    const Icon(Icons.local_shipping_rounded, size: 26, color: Colors.white),
                    const SizedBox(height: 8),
                    Text(
                      vehicleValue,
                      style: GoogleFonts.plusJakartaSans(
                        color: Colors.white,
                        fontSize: 15.5,
                        fontWeight: FontWeight.w700,
                      ),
                      textAlign: TextAlign.center,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Araç',
                      style: GoogleFonts.plusJakartaSans(
                        color: Colors.white.withValues(alpha: 0.5),
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ─── Orijinal WhatsApp Mesaj Kutusu ──────────────────────────────────────────
class _OriginalMessageBox extends StatelessWidget {
  final Load load;

  const _OriginalMessageBox({required this.load});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppTheme.space4),
      decoration: BoxDecoration(
        color: const Color(0xFF0C1914),
        borderRadius: BorderRadius.circular(AppTheme.radiusMd),
        border: Border.all(
          color: AppTheme.whatsappGreen.withValues(alpha: 0.4),
          width: 1.2,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.chat_rounded,
                size: 15,
                color: AppTheme.whatsappGreen,
              ),
              const SizedBox(width: 8),
              Text(
                'Orijinal WhatsApp Mesajı',
                style: GoogleFonts.plusJakartaSans(
                  color: AppTheme.whatsappGreen,
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const Spacer(),
              InkWell(
                onTap: () {
                  Clipboard.setData(ClipboardData(text: load.originalRawText));
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Orijinal mesaj panoya kopyalandı!'),
                      duration: Duration(seconds: 2),
                    ),
                  );
                },
                child: Padding(
                  padding: const EdgeInsets.all(4),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.copy_rounded, size: 14, color: AppTheme.whatsappGreen),
                      const SizedBox(width: 4),
                      Text(
                        'Kopyala',
                        style: GoogleFonts.plusJakartaSans(
                          color: AppTheme.whatsappGreen,
                          fontSize: 11.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          SelectableText(
            load.originalRawText,
            style: GoogleFonts.plusJakartaSans(
              color: Colors.white.withValues(alpha: 0.9),
              fontSize: 13,
              height: 1.45,
            ),
          ),
        ],
      ),
    );
  }
}
