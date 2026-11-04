// lib/features/loads/presentation/screens/shipper_home_screen.dart
// Yük Veren Ana Ekranı — Image 3 referansı ile birebir mor/siyah tasarım.
// 4 Metrik Kartı: Aktif, Toplam, Tamamlanan, İptal;
// "+ Yeni İlan Oluştur" butonu, sekme geçişleri ve ilan paylaşma formu.

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:speech_to_text/speech_to_text.dart';
import '../../../../core/models/city_model.dart';
import '../../../../core/models/load_model.dart';
import '../../../../core/services/auth_service.dart';
import '../../../../core/services/city_service.dart';
import '../../../../core/services/load_service.dart';
import '../../../../core/services/user_service.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../auth/presentation/role_selection_screen.dart';
import '../../../notifications/presentation/notifications_sheet.dart';
import '../widgets/city_search_dropdown.dart';
import '../widgets/load_card.dart';

class ShipperHomeScreen extends StatefulWidget {
  const ShipperHomeScreen({super.key});

  @override
  State<ShipperHomeScreen> createState() => _ShipperHomeScreenState();
}

class _ShipperHomeScreenState extends State<ShipperHomeScreen>
    with SingleTickerProviderStateMixin {
  final LoadService _loads = LoadService.active();
  final AuthService _auth = AuthService();

  late TabController _tabController;
  List<Load> _myLoads = [];

  // Metrik Sayaçları
  int _activeCount = 0;
  int _totalCount = 0;
  int _completedCount = 0;
  int _cancelledCount = 0;
  DateTime? _lastBackPressTime;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    _tabController.addListener(() {
      if (mounted) setState(() {});
    });
    _refresh();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _refresh() async {
    final phone = _auth.currentPhoneNumber;
    final all = _loads.all;

    // Yük verenin telefonuna ait ilanlar (veya en son eklenenler)
    final userLoads = all.where((l) {
      if (phone.isEmpty) return true;
      final p1 = phone.replaceAll(RegExp(r'\D'), '');
      final p2 = l.contactPhone.replaceAll(RegExp(r'\D'), '');
      return p1.contains(p2) || p2.contains(p1) || l.source == LoadSource.app;
    }).toList();

    setState(() {
      _myLoads = userLoads;
      _activeCount = userLoads.where((l) => l.isActive).length;
      _totalCount = userLoads.length;
      _completedCount = 0;
      _cancelledCount = 0;
    });
  }

  Future<void> _openPostSheet() async {
    final result = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => const _PostLoadSheet(),
    );
    if (result == true) {
      _refresh();
    }
  }

  Future<void> _openVoicePostSheet() async {
    final result = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _AiVoicePostLoadSheet(
        onSwitchToManual: () {
          Navigator.pop(context);
          _openPostSheet();
        },
      ),
    );
    if (result == true) {
      _refresh();
    }
  }

  Future<void> _logout() async {
    await _auth.logout();
    await UserService().resetRole();
    if (!mounted) return;
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (_) => const RoleSelectionScreen()),
      (route) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (didPop) return;
        final now = DateTime.now();
        if (_lastBackPressTime == null ||
            now.difference(_lastBackPressTime!) > const Duration(seconds: 2)) {
          _lastBackPressTime = now;
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: const Text('Çıkmak için tekrar geri basın'),
              duration: const Duration(seconds: 2),
              behavior: SnackBarBehavior.floating,
              backgroundColor: AppTheme.cardBackgroundAlt,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(AppTheme.radiusMd),
              ),
            ),
          );
          return;
        }
        SystemNavigator.pop();
      },
      child: Scaffold(
        backgroundColor: AppTheme.bgSurface,
        body: Container(
          decoration: const BoxDecoration(
            gradient: AppTheme.bgGradient,
          ),
          child: SafeArea(
            child: RefreshIndicator(
              color: AppTheme.primaryPurpleLight,
              backgroundColor: AppTheme.cardBackground,
              onRefresh: _refresh,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(
                  AppTheme.space5,
                  AppTheme.space3,
                  AppTheme.space5,
                  100,
                ),
                children: [
                // ─── Üst Bar (Navbar): "Merhaba!" + Bildirimler + Çıkış ───
                _buildTopBar(),

                const SizedBox(height: AppTheme.space5),

                // ─── 4 Metrik Kartı (Image 3 referansı: 2x2 Grid) ──────────
                _buildMetricsGrid(),

                const SizedBox(height: AppTheme.space5),

                // ─── "+ Yeni İlan Oluştur" Büyük Mor Pill Butonu ──────────
                Container(
                  height: 52,
                  decoration: BoxDecoration(
                    gradient: AppTheme.primaryGradient,
                    borderRadius: BorderRadius.circular(AppTheme.radiusXl),
                    boxShadow: [
                      BoxShadow(
                        color: AppTheme.primaryPurple.withValues(alpha: 0.35),
                        blurRadius: 16,
                        offset: const Offset(0, 6),
                      ),
                    ],
                  ),
                  child: ElevatedButton.icon(
                    onPressed: _openPostSheet,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.transparent,
                      shadowColor: Colors.transparent,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(AppTheme.radiusXl),
                      ),
                    ),
                    icon: const Icon(Icons.add_rounded, color: Colors.white, size: 22),
                    label: Text(
                      'Yeni İlan Oluştur',
                      style: GoogleFonts.plusJakartaSans(
                        color: Colors.white,
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),

                const SizedBox(height: AppTheme.space6),

                // ─── "İlanlarım" Başlığı ve Sekmeler (Aktif, Tamamlanan, İptal)
                Text(
                  'İlanlarım',
                  style: GoogleFonts.outfit(
                    color: AppTheme.textLight,
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                  ),
                ),

                const SizedBox(height: AppTheme.space3),

                // Tab Bar
                Container(
                  decoration: const BoxDecoration(
                    border: Border(
                      bottom: BorderSide(color: AppTheme.divider, width: 1.5),
                    ),
                  ),
                  child: TabBar(
                    controller: _tabController,
                    indicatorColor: AppTheme.primaryPurpleLight,
                    indicatorWeight: 2.5,
                    labelColor: Colors.white,
                    unselectedLabelColor: AppTheme.textDim,
                    labelStyle: GoogleFonts.plusJakartaSans(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                    ),
                    unselectedLabelStyle: GoogleFonts.plusJakartaSans(
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                    ),
                    tabs: const [
                      Tab(text: 'Aktif'),
                      Tab(text: 'Tamamlanan'),
                      Tab(text: 'İptal'),
                    ],
                  ),
                ),

                const SizedBox(height: AppTheme.space3),

                // Yasal Bilgilendirme Notu (Image 3 referansı)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppTheme.space3,
                    vertical: AppTheme.space2,
                  ),
                  decoration: BoxDecoration(
                    color: AppTheme.cardBackgroundAlt.withValues(alpha: 0.5),
                    borderRadius: BorderRadius.circular(AppTheme.radiusSm),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(
                        Icons.info_outline_rounded,
                        color: AppTheme.textDim,
                        size: 14,
                      ),
                      const SizedBox(width: AppTheme.space2),
                      Expanded(
                        child: Text(
                          'YükBul, taşıyıcı ile yük veren arasında yalnızca aracılık eder; bu taşımanın gerçekleşmesini garanti etmez ve nakliyenin sorumlusu değildir.',
                          style: GoogleFonts.plusJakartaSans(
                            color: AppTheme.textDim,
                            fontSize: 11,
                            height: 1.4,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: AppTheme.space5),

                // ─── İlan Listesi veya Boş Durum ──────────────────────────
                if (_tabController.index == 0) ...[
                  if (_myLoads.isEmpty)
                    _buildEmptyState()
                  else
                    ..._myLoads.map((l) => LoadCard(load: l)),
                ] else ...[
                  _buildEmptyState(),
                ],
              ],
            ),
          ),
        ),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: _openVoicePostSheet,
        backgroundColor: AppTheme.primaryPurple,
        elevation: 6,
        child: const Icon(
          Icons.tips_and_updates_rounded,
          color: Colors.white,
          size: 24,
        ),
      ),
    ),
  );
  }

  Widget _buildTopBar() {
    return Row(
      children: [
        Text(
          'Merhaba!',
          style: GoogleFonts.outfit(
            color: AppTheme.textLight,
            fontSize: 22,
            fontWeight: FontWeight.w800,
          ),
        ),
        const Spacer(),

        // Bildirim Butonu
        InkWell(
          onTap: () => NotificationsSheet.show(context),
          borderRadius: BorderRadius.circular(AppTheme.radiusXl),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            decoration: BoxDecoration(
              color: AppTheme.cardBackground,
              borderRadius: BorderRadius.circular(AppTheme.radiusXl),
              border: Border.all(color: AppTheme.divider, width: 1),
            ),
            child: Stack(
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
                    padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
                    decoration: BoxDecoration(
                      color: AppTheme.errorRed,
                      borderRadius: BorderRadius.circular(8),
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
          ),
        ),

        const SizedBox(width: AppTheme.space2 + 2),

        // Çıkış Butonu
        InkWell(
          onTap: _logout,
          borderRadius: BorderRadius.circular(AppTheme.radiusXl),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: AppTheme.cardBackground,
              borderRadius: BorderRadius.circular(AppTheme.radiusXl),
              border: Border.all(color: AppTheme.divider, width: 1),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.logout_rounded, color: AppTheme.textLight, size: 16),
                const SizedBox(width: 4),
                Text(
                  'Çıkış',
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
    );
  }

  Widget _buildMetricsGrid() {
    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: _MetricCard(
                count: _activeCount,
                label: 'Aktif',
                icon: Icons.inventory_2_rounded,
                iconColor: AppTheme.primaryPurpleLight,
              ),
            ),
            const SizedBox(width: AppTheme.space3),
            Expanded(
              child: _MetricCard(
                count: _totalCount,
                label: 'Toplam',
                icon: Icons.all_inbox_rounded,
                iconColor: AppTheme.primaryPurpleLight,
              ),
            ),
          ],
        ),
        const SizedBox(height: AppTheme.space3),
        Row(
          children: [
            Expanded(
              child: _MetricCard(
                count: _completedCount,
                label: 'Tamamlanan',
                icon: Icons.check_circle_rounded,
                iconColor: AppTheme.successGreen,
              ),
            ),
            const SizedBox(width: AppTheme.space3),
            Expanded(
              child: _MetricCard(
                count: _cancelledCount,
                label: 'İptal',
                icon: Icons.cancel_rounded,
                iconColor: AppTheme.errorRed,
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildEmptyState() {
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppTheme.space6,
        vertical: AppTheme.space8,
      ),
      child: Column(
        children: [
          Container(
            width: 76,
            height: 76,
            decoration: BoxDecoration(
              color: AppTheme.cardBackgroundAlt,
              borderRadius: BorderRadius.circular(AppTheme.radiusXl),
            ),
            alignment: Alignment.center,
            child: const Icon(
              Icons.archive_outlined,
              color: AppTheme.textDim,
              size: 40,
            ),
          ),
          const SizedBox(height: AppTheme.space4),
          Text(
            'Henüz ilan yok',
            style: GoogleFonts.outfit(
              color: AppTheme.textLight,
              fontSize: 18,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: AppTheme.space2),
          Text(
            'İlk ilanınızı yukarıdan oluşturun.',
            style: GoogleFonts.plusJakartaSans(
              color: AppTheme.textMuted,
              fontSize: 13,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}

class _MetricCard extends StatelessWidget {
  final int count;
  final String label;
  final IconData icon;
  final Color iconColor;

  const _MetricCard({
    required this.count,
    required this.label,
    required this.icon,
    required this.iconColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppTheme.space4),
      decoration: BoxDecoration(
        color: AppTheme.cardBackground,
        borderRadius: BorderRadius.circular(AppTheme.radiusLg),
        border: Border.all(color: AppTheme.cardBorder, width: 1.2),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '$count',
                style: GoogleFonts.outfit(
                  color: AppTheme.textLight,
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                label,
                style: GoogleFonts.plusJakartaSans(
                  color: AppTheme.textMuted,
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
          const Spacer(),
          Icon(icon, color: iconColor, size: 24),
        ],
      ),
    );
  }
}

// ─── İlan Paylaşma Formu (Modal Sheet) ────────────────────────────────────────

class _PostLoadSheet extends StatefulWidget {
  const _PostLoadSheet();

  @override
  State<_PostLoadSheet> createState() => _PostLoadSheetState();
}

class _PostLoadSheetState extends State<_PostLoadSheet> {
  final _formKey = GlobalKey<FormState>();
  final _cities = CityService();
  final _priceCtrl = TextEditingController();
  final _tonCtrl = TextEditingController();
  final _descCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();

  City? _origin;
  City? _destination;
  VehicleType _vehicle = VehicleType.tir;
  BodyType _body = BodyType.tenteli;
  final PaymentType _payment = PaymentType.pesin;
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _phoneCtrl.text = AuthService().currentPhoneNumber;
  }

  @override
  void dispose() {
    _priceCtrl.dispose();
    _tonCtrl.dispose();
    _descCtrl.dispose();
    _phoneCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    if (_origin == null || _destination == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Lütfen çıkış ve varış illerini seçin.'),
          backgroundColor: AppTheme.errorRed,
        ),
      );
      return;
    }

    setState(() => _isLoading = true);

    await LoadService.active().addLoad(
      originCity: _origin!.name,
      destinationCity: _destination!.name,
      vehicleType: _vehicle,
      bodyType: _body,
      tonnage: double.tryParse(_tonCtrl.text.replaceAll(',', '.')),
      price: _priceCtrl.text.trim().isEmpty ? null : _priceCtrl.text.trim(),
      paymentType: _payment,
      contactPhone: _phoneCtrl.text.trim(),
      rawText: _descCtrl.text.trim().isEmpty ? null : _descCtrl.text.trim(),
    );

    if (!mounted) return;
    setState(() => _isLoading = false);

    Navigator.pop(context, true);
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('✅ İlanınız başarıyla yayınlandı!'),
        backgroundColor: AppTheme.primaryPurpleDark,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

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
      padding: EdgeInsets.fromLTRB(
        AppTheme.space5,
        AppTheme.space3,
        AppTheme.space5,
        bottomInset + AppTheme.space5,
      ),
      child: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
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
                'Yeni Yük İlanı Oluştur',
                style: GoogleFonts.outfit(
                  color: AppTheme.textLight,
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: AppTheme.space5),

              // Çıkış İli
              CitySearchDropdown(
                label: 'Nereden? (Çıkış İli)',
                icon: Icons.location_on_rounded,
                selectedCity: _origin,
                cities: _cities.allCities,
                onChanged: (c) => setState(() => _origin = c),
              ),
              const SizedBox(height: AppTheme.space3),

              // Varış İli
              CitySearchDropdown(
                label: 'Nereye? (Varış İli)',
                icon: Icons.flag_rounded,
                selectedCity: _destination,
                cities: _cities.allCities,
                onChanged: (c) => setState(() => _destination = c),
              ),
              const SizedBox(height: AppTheme.space4),

              // Araç Tipi Seçimi (İstenen 8 araç)
              DropdownButtonFormField<VehicleType>(
                initialValue: _vehicle,
                dropdownColor: AppTheme.cardBackgroundAlt,
                style: GoogleFonts.plusJakartaSans(color: AppTheme.textLight, fontSize: 15),
                decoration: InputDecoration(
                  labelText: 'Araç Tipi',
                  filled: true,
                  fillColor: AppTheme.cardBackgroundAlt,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(AppTheme.radiusMd),
                    borderSide: const BorderSide(color: AppTheme.divider),
                  ),
                ),
                items: const [
                  DropdownMenuItem(value: VehicleType.tir, child: Text('Tır')),
                  DropdownMenuItem(value: VehicleType.kamyon, child: Text('Kamyon')),
                  DropdownMenuItem(value: VehicleType.kamyonet, child: Text('Kamyonet')),
                  DropdownMenuItem(value: VehicleType.kirkayak, child: Text('Kırkayak')),
                  DropdownMenuItem(value: VehicleType.minivan, child: Text('Minivan')),
                  DropdownMenuItem(value: VehicleType.panelvan, child: Text('Panelvan')),
                  DropdownMenuItem(value: VehicleType.frigo, child: Text('Frigo')),
                  DropdownMenuItem(value: VehicleType.cekici, child: Text('Çekici')),
                ],
                onChanged: (v) => setState(() => _vehicle = v ?? VehicleType.tir),
              ),
              const SizedBox(height: AppTheme.space3),

              // Kasa Tipi
              DropdownButtonFormField<BodyType>(
                initialValue: _body,
                dropdownColor: AppTheme.cardBackgroundAlt,
                style: GoogleFonts.plusJakartaSans(color: AppTheme.textLight, fontSize: 15),
                decoration: InputDecoration(
                  labelText: 'Kasa Tipi',
                  filled: true,
                  fillColor: AppTheme.cardBackgroundAlt,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(AppTheme.radiusMd),
                    borderSide: const BorderSide(color: AppTheme.divider),
                  ),
                ),
                items: const [
                  DropdownMenuItem(value: BodyType.tenteli, child: Text('Tenteli')),
                  DropdownMenuItem(value: BodyType.kapali, child: Text('Kapalı Kasa')),
                  DropdownMenuItem(value: BodyType.acik, child: Text('Açık Kasa')),
                  DropdownMenuItem(value: BodyType.frigo, child: Text('Frigo')),
                  DropdownMenuItem(value: BodyType.damper, child: Text('Damper')),
                  DropdownMenuItem(value: BodyType.lowbed, child: Text('Lowbed')),
                  DropdownMenuItem(value: BodyType.sal, child: Text('Sal Dorse')),
                ],
                onChanged: (v) => setState(() => _body = v ?? BodyType.tenteli),
              ),
              const SizedBox(height: AppTheme.space3),

              // Tonaj & Fiyat Satırı
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _tonCtrl,
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      style: GoogleFonts.plusJakartaSans(color: AppTheme.textLight, fontSize: 15),
                      decoration: InputDecoration(
                        labelText: 'Tonaj (ton)',
                        hintText: 'Örn: 24',
                        filled: true,
                        fillColor: AppTheme.cardBackgroundAlt,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(AppTheme.radiusMd),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: AppTheme.space3),
                  Expanded(
                    child: TextFormField(
                      controller: _priceCtrl,
                      style: GoogleFonts.plusJakartaSans(color: AppTheme.textLight, fontSize: 15),
                      decoration: InputDecoration(
                        labelText: 'Fiyat (opsiyonel)',
                        hintText: 'Örn: 35.000 TL',
                        filled: true,
                        fillColor: AppTheme.cardBackgroundAlt,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(AppTheme.radiusMd),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppTheme.space3),

              // İletişim Telefonu
              TextFormField(
                controller: _phoneCtrl,
                keyboardType: TextInputType.phone,
                style: GoogleFonts.plusJakartaSans(color: AppTheme.textLight, fontSize: 15),
                decoration: InputDecoration(
                  labelText: 'İletişim Telefon Numarası',
                  hintText: '05XX XXX XX XX',
                  filled: true,
                  fillColor: AppTheme.cardBackgroundAlt,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(AppTheme.radiusMd),
                  ),
                ),
              ),
              const SizedBox(height: AppTheme.space3),

              // Yük Açıklaması
              TextFormField(
                controller: _descCtrl,
                maxLines: 2,
                style: GoogleFonts.plusJakartaSans(color: AppTheme.textLight, fontSize: 14),
                decoration: InputDecoration(
                  labelText: 'Yük Cinsi / Açıklama (opsiyonel)',
                  hintText: 'Örn: Paletli gıda, hemen yükleme',
                  filled: true,
                  fillColor: AppTheme.cardBackgroundAlt,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(AppTheme.radiusMd),
                  ),
                ),
              ),
              const SizedBox(height: AppTheme.space6),

              // Yayınla Butonu
              Container(
                height: 52,
                decoration: BoxDecoration(
                  gradient: AppTheme.primaryGradient,
                  borderRadius: BorderRadius.circular(AppTheme.radiusXl),
                  boxShadow: [
                    BoxShadow(
                      color: AppTheme.primaryPurple.withValues(alpha: 0.35),
                      blurRadius: 16,
                      offset: const Offset(0, 6),
                    ),
                  ],
                ),
                child: ElevatedButton(
                  onPressed: _isLoading ? null : _submit,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.transparent,
                    shadowColor: Colors.transparent,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(AppTheme.radiusXl),
                    ),
                  ),
                  child: _isLoading
                      ? const SizedBox(
                          width: 22,
                          height: 22,
                          child: CircularProgressIndicator(
                            strokeWidth: 2.2,
                            color: Colors.white,
                          ),
                        )
                      : Text(
                          'İlanı Yayınla',
                          style: GoogleFonts.plusJakartaSans(
                            color: Colors.white,
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ─── Yapay Zeka Sesli İlan Asistanı Sheet'i ───────────────────────────────────

class _AiVoicePostLoadSheet extends StatefulWidget {
  final VoidCallback? onSwitchToManual;

  const _AiVoicePostLoadSheet({this.onSwitchToManual});

  @override
  State<_AiVoicePostLoadSheet> createState() => _AiVoicePostLoadSheetState();
}

class _AiVoicePostLoadSheetState extends State<_AiVoicePostLoadSheet> {
  final SpeechToText _speech = SpeechToText();
  final CityService _cities = CityService();
  final TextEditingController _textCtrl = TextEditingController();

  bool _isListening = false;
  bool _speechAvailable = false;
  bool _isLoading = false;

  City? _origin;
  City? _destination;
  VehicleType _vehicle = VehicleType.tir;
  BodyType _body = BodyType.tenteli;
  double? _tonnage;
  String? _price;
  String? _commodity;
  String? _missingNotice;

  @override
  void initState() {
    super.initState();
    _initSpeech();
  }

  @override
  void dispose() {
    _speech.stop();
    _textCtrl.dispose();
    super.dispose();
  }

  Future<void> _initSpeech() async {
    try {
      _speechAvailable = await _speech.initialize(
        onError: (err) {
          if (mounted) setState(() => _isListening = false);
        },
        onStatus: (status) {
          if ((status == 'done' || status == 'notListening') && mounted) {
            setState(() => _isListening = false);
            _analyzeText(_textCtrl.text);
          }
        },
      );
      if (mounted) setState(() {});
      // Açılışta otomatik dinlemeyi başlat
      if (_speechAvailable) {
        _startListening();
      }
    } catch (_) {
      if (mounted) setState(() => _speechAvailable = false);
    }
  }

  Future<void> _startListening() async {
    final status = await Permission.microphone.request();
    if (status != PermissionStatus.granted) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Sesli ilan girebilmek için mikrofon izni gereklidir.'),
          backgroundColor: AppTheme.errorRed,
        ),
      );
      return;
    }

    if (_isListening) {
      await _speech.stop();
      if (mounted) setState(() => _isListening = false);
      _analyzeText(_textCtrl.text);
      return;
    }

    setState(() => _isListening = true);

    await _speech.listen(
      onResult: (res) {
        if (!mounted) return;
        setState(() {
          _textCtrl.text = res.recognizedWords;
        });
        if (res.finalResult) {
          _analyzeText(res.recognizedWords);
        }
      },
    );
  }

  void _analyzeText(String text) {
    if (text.trim().isEmpty) return;

    final lower = text.toLowerCase();

    // 1. Şehir Tespiti
    final detected = _cities.findCitiesInText(text);

    if (detected.length >= 2) {
      _origin = detected[0];
      _destination = detected[1];
    } else if (detected.length == 1) {
      final c = detected[0];
      // Çıkış veya varış takısı kontrolü
      final isFrom = lower.contains('${c.name.toLowerCase()}\'den') ||
          lower.contains('${c.name.toLowerCase()}den') ||
          lower.contains('${c.name.toLowerCase()}\'dan') ||
          lower.contains('${c.name.toLowerCase()}dan') ||
          lower.contains('çıkış');

      final isTo = lower.contains('${c.name.toLowerCase()}\'ye') ||
          lower.contains('${c.name.toLowerCase()}ye') ||
          lower.contains('${c.name.toLowerCase()}\'ya') ||
          lower.contains('${c.name.toLowerCase()}ya') ||
          lower.contains('${c.name.toLowerCase()}\'e') ||
          lower.contains('${c.name.toLowerCase()}e') ||
          lower.contains('varış') ||
          lower.contains('teslim');

      if (isTo) {
        _destination = c;
      } else if (isFrom) {
        _origin = c;
      } else {
        if (_origin == null) {
          _origin = c;
        } else {
          _destination = c;
        }
      }
    }

    // 2. Araç Tipi Tespiti
    if (lower.contains('kırkayak') || lower.contains('kamyon') || lower.contains('10 teker')) {
      _vehicle = VehicleType.kamyon;
    } else if (lower.contains('kamyonet') || lower.contains('panelvan') || lower.contains('minivan')) {
      _vehicle = VehicleType.kamyonet;
    } else if (lower.contains('çekici')) {
      _vehicle = VehicleType.cekici;
    } else if (lower.contains('tır') || lower.contains('tir') || lower.contains('dorse')) {
      _vehicle = VehicleType.tir;
    }

    // 3. Kasa Tipi Tespiti
    if (lower.contains('frigo') || lower.contains('soğutuculu') || lower.contains('termokin')) {
      _body = BodyType.frigo;
    } else if (lower.contains('damper')) {
      _body = BodyType.damper;
    } else if (lower.contains('açık') || lower.contains('sal') || lower.contains('kapaklı')) {
      _body = BodyType.acik;
    } else if (lower.contains('kapalı') || lower.contains('kutu')) {
      _body = BodyType.kapali;
    } else if (lower.contains('lowbed') || lower.contains('lobet')) {
      _body = BodyType.lowbed;
    } else if (lower.contains('silobas')) {
      _body = BodyType.diger;
    } else if (lower.contains('tenteli') || lower.contains('tente')) {
      _body = BodyType.tenteli;
    }

    // 4. Tonaj Tespiti
    final tonMatch = RegExp(r'(\d+(?:[.,]\d+)?)\s*(?:ton|tonluk|t|kg|kilo)\b').firstMatch(lower);
    if (tonMatch != null) {
      final rawNum = tonMatch.group(1)!.replaceAll(',', '.');
      final val = double.tryParse(rawNum);
      if (val != null) {
        if (lower.contains('kg') || lower.contains('kilo') || val >= 100) {
          _tonnage = double.parse((val / 1000).toStringAsFixed(2));
        } else {
          _tonnage = val;
        }
      }
    }

    // 5. Fiyat Tespiti
    final priceMatch = RegExp(r'(\d{1,3}(?:\.\d{3})*|\d+)\s*(?:bin)?\s*(?:tl|lira|₺)').firstMatch(lower);
    if (priceMatch != null) {
      String p = priceMatch.group(0)!;
      if (lower.contains('bin') && !p.contains('000')) {
        final digits = p.replaceAll(RegExp(r'\D'), '');
        p = '$digits.000 TL';
      }
      _price = p.toUpperCase();
    }

    // 6. Yük Cinsi / Emtia
    final keywords = ['palet', 'demir', 'çimento', 'mısır', 'buğday', 'küspe', 'gıda', 'koli', 'mobilya', 'tekstil', 'sac'];
    for (final kw in keywords) {
      if (lower.contains(kw)) {
        _commodity = kw.toUpperCase();
        break;
      }
    }

    // 7. Eksik Alan Denetimi
    if (_origin == null && _destination == null) {
      _missingNotice = '📍 Çıkış ve varış illerini algılayamadım. Lütfen "İstanbul\'dan Ankara\'ya" şeklinde rotayı belirtin.';
    } else if (_origin == null) {
      _missingNotice = '📍 Yükün nereden yükleneceğini (çıkış ilini) lütfen söyleyin.';
    } else if (_destination == null) {
      _missingNotice = '🏁 Yükün nereye teslim edileceğini (varış ilini) lütfen söyleyin.';
    } else {
      _missingNotice = null;
    }

    setState(() {});
  }

  String _vehicleName(VehicleType v) {
    switch (v) {
      case VehicleType.tir: return 'Tır';
      case VehicleType.kamyon: return 'Kamyon';
      case VehicleType.kamyonet: return 'Kamyonet';
      case VehicleType.kirkayak: return 'Kırkayak';
      case VehicleType.minivan: return 'Minivan';
      case VehicleType.panelvan: return 'Panelvan';
      case VehicleType.frigo: return 'Frigo';
      case VehicleType.cekici: return 'Çekici';
      case VehicleType.diger: return 'Diğer';
    }
  }

  String _bodyName(BodyType b) {
    switch (b) {
      case BodyType.tenteli: return 'Tenteli';
      case BodyType.kapali: return 'Kapalı Kasa';
      case BodyType.acik: return 'Açık Kasa';
      case BodyType.frigo: return 'Frigo';
      case BodyType.damper: return 'Damper';
      case BodyType.lowbed: return 'Lowbed';
      case BodyType.sal: return 'Sal Dorse';
      case BodyType.diger: return 'Diğer';
    }
  }

  Future<void> _submitVoiceLoad() async {
    if (_origin == null || _destination == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Lütfen en az çıkış ve varış illerini belirtin.'),
          backgroundColor: AppTheme.errorRed,
        ),
      );
      return;
    }

    setState(() => _isLoading = true);

    final phone = AuthService().currentPhoneNumber;
    final desc = _textCtrl.text.trim();

    await LoadService.active().addLoad(
      originCity: _origin!.name,
      destinationCity: _destination!.name,
      vehicleType: _vehicle,
      bodyType: _body,
      tonnage: _tonnage,
      price: _price,
      paymentType: PaymentType.pesin,
      contactPhone: phone,
      rawText: desc.isNotEmpty ? desc : 'Sesli asistan ile oluşturulan yük ilanı.',
    );

    if (!mounted) return;
    setState(() => _isLoading = false);

    Navigator.pop(context, true);

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('✅ ${_origin!.name} ➔ ${_destination!.name} ilanınız yayınlandı!'),
        backgroundColor: AppTheme.primaryPurpleDark,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;
    final isReady = _origin != null && _destination != null;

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
      padding: EdgeInsets.fromLTRB(
        AppTheme.space5,
        AppTheme.space3,
        AppTheme.space5,
        AppTheme.space5 + bottomInset,
      ),
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Drag Handle
              Center(
                child: Container(
                  width: 42,
                  height: 4,
                  decoration: BoxDecoration(
                    color: AppTheme.divider,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: AppTheme.space3),

              // Başlık & Manuel Buton
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(AppTheme.space2),
                    decoration: BoxDecoration(
                      color: AppTheme.primaryPurpleLight.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(AppTheme.radiusSm),
                    ),
                    child: const Icon(
                      Icons.tips_and_updates_rounded,
                      color: AppTheme.primaryPurpleLight,
                      size: 22,
                    ),
                  ),
                  const SizedBox(width: AppTheme.space3),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Sesli İlan Asistanı',
                          style: GoogleFonts.outfit(
                            color: AppTheme.textLight,
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        Text(
                          'Konuşarak hızlıca yük ilanı oluşturun',
                          style: GoogleFonts.plusJakartaSans(
                            color: AppTheme.textDim,
                            fontSize: 11,
                          ),
                        ),
                      ],
                    ),
                  ),
                  TextButton.icon(
                    onPressed: widget.onSwitchToManual,
                    icon: const Icon(Icons.edit_note_rounded, size: 16),
                    label: const Text('Form'),
                    style: TextButton.styleFrom(
                      foregroundColor: AppTheme.primaryPurpleLight,
                      textStyle: GoogleFonts.plusJakartaSans(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),

              const SizedBox(height: AppTheme.space4),

              // ─── Mikrofon Butonu ve Dinleme Durumu ──────────────────
              Center(
                child: Column(
                  children: [
                    GestureDetector(
                      onTap: _startListening,
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 300),
                        width: 76,
                        height: 76,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: _isListening
                              ? AppTheme.primaryPurpleLight
                              : AppTheme.primaryPurpleDark,
                          boxShadow: [
                            BoxShadow(
                              color: (_isListening
                                      ? AppTheme.primaryPurpleLight
                                      : AppTheme.primaryPurpleDark)
                                  .withValues(alpha: _isListening ? 0.6 : 0.25),
                              blurRadius: _isListening ? 24 : 10,
                              spreadRadius: _isListening ? 4 : 1,
                            ),
                          ],
                        ),
                        child: Icon(
                          _isListening ? Icons.mic_rounded : Icons.mic_none_rounded,
                          color: Colors.white,
                          size: 36,
                        ),
                      ),
                    ),
                    const SizedBox(height: AppTheme.space2 + 2),
                    Text(
                      _isListening
                          ? 'Dinliyorum... Lütfen konuşun'
                          : 'Mikrofona dokunup ilanınızı söyleyin',
                      style: GoogleFonts.plusJakartaSans(
                        color: _isListening ? AppTheme.primaryPurpleLight : AppTheme.textMuted,
                        fontSize: 13,
                        fontWeight: _isListening ? FontWeight.w700 : FontWeight.w500,
                      ),
                    ),
                    Text(
                      'Örn: "İstanbul\'dan Ankara\'ya 24 ton tenteli tır 25 bin TL"',
                      style: GoogleFonts.plusJakartaSans(
                        color: AppTheme.textDim,
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: AppTheme.space3),

              // ─── Canlı Ses Metni ve Düzenleme Alanı ──────────────────
              Container(
                decoration: BoxDecoration(
                  color: AppTheme.cardBackgroundAlt,
                  borderRadius: BorderRadius.circular(AppTheme.radiusMd),
                  border: Border.all(color: AppTheme.divider, width: 1),
                ),
                padding: const EdgeInsets.symmetric(horizontal: AppTheme.space3),
                child: Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _textCtrl,
                        maxLines: 2,
                        minLines: 1,
                        style: GoogleFonts.plusJakartaSans(
                          color: AppTheme.textLight,
                          fontSize: 13,
                        ),
                        decoration: const InputDecoration(
                          hintText: 'Söyledikleriniz burada görünecek (düzenleyebilirsiniz)...',
                          border: InputBorder.none,
                          isDense: true,
                          contentPadding: EdgeInsets.symmetric(vertical: 10),
                        ),
                        onChanged: (val) => _analyzeText(val),
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.auto_fix_high_rounded, color: AppTheme.primaryPurpleLight, size: 20),
                      tooltip: 'Metni Çözümle',
                      onPressed: () => _analyzeText(_textCtrl.text),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: AppTheme.space3),

              // ─── Yapay Zeka Eksik Bildirimi & Yönlendirme ────────────
              if (_missingNotice != null) ...[
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppTheme.space3,
                    vertical: AppTheme.space2 + 2,
                  ),
                  decoration: BoxDecoration(
                    color: AppTheme.warningOrange.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(AppTheme.radiusSm),
                    border: Border.all(
                      color: AppTheme.warningOrange.withValues(alpha: 0.4),
                      width: 1,
                    ),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.assistant_rounded,
                        color: AppTheme.warningOrange,
                        size: 20,
                      ),
                      const SizedBox(width: AppTheme.space2),
                      Expanded(
                        child: Text(
                          _missingNotice!,
                          style: GoogleFonts.plusJakartaSans(
                            color: const Color(0xFFFDBA74),
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            height: 1.35,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppTheme.space3),
              ],

              // ─── Anlaşılan İlan Önizleme Kartı ──────────────────────
              if (_origin != null || _destination != null) ...[
                Container(
                  padding: const EdgeInsets.all(AppTheme.space3 + 2),
                  decoration: BoxDecoration(
                    color: AppTheme.cardBackgroundAlt,
                    borderRadius: BorderRadius.circular(AppTheme.radiusMd),
                    border: Border.all(
                      color: isReady
                          ? AppTheme.primaryPurpleLight.withValues(alpha: 0.4)
                          : AppTheme.divider,
                      width: 1.2,
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Icon(Icons.check_circle_rounded,
                              color: AppTheme.successGreen, size: 16),
                          const SizedBox(width: 6),
                          Text(
                            'Algılanan İlan Bilgileri',
                            style: GoogleFonts.plusJakartaSans(
                              color: AppTheme.textLight,
                              fontSize: 12.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: AppTheme.space2),
                      // Rota
                      Row(
                        children: [
                          const Icon(Icons.route_rounded,
                              size: 15, color: AppTheme.primaryPurpleLight),
                          const SizedBox(width: 6),
                          Text(
                            'Rota: ',
                            style: GoogleFonts.plusJakartaSans(
                              color: AppTheme.textDim,
                              fontSize: 12,
                            ),
                          ),
                          Text(
                            '${_origin?.name ?? "— (Eksik)"} ➔ ${_destination?.name ?? "— (Eksik)"}',
                            style: GoogleFonts.plusJakartaSans(
                              color: isReady ? Colors.white : AppTheme.warningOrange,
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      // Araç & Kasa
                      Row(
                        children: [
                          const Icon(Icons.local_shipping_outlined,
                              size: 15, color: AppTheme.primaryPurpleLight),
                          const SizedBox(width: 6),
                          Text(
                            'Araç: ${_vehicleName(_vehicle)} • ${_bodyName(_body)}',
                            style: GoogleFonts.plusJakartaSans(
                              color: AppTheme.textLight,
                              fontSize: 12,
                            ),
                          ),
                          if (_commodity != null) ...[
                            Text(
                              ' • $_commodity',
                              style: GoogleFonts.plusJakartaSans(
                                color: AppTheme.primaryYellow,
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ],
                      ),
                      const SizedBox(height: 4),
                      // Tonaj & Fiyat
                      Row(
                        children: [
                          const Icon(Icons.scale_rounded,
                              size: 15, color: AppTheme.primaryPurpleLight),
                          const SizedBox(width: 6),
                          Text(
                            'Tonaj: ${_tonnage != null ? "$_tonnage Ton" : "Belirtilmemiş"}',
                            style: GoogleFonts.plusJakartaSans(
                              color: AppTheme.textDim,
                              fontSize: 12,
                            ),
                          ),
                          const Spacer(),
                          if (_price != null)
                            Text(
                              _price!,
                              style: GoogleFonts.outfit(
                                color: AppTheme.successGreen,
                                fontSize: 14,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppTheme.space4),
              ],

              // ─── Aksiyon Butonu ────────────────────────────────────
              ElevatedButton.icon(
                onPressed: _isLoading ? null : (isReady ? _submitVoiceLoad : _startListening),
                icon: Icon(
                  isReady ? Icons.check_circle_rounded : Icons.mic_rounded,
                  size: 18,
                ),
                label: Text(
                  _isLoading
                      ? 'Yayınlanıyor...'
                      : (isReady ? 'İlanı Onayla ve Yayınla' : 'Eksik Bilgileri Söyle'),
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: isReady ? AppTheme.primaryPurple : AppTheme.primaryPurpleDark,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AppTheme.radiusMd),
                  ),
                  elevation: 4,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

