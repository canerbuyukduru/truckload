// lib/features/loads/presentation/screens/shipper_home_screen.dart
// Yük Veren Ana Ekranı — Image 3 referansı ile birebir mor/siyah tasarım.
// 4 Metrik Kartı: Aktif, Toplam, Tamamlanan, İptal;
// "+ Yeni İlan Oluştur" butonu, sekme geçişleri ve ilan paylaşma formu.

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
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
    return Scaffold(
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
        onPressed: _openPostSheet,
        backgroundColor: AppTheme.primaryPurple,
        elevation: 6,
        child: const Icon(
          Icons.tips_and_updates_rounded,
          color: Colors.white,
          size: 24,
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
