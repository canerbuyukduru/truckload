// lib/features/loads/presentation/screens/shipper_home_screen.dart
// Yük veren ana ekranı — kendi ilanlarını görür, yeni ilan paylaşır.

import 'package:flutter/material.dart';
import '../../../../core/models/city_model.dart';
import '../../../../core/models/load_model.dart';
import '../../../../core/services/auth_service.dart';
import '../../../../core/services/city_service.dart';
import '../../../../core/services/load_service.dart';
import '../../../../core/services/user_service.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../auth/presentation/role_selection_screen.dart';
import '../widgets/city_search_dropdown.dart';
import '../widgets/load_card.dart';

class ShipperHomeScreen extends StatefulWidget {
  const ShipperHomeScreen({super.key});

  @override
  State<ShipperHomeScreen> createState() => _ShipperHomeScreenState();
}

class _ShipperHomeScreenState extends State<ShipperHomeScreen> {
  final LoadService _loads = LoadService.active();
  final AuthService _auth = AuthService();

  List<Load> _myLoads = [];

  @override
  void initState() {
    super.initState();
    _refresh();
  }

  Future<void> _refresh() async {
    final phone = _auth.currentUser?.phone;
    final all = _loads.all;
    setState(() {
      _myLoads = phone == null
          ? []
          : all.where((l) => l.contactPhone == phone).toList();
    });
  }

  Future<void> _openPostSheet() async {
    final result = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppTheme.cardBackground,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => const _PostLoadSheet(),
    );
    if (result == true) _refresh();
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
    final theme = Theme.of(context);
    final name = _auth.currentUser?.name ?? 'Yük Veren';
    return Scaffold(
      appBar: AppBar(
        title: const Text('İlanlarım'),
        actions: [
          IconButton(
            icon: const Icon(Icons.logout_rounded),
            tooltip: 'Çıkış',
            onPressed: _logout,
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _openPostSheet,
        icon: const Icon(Icons.add_rounded),
        label: const Text(
          'Yeni ilan',
          style: TextStyle(fontWeight: FontWeight.w700),
        ),
      ),
      body: SafeArea(
        child: RefreshIndicator(
          color: AppTheme.primaryYellow,
          onRefresh: _refresh,
          child: ListView(
            padding: const EdgeInsets.only(top: AppTheme.space4, bottom: 120),
            children: [
              // ─── Hero header ──────────────────────────────────────
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppTheme.space5,
                ),
                child: Container(
                  padding: const EdgeInsets.all(AppTheme.space5),
                  decoration: BoxDecoration(
                    borderRadius:
                        BorderRadius.circular(AppTheme.radiusLg),
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        AppTheme.primaryYellow.withValues(alpha: 0.12),
                        AppTheme.accentIndigo.withValues(alpha: 0.08),
                      ],
                    ),
                    border: Border.all(
                      color: AppTheme.primaryYellow.withValues(alpha: 0.25),
                      width: 1,
                    ),
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 48,
                        height: 48,
                        decoration: BoxDecoration(
                          color:
                              AppTheme.primaryYellow.withValues(alpha: 0.15),
                          borderRadius:
                              BorderRadius.circular(AppTheme.radiusMd),
                        ),
                        alignment: Alignment.center,
                        child: const Icon(
                          Icons.waving_hand_rounded,
                          color: AppTheme.primaryYellow,
                          size: 24,
                        ),
                      ),
                      const SizedBox(width: AppTheme.space4),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              'Merhaba, $name',
                              style: theme.textTheme.titleMedium?.copyWith(
                                color: AppTheme.textLight,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              '${_myLoads.length} aktif ilanın var',
                              style: theme.textTheme.bodyMedium?.copyWith(
                                color: AppTheme.textMuted,
                                fontSize: 13,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: AppTheme.space5),
              // ─── Liste ya da empty state ──────────────────────────
              if (_myLoads.isEmpty)
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppTheme.space6,
                    AppTheme.space8,
                    AppTheme.space6,
                    AppTheme.space6,
                  ),
                  child: Column(
                    children: [
                      Container(
                        width: 88,
                        height: 88,
                        decoration: BoxDecoration(
                          color: AppTheme.cardBackgroundAlt,
                          borderRadius:
                              BorderRadius.circular(AppTheme.radiusXl),
                        ),
                        alignment: Alignment.center,
                        child: const Icon(
                          Icons.inbox_rounded,
                          color: AppTheme.textMuted,
                          size: 44,
                        ),
                      ),
                      const SizedBox(height: AppTheme.space5),
                      Text(
                        'Henüz ilanın yok',
                        style: theme.textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: AppTheme.space2),
                      Text(
                        'Sağ alttaki "Yeni ilan" butonuna dokunarak\nilk ilanını paylaş.',
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: AppTheme.textMuted,
                          height: 1.5,
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ),
                )
              else
                ..._myLoads.map((l) => LoadCard(load: l)),
            ],
          ),
        ),
      ),
    );
  }
}

// ── İlan Paylaşma Formu ───────────────────────────────────────────────────────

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

  City? _origin;
  City? _destination;
  VehicleType _vehicle = VehicleType.tir;
  BodyType _body = BodyType.tenteli;
  PaymentType _payment = PaymentType.pesin;

  @override
  void dispose() {
    _priceCtrl.dispose();
    _tonCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    if (_origin == null || _destination == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Çıkış ve varış ilini seçin.')),
      );
      return;
    }
    final user = AuthService().currentUser;
    if (user == null) return;
    await LoadService.active().addLoad(
      originCity: _origin!.name,
      destinationCity: _destination!.name,
      vehicleType: _vehicle,
      bodyType: _body,
      tonnage: double.tryParse(_tonCtrl.text.replaceAll(',', '.')),
      price: _priceCtrl.text.trim().isEmpty ? null : _priceCtrl.text.trim(),
      paymentType: _payment,
      contactPhone: user.phone,
    );
    if (!mounted) return;
    Navigator.pop(context, true);
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('✅ İlan yayınlandı')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;
    return Padding(
      padding: EdgeInsets.only(bottom: bottomInset),
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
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
                    color: AppTheme.textMuted,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              const Text(
                'YENİ YÜK İLANI',
                style: TextStyle(
                  color: AppTheme.primaryYellow,
                  fontSize: 20,
                  fontWeight: FontWeight.w900,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 20),
              CitySearchDropdown(
                label: 'Nereden?',
                icon: Icons.location_on,
                selectedCity: _origin,
                cities: _cities.allCities,
                onChanged: (c) => setState(() => _origin = c),
              ),
              const SizedBox(height: 10),
              CitySearchDropdown(
                label: 'Nereye?',
                icon: Icons.flag,
                selectedCity: _destination,
                cities: _cities.allCities,
                onChanged: (c) => setState(() => _destination = c),
              ),
              const SizedBox(height: 14),
              DropdownButtonFormField<VehicleType>(
                initialValue: _vehicle,
                dropdownColor: AppTheme.cardBackground,
                style: const TextStyle(color: AppTheme.textLight, fontSize: 16),
                decoration: const InputDecoration(labelText: 'Araç Tipi'),
                items: const [
                  DropdownMenuItem(value: VehicleType.tir, child: Text('TIR')),
                  DropdownMenuItem(value: VehicleType.kamyon, child: Text('Kamyon')),
                  DropdownMenuItem(value: VehicleType.kamyonet, child: Text('Kamyonet')),
                  DropdownMenuItem(value: VehicleType.cekici, child: Text('Çekici')),
                ],
                onChanged: (v) => setState(() => _vehicle = v ?? VehicleType.tir),
              ),
              const SizedBox(height: 10),
              DropdownButtonFormField<BodyType>(
                initialValue: _body,
                dropdownColor: AppTheme.cardBackground,
                style: const TextStyle(color: AppTheme.textLight, fontSize: 16),
                decoration: const InputDecoration(labelText: 'Kasa Tipi'),
                items: const [
                  DropdownMenuItem(value: BodyType.tenteli, child: Text('Tenteli')),
                  DropdownMenuItem(value: BodyType.kapali, child: Text('Kapalı')),
                  DropdownMenuItem(value: BodyType.acik, child: Text('Açık')),
                  DropdownMenuItem(value: BodyType.frigo, child: Text('Frigo')),
                  DropdownMenuItem(value: BodyType.damper, child: Text('Damper')),
                  DropdownMenuItem(value: BodyType.lowbed, child: Text('Lowbed')),
                ],
                onChanged: (v) => setState(() => _body = v ?? BodyType.tenteli),
              ),
              const SizedBox(height: 10),
              TextFormField(
                controller: _tonCtrl,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                style: const TextStyle(color: AppTheme.textLight, fontSize: 16),
                decoration: const InputDecoration(
                  labelText: 'Tonaj (ton)',
                  prefixIcon: Icon(Icons.scale, color: AppTheme.primaryYellow),
                ),
              ),
              const SizedBox(height: 10),
              TextFormField(
                controller: _priceCtrl,
                style: const TextStyle(color: AppTheme.textLight, fontSize: 16),
                decoration: const InputDecoration(
                  labelText: 'Fiyat (opsiyonel)',
                  hintText: 'Örn: 15.000 TL',
                  prefixIcon: Icon(Icons.attach_money, color: AppTheme.primaryYellow),
                ),
              ),
              const SizedBox(height: 10),
              DropdownButtonFormField<PaymentType>(
                initialValue: _payment,
                dropdownColor: AppTheme.cardBackground,
                style: const TextStyle(color: AppTheme.textLight, fontSize: 16),
                decoration: const InputDecoration(labelText: 'Ödeme'),
                items: const [
                  DropdownMenuItem(value: PaymentType.pesin, child: Text('Peşin')),
                  DropdownMenuItem(value: PaymentType.vadeli, child: Text('Vadeli')),
                  DropdownMenuItem(value: PaymentType.belirtilmemis, child: Text('Belirtilmemiş')),
                ],
                onChanged: (v) => setState(() => _payment = v ?? PaymentType.pesin),
              ),
              const SizedBox(height: 20),
              ElevatedButton.icon(
                onPressed: _submit,
                icon: const Icon(Icons.publish),
                label: const Text('İLANI YAYINLA'),
              ),
              const SizedBox(height: 8),
            ],
          ),
        ),
      ),
    );
  }
}
