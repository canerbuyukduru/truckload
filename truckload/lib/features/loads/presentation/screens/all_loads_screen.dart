// lib/features/loads/presentation/screens/all_loads_screen.dart
// "Özel" Sekmesi — Tüm aktif ilanların listelendiği, ultra hızlı yüklenen sayfa.
//
// Performans Optimizasyonları:
// 1. Stale-While-Revalidate: Önbellekteki ilanları 0 ms gecikmeyle anında gösterir, arkada günceller.
// 2. Sanallaştırılmış Liste (SliverList.builder): Sadece ekrandaki kartları çizerek RAM ve CPU tasarrufu sağlar.
// 3. Devre Kesici & Sessiz Güncelleme: Ağ gecikmelerinde arayüzü kilitlemez.

import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../../core/models/load_model.dart';
import '../../../../core/services/load_service.dart';
import '../../../../core/services/supabase_load_service.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../subscription/presentation/subscription_paywall_sheet.dart';
import '../widgets/load_card.dart';

class AllLoadsScreen extends StatefulWidget {
  const AllLoadsScreen({super.key});

  @override
  State<AllLoadsScreen> createState() => _AllLoadsScreenState();
}

class _AllLoadsScreenState extends State<AllLoadsScreen> {
  final LoadService _loadService = LoadService.active();
  final TextEditingController _searchCtrl = TextEditingController();

  List<Load> _loads = [];
  bool _isLoading = false;
  bool _isRefreshing = false;
  String _selectedVehicleFilter = 'Tümü';
  Timer? _refreshTimer;

  final List<String> _vehicleOptions = [
    'Tümü',
    'Tır',
    'Kamyon',
    'Kamyonet',
    'Kırkayak',
    'Minivan',
    'Panelvan',
    'Frigo',
  ];

  @override
  void initState() {
    super.initState();

    // 1. Önbellekteki veya hazır ilanları 0ms gecikmeyle HEMEN göster (Stale-While-Revalidate)
    final initialLoads = _loadService.all;
    if (initialLoads.isNotEmpty) {
      _loads = initialLoads;
      _isLoading = false;
    } else {
      _isLoading = true;
    }

    // 2. Arka planda sessizce taze veriyi çek
    _fetchLoads(silent: initialLoads.isNotEmpty);

    // 3. İlanların güncelliğini koruması için her 30 saniyede bir sessiz yenileme
    _refreshTimer = Timer.periodic(const Duration(seconds: 30), (_) {
      if (mounted) _fetchLoads(silent: true);
    });
  }

  @override
  void dispose() {
    _refreshTimer?.cancel();
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _fetchLoads({bool silent = false, bool manual = false}) async {
    if (manual) {
      HapticFeedback.lightImpact();
      SupabaseLoadService().resetCircuitBreaker();
      setState(() => _isRefreshing = true);
    } else if (!silent && _loads.isEmpty) {
      setState(() => _isLoading = true);
    }
    try {
      final list = await _loadService.getLoads();
      if (!mounted) return;
      setState(() {
        if (list.isNotEmpty || _loads.isEmpty) {
          _loads = list;
        }
        _isLoading = false;
        _isRefreshing = false;
      });
      if (manual && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('${_loads.length} aktif ilan güncellendi.'),
            duration: const Duration(seconds: 1),
            backgroundColor: AppTheme.cardBackgroundAlt,
          ),
        );
      }
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _isRefreshing = false;
      });
    }
  }

  List<Load> get _filteredLoads {
    final query = _searchCtrl.text.trim().toLowerCase();
    return _loads.where((load) {
      // Araç tipi filtresi
      if (_selectedVehicleFilter != 'Tümü') {
        if (_selectedVehicleFilter == 'Frigo') {
          final isFrigo = load.bodyType == BodyType.frigo ||
              load.vehicleType == VehicleType.frigo ||
              (load.rawText?.toLowerCase().contains('frigo') ?? false);
          if (!isFrigo) return false;
        } else if (_selectedVehicleFilter == 'Tır') {
          if (load.vehicleType != VehicleType.tir) return false;
        } else if (_selectedVehicleFilter == 'Kamyon') {
          if (load.vehicleType != VehicleType.kamyon) return false;
        } else if (_selectedVehicleFilter == 'Kamyonet') {
          if (load.vehicleType != VehicleType.kamyonet) return false;
        } else if (_selectedVehicleFilter == 'Kırkayak') {
          if (load.vehicleType != VehicleType.kirkayak) return false;
        } else if (_selectedVehicleFilter == 'Minivan') {
          if (load.vehicleType != VehicleType.minivan) return false;
        } else if (_selectedVehicleFilter == 'Panelvan') {
          if (load.vehicleType != VehicleType.panelvan) return false;
        }
      }

      // Metin araması
      if (query.isNotEmpty) {
        final origin = '${load.originCity} ${load.originDistrict ?? ""}'.toLowerCase();
        final dest = '${load.destinationCity} ${load.destinationDistrict ?? ""}'.toLowerCase();
        final body = load.bodyTypeLabel.toLowerCase();
        final type = load.vehicleTypeLabel.toLowerCase();
        final desc = (load.loadType ?? "").toLowerCase();
        final raw = (load.rawText ?? "").toLowerCase();

        return origin.contains(query) ||
            dest.contains(query) ||
            body.contains(query) ||
            type.contains(query) ||
            desc.contains(query) ||
            raw.contains(query);
      }

      return true;
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final filtered = _filteredLoads;

    return RefreshIndicator(
      color: AppTheme.primaryPurpleLight,
      backgroundColor: AppTheme.cardBackground,
      onRefresh: () => _fetchLoads(),
      child: CustomScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        slivers: [
          // ─── Sabit Üst Bölüm (Başlık, Arama, Filtre Çipleri) ─────
          SliverToBoxAdapter(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // ─── Üst Başlık & Anlık Durum ─────────────────────────
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppTheme.space5,
                    AppTheme.space3,
                    AppTheme.space5,
                    AppTheme.space2,
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 9,
                        height: 9,
                        decoration: const BoxDecoration(
                          color: AppTheme.successGreen,
                          shape: BoxShape.circle,
                          boxShadow: [
                            BoxShadow(
                              color: AppTheme.successGreen,
                              blurRadius: 6,
                              spreadRadius: 1,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: AppTheme.space2 + 2),
                      Text(
                        'Aktif İlanlar',
                        style: GoogleFonts.outfit(
                          color: AppTheme.textLight,
                          fontSize: 20,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(width: AppTheme.space2),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                        decoration: BoxDecoration(
                          color: AppTheme.cardBackgroundAlt,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: AppTheme.divider, width: 1),
                        ),
                        child: Text(
                          '${filtered.length}',
                          style: GoogleFonts.plusJakartaSans(
                            color: AppTheme.primaryPurpleLight,
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      const Spacer(),
                      InkWell(
                        onTap: () async {
                          await SubscriptionPaywallSheet.show(context);
                          if (mounted) setState(() {});
                        },
                        borderRadius: BorderRadius.circular(16),
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(
                              colors: [Color(0xFFF59E0B), Color(0xFFD97706)],
                            ),
                            borderRadius: BorderRadius.circular(16),
                            boxShadow: const [
                              BoxShadow(
                                color: Color(0x33F59E0B),
                                blurRadius: 6,
                                offset: Offset(0, 2),
                              ),
                            ],
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(Icons.workspace_premium_rounded, size: 14, color: Colors.white),
                              const SizedBox(width: 4),
                              Text(
                                'PRO',
                                style: GoogleFonts.outfit(
                                  color: Colors.white,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(width: 4),
                      IconButton(
                        onPressed: _isRefreshing ? null : () => _fetchLoads(manual: true),
                        icon: _isRefreshing
                            ? const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: AppTheme.primaryPurpleLight,
                                ),
                              )
                            : const Icon(
                                Icons.refresh_rounded,
                                color: AppTheme.textLight,
                                size: 21,
                              ),
                        tooltip: 'Yenile',
                      ),
                    ],
                  ),
                ),

                // ─── Arama Çubuğu ─────────────────────────────────────
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppTheme.space4,
                    vertical: AppTheme.space2,
                  ),
                  child: Container(
                    height: 46,
                    decoration: BoxDecoration(
                      color: AppTheme.cardBackground,
                      borderRadius: BorderRadius.circular(AppTheme.radiusXl),
                      border: Border.all(color: AppTheme.divider, width: 1),
                    ),
                    child: TextField(
                      controller: _searchCtrl,
                      onChanged: (_) => setState(() {}),
                      style: GoogleFonts.plusJakartaSans(
                        color: AppTheme.textLight,
                        fontSize: 14,
                      ),
                      decoration: InputDecoration(
                        hintText: 'Şehir, ilçe veya yük tipi ara...',
                        hintStyle: GoogleFonts.plusJakartaSans(
                          color: AppTheme.textDim,
                          fontSize: 13,
                        ),
                        prefixIcon: const Icon(
                          Icons.search_rounded,
                          color: AppTheme.textMuted,
                          size: 20,
                        ),
                        suffixIcon: _searchCtrl.text.isNotEmpty
                            ? IconButton(
                                icon: const Icon(Icons.clear_rounded, size: 18),
                                onPressed: () {
                                  _searchCtrl.clear();
                                  setState(() {});
                                },
                              )
                            : null,
                        border: InputBorder.none,
                        enabledBorder: InputBorder.none,
                        focusedBorder: InputBorder.none,
                        contentPadding: const EdgeInsets.symmetric(vertical: 12),
                        filled: false,
                      ),
                    ),
                  ),
                ),

                // ─── Araç Filtre Çipleri ──────────────────────────────
                SizedBox(
                  height: 42,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(horizontal: AppTheme.space4),
                    itemCount: _vehicleOptions.length,
                    separatorBuilder: (_, _) => const SizedBox(width: AppTheme.space2),
                    itemBuilder: (context, index) {
                      final opt = _vehicleOptions[index];
                      final isSel = _selectedVehicleFilter == opt;
                      return ChoiceChip(
                        label: Text(opt),
                        selected: isSel,
                        showCheckmark: false,
                        labelStyle: GoogleFonts.plusJakartaSans(
                          color: isSel ? Colors.white : AppTheme.textMuted,
                          fontSize: 13,
                          fontWeight: isSel ? FontWeight.w700 : FontWeight.w500,
                        ),
                        backgroundColor: AppTheme.cardBackground,
                        selectedColor: AppTheme.primaryPurple,
                        side: BorderSide(
                          color: isSel ? AppTheme.primaryPurpleLight : AppTheme.divider,
                          width: 1,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(AppTheme.radiusXl),
                        ),
                        onSelected: (val) {
                          setState(() => _selectedVehicleFilter = opt);
                        },
                      );
                    },
                  ),
                ),

                const SizedBox(height: AppTheme.space2),
              ],
            ),
          ),

          // ─── Sanallaştırılmış Yük Listesi (SliverList.builder) ────
          if (_isLoading && _loads.isEmpty)
            const SliverToBoxAdapter(
              child: Padding(
                padding: EdgeInsets.all(AppTheme.space8),
                child: Center(
                  child: CircularProgressIndicator(
                    color: AppTheme.primaryPurpleLight,
                  ),
                ),
              ),
            )
          else if (filtered.isEmpty)
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppTheme.space6,
                  vertical: AppTheme.space8,
                ),
                child: Column(
                  children: [
                    Container(
                      width: 72,
                      height: 72,
                      decoration: BoxDecoration(
                        color: AppTheme.cardBackgroundAlt,
                        borderRadius: BorderRadius.circular(AppTheme.radiusXl),
                      ),
                      alignment: Alignment.center,
                      child: const Icon(
                        Icons.inbox_rounded,
                        color: AppTheme.textDim,
                        size: 36,
                      ),
                    ),
                    const SizedBox(height: AppTheme.space4),
                    Text(
                      'Uygun ilan bulunamadı',
                      style: GoogleFonts.outfit(
                        color: AppTheme.textLight,
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: AppTheme.space2),
                    Text(
                      'Arama kriterlerinizi veya filtrelerinizi değiştirin.',
                      style: GoogleFonts.plusJakartaSans(
                        color: AppTheme.textMuted,
                        fontSize: 13,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ),
            )
          else
            SliverList.builder(
              itemCount: filtered.length,
              itemBuilder: (context, index) {
                return LoadCard(load: filtered[index]);
              },
            ),

          // Alt boşluk (Navigasyon barına yapışmaması için)
          const SliverToBoxAdapter(
            child: SizedBox(height: 90),
          ),
        ],
      ),
    );
  }
}
