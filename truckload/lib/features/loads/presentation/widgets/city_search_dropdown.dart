// lib/features/loads/presentation/widgets/city_search_dropdown.dart
// Aranabilir şehir seçim dropdown'ı (81 il için)

import 'package:flutter/material.dart';
import '../../../../core/models/city_model.dart';
import '../../../../core/theme/app_theme.dart';

class CitySearchDropdown extends StatelessWidget {
  final String label;
  final IconData icon;
  final City? selectedCity;
  final List<City> cities;
  final ValueChanged<City?> onChanged;

  const CitySearchDropdown({
    super.key,
    required this.label,
    required this.icon,
    required this.selectedCity,
    required this.cities,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: () => _showCityPicker(context),
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        decoration: BoxDecoration(
          color: AppTheme.cardBackground,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: selectedCity != null
                ? AppTheme.primaryYellow
                : const Color(0xFF3A3A3A),
            width: selectedCity != null ? 2 : 1,
          ),
        ),
        child: Row(
          children: [
            Icon(
              icon,
              color: selectedCity != null
                  ? AppTheme.primaryYellow
                  : AppTheme.textMuted,
              size: 22,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                selectedCity?.name ?? label,
                style: TextStyle(
                  color: selectedCity != null
                      ? AppTheme.textLight
                      : AppTheme.textMuted,
                  fontSize: 17,
                  fontWeight: selectedCity != null
                      ? FontWeight.w700
                      : FontWeight.normal,
                ),
              ),
            ),
            if (selectedCity != null)
              GestureDetector(
                onTap: () => onChanged(null),
                child: const Icon(Icons.clear, color: AppTheme.textMuted, size: 20),
              )
            else
              const Icon(Icons.arrow_drop_down, color: AppTheme.textMuted),
          ],
        ),
      ),
    );
  }

  Future<void> _showCityPicker(BuildContext context) async {
    final result = await showModalBottomSheet<City>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppTheme.cardBackground,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => _CityPickerSheet(cities: cities, label: label),
    );
    if (result != null) onChanged(result);
  }
}

// ── Arama Kutulu Şehir Seçim Bottom Sheet ────────────────────────────────────

class _CityPickerSheet extends StatefulWidget {
  final List<City> cities;
  final String label;

  const _CityPickerSheet({required this.cities, required this.label});

  @override
  State<_CityPickerSheet> createState() => _CityPickerSheetState();
}

class _CityPickerSheetState extends State<_CityPickerSheet> {
  final TextEditingController _controller = TextEditingController();
  List<City> _filtered = [];

  @override
  void initState() {
    super.initState();
    _filtered = widget.cities;
    _controller.addListener(_filter);
  }

  void _filter() {
    final q = _controller.text.toLowerCase();
    setState(() {
      _filtered = widget.cities
          .where((c) => c.name.toLowerCase().contains(q))
          .toList();
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Klavye yüksekliğini hesaba kat
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return SizedBox(
      height: MediaQuery.of(context).size.height * 0.75,
      child: Column(
        children: [
          // Tutma çubuğu
          Container(
            margin: const EdgeInsets.symmetric(vertical: 10),
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: AppTheme.textMuted,
              borderRadius: BorderRadius.circular(2),
            ),
          ),

          // Başlık
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Text(
              widget.label,
              style: const TextStyle(
                color: AppTheme.primaryYellow,
                fontSize: 18,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),

          const SizedBox(height: 10),

          // Arama kutusu
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: TextField(
              controller: _controller,
              autofocus: true,
              style: const TextStyle(color: AppTheme.textLight, fontSize: 18),
              decoration: const InputDecoration(
                hintText: 'İl adı yaz...',
                prefixIcon: Icon(Icons.search, color: AppTheme.textMuted),
              ),
            ),
          ),

          const SizedBox(height: 8),

          // İl listesi
          Expanded(
            child: ListView.builder(
              padding: EdgeInsets.only(bottom: bottomInset),
              itemCount: _filtered.length,
              itemBuilder: (_, i) {
                final city = _filtered[i];
                return ListTile(
                  onTap: () => Navigator.pop(context, city),
                  contentPadding: const EdgeInsets.symmetric(horizontal: 20),
                  leading: Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: AppTheme.primaryYellow.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      '${city.plate}',
                      style: const TextStyle(
                        color: AppTheme.primaryYellow,
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  title: Text(
                    city.name,
                    style: const TextStyle(
                      color: AppTheme.textLight,
                      fontSize: 17,
                      fontWeight: FontWeight.w600,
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
