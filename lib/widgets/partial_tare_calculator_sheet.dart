import 'package:flutter/material.dart';
import '../data/unit_tare_catalog.dart';
import '../theme/app_themes.dart';

class PartialTareApplyResult {
  final PartialTareCalculation calculation;
  final String? presetName;
  final bool isCarton;
  final double koliTavaPerKoli;
  final double? shrinkPerKoli;
  final double labelPerUnit;
  final double otherValue;
  final bool otherPerKoli;

  const PartialTareApplyResult({
    required this.calculation,
    this.presetName,
    required this.isCarton,
    required this.koliTavaPerKoli,
    required this.shrinkPerKoli,
    required this.labelPerUnit,
    required this.otherValue,
    required this.otherPerKoli,
  });
}

Future<PartialTareApplyResult?> showPartialTareCalculatorSheet({
  required BuildContext context,
  required String categoryId,
  required String categoryTitle,
  required String activeMarka,
  required int koli,
  required int adet,
  PartialTareApplyResult? previousSpec,
}) {
  return showModalBottomSheet<PartialTareApplyResult>(
    context: context,
    backgroundColor: Colors.transparent,
    isScrollControlled: true,
    constraints: const BoxConstraints(maxWidth: double.infinity),
    builder: (ctx) {
      return _PartialTareCalculatorSheet(
        categoryId: categoryId,
        categoryTitle: categoryTitle,
        activeMarka: activeMarka,
        koli: koli,
        adet: adet,
        previousSpec: previousSpec,
      );
    },
  );
}

class _PartialTareCalculatorSheet extends StatefulWidget {
  final String categoryId;
  final String categoryTitle;
  final String activeMarka;
  final int koli;
  final int adet;
  final PartialTareApplyResult? previousSpec;

  const _PartialTareCalculatorSheet({
    required this.categoryId,
    required this.categoryTitle,
    required this.activeMarka,
    required this.koli,
    required this.adet,
    this.previousSpec,
  });

  @override
  State<_PartialTareCalculatorSheet> createState() =>
      _PartialTareCalculatorSheetState();
}

class _PartialTareCalculatorSheetState
    extends State<_PartialTareCalculatorSheet> {
  final TextEditingController _searchCtrl = TextEditingController();
  late final TextEditingController _unitKoliTavaCtrl;
  late final TextEditingController _unitShrinkCtrl;
  late final TextEditingController _unitLabelCtrl;
  late final TextEditingController _unitOtherCtrl;

  String _searchQuery = '';
  bool _showAllCategories = false;
  bool _isCarton = false;
  bool _otherPerKoli = false;
  String? _selectedPresetName;

  bool get _hasCategoryPresets =>
      kUnitTareCatalog.any((p) => p.categoryId == widget.categoryId);

  @override
  void initState() {
    super.initState();
    _showAllCategories = !_hasCategoryPresets;

    final prev = widget.previousSpec;
    final matched = prev == null
        ? findMatchingUnitPreset(widget.categoryId, widget.activeMarka)
        : null;

    if (prev != null) {
      _selectedPresetName = prev.presetName;
      _isCarton = prev.isCarton;
      _otherPerKoli = prev.otherPerKoli;
      _unitKoliTavaCtrl = TextEditingController(
        text: _fmtUnit(prev.koliTavaPerKoli),
      );
      _unitShrinkCtrl = TextEditingController(
        text: prev.isCarton ? '' : _fmtUnit(prev.shrinkPerKoli ?? 0),
      );
      _unitLabelCtrl = TextEditingController(
        text: _fmtUnit(prev.labelPerUnit),
      );
      _unitOtherCtrl = TextEditingController(
        text: prev.otherValue > 0 ? _fmtUnit(prev.otherValue) : '',
      );
    } else if (matched != null) {
      _selectedPresetName = matched.name;
      _isCarton = matched.isCarton;
      _unitKoliTavaCtrl = TextEditingController(
        text: _fmtUnit(matched.koliTavaPerKoli),
      );
      _unitShrinkCtrl = TextEditingController(
        text: matched.isCarton ? '' : _fmtUnit(matched.shrinkPerKoli ?? 0),
      );
      _unitLabelCtrl = TextEditingController(
        text: _fmtUnit(matched.labelPerUnit),
      );
      _unitOtherCtrl = TextEditingController();
    } else {
      _unitKoliTavaCtrl = TextEditingController();
      _unitShrinkCtrl = TextEditingController();
      _unitLabelCtrl = TextEditingController();
      _unitOtherCtrl = TextEditingController();
    }
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    _unitKoliTavaCtrl.dispose();
    _unitShrinkCtrl.dispose();
    _unitLabelCtrl.dispose();
    _unitOtherCtrl.dispose();
    super.dispose();
  }

  double _parseDouble(String text) {
    final normalized = text.trim().replaceAll(',', '.');
    if (normalized.isEmpty) return 0.0;
    return double.tryParse(normalized) ?? 0.0;
  }

  String _fmtUnit(double v) {
    if (v == 0) return '0';
    final s = v.toStringAsFixed(5);
    return s.replaceFirst(RegExp(r'0+$'), '').replaceFirst(RegExp(r'\.$'), '');
  }

  String _fmtResultKg(double v) {
    if (v == 0) return '0';
    if (v > 0 && v < 0.01) {
      return v.toStringAsFixed(3);
    }
    return v.toStringAsFixed(2);
  }

  List<UnitTarePreset> get _filteredPresets {
    final source = _showAllCategories
        ? kUnitTareCatalog
        : unitPresetsForCategory(widget.categoryId);
    final q = _searchQuery.trim().toLowerCase();
    if (q.isEmpty) return source;
    return source.where((p) => p.name.toLowerCase().contains(q)).toList();
  }

  void _selectPreset(UnitTarePreset preset) {
    setState(() {
      _selectedPresetName = preset.name;
      _isCarton = preset.isCarton;
      _unitKoliTavaCtrl.text = _fmtUnit(preset.koliTavaPerKoli);
      _unitShrinkCtrl.text =
          preset.isCarton ? '' : _fmtUnit(preset.shrinkPerKoli ?? 0);
      _unitLabelCtrl.text = _fmtUnit(preset.labelPerUnit);
      if (preset.otherTare > 0) {
        _unitOtherCtrl.text = _fmtUnit(preset.otherTare);
      } else {
        _unitOtherCtrl.clear();
      }
    });
  }

  PartialTareCalculation get _calculation {
    return PartialTareCalculation.compute(
      koli: widget.koli,
      adet: widget.adet,
      koliTavaPerKoli: _parseDouble(_unitKoliTavaCtrl.text),
      shrinkPerKoli: _isCarton ? null : _parseDouble(_unitShrinkCtrl.text),
      isCarton: _isCarton,
      labelPerUnit: _parseDouble(_unitLabelCtrl.text),
      otherValue: _parseDouble(_unitOtherCtrl.text),
      otherPerKoli: _otherPerKoli,
    );
  }

  void _apply() {
    final calc = _calculation;
    Navigator.of(context).pop(
      PartialTareApplyResult(
        calculation: calc,
        presetName: _selectedPresetName,
        isCarton: _isCarton,
        koliTavaPerKoli: _parseDouble(_unitKoliTavaCtrl.text),
        shrinkPerKoli: _isCarton ? null : _parseDouble(_unitShrinkCtrl.text),
        labelPerUnit: _parseDouble(_unitLabelCtrl.text),
        otherValue: _parseDouble(_unitOtherCtrl.text),
        otherPerKoli: _otherPerKoli,
      ),
    );
  }

  String _categoryLabel(String id) {
    switch (id) {
      case 'recel':
        return 'Reçel';
      case 'pekmez':
        return 'Pekmez';
      case 'tahin':
        return 'Tahin';
      default:
        return id;
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = context.cosmic;
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;
    final calc = _calculation;
    final presets = _filteredPresets;

    return Padding(
      padding: EdgeInsets.only(bottom: bottomInset),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 18),
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(context).size.height * 0.90,
        ),
        decoration: BoxDecoration(
          color: p.surface,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
          border: Border(top: BorderSide(color: p.borderSubtle)),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(p.isDark ? 0.55 : 0.14),
              blurRadius: 32,
              offset: const Offset(0, -6),
            ),
          ],
        ),
        child: SafeArea(
          top: false,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 38,
                  height: 4,
                  decoration: BoxDecoration(
                    color: p.textMuted.withOpacity(0.35),
                    borderRadius: BorderRadius.circular(99),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: p.primary.withOpacity(0.14),
                      borderRadius: BorderRadius.circular(11),
                    ),
                    child: Icon(
                      Icons.auto_fix_high_rounded,
                      size: 19,
                      color: p.accent,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Kısmi Palet Birim Hesaplayıcı',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                            color: p.textPrimary,
                            letterSpacing: -0.2,
                          ),
                        ),
                        Text(
                          '${widget.koli} koli · ${widget.adet} adet için birim daralardan hesapla',
                          style: TextStyle(
                            fontSize: 11.5,
                            color: p.textMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    visualDensity: VisualDensity.compact,
                    onPressed: () => Navigator.of(context).pop(),
                    icon: Icon(Icons.close_rounded, color: p.textMuted),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Flexible(
                child: SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Preset Catalog Header + Filter
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              'HAZIR ÜRÜN BİRİM DARALARI',
                              style: TextStyle(
                                fontSize: 10.5,
                                fontWeight: FontWeight.w700,
                                letterSpacing: 0.85,
                                color: p.textMuted,
                              ),
                            ),
                          ),
                          if (_hasCategoryPresets) ...[
                            _miniFilterChip(
                              p: p,
                              label: widget.categoryTitle,
                              selected: !_showAllCategories,
                              onTap: () =>
                                  setState(() => _showAllCategories = false),
                            ),
                            const SizedBox(width: 6),
                            _miniFilterChip(
                              p: p,
                              label: 'Tümü',
                              selected: _showAllCategories,
                              onTap: () =>
                                  setState(() => _showAllCategories = true),
                            ),
                          ],
                        ],
                      ),
                      const SizedBox(height: 8),
                      TextField(
                        controller: _searchCtrl,
                        onChanged: (v) => setState(() => _searchQuery = v),
                        style: TextStyle(
                          fontSize: 13.5,
                          color: p.textPrimary,
                          fontWeight: FontWeight.w500,
                        ),
                        decoration: InputDecoration(
                          hintText: 'Ürün ara (örn. İlkgün, Boltane, Serel)...',
                          isDense: true,
                          prefixIcon: const Icon(Icons.search_rounded, size: 19),
                          suffixIcon: _searchQuery.isNotEmpty
                              ? IconButton(
                                  icon:
                                      const Icon(Icons.close_rounded, size: 17),
                                  onPressed: () {
                                    _searchCtrl.clear();
                                    setState(() => _searchQuery = '');
                                  },
                                )
                              : null,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Container(
                        constraints: const BoxConstraints(maxHeight: 158),
                        decoration: BoxDecoration(
                          color: p.inputFill.withOpacity(0.65),
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: p.borderSubtle),
                        ),
                        child: presets.isEmpty
                            ? Padding(
                                padding: const EdgeInsets.all(16),
                                child: Center(
                                  child: Text(
                                    'Eşleşen hazır ürün yok. Aşağıdan birim değerleri manuel girebilirsiniz.',
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: p.textMuted,
                                    ),
                                  ),
                                ),
                              )
                            : ListView.separated(
                                shrinkWrap: true,
                                padding: const EdgeInsets.all(6),
                                itemCount: presets.length,
                                separatorBuilder: (_, __) =>
                                    const SizedBox(height: 4),
                                itemBuilder: (context, index) {
                                  final item = presets[index];
                                  final selected =
                                      _selectedPresetName == item.name;
                                  return InkWell(
                                    onTap: () => _selectPreset(item),
                                    borderRadius: BorderRadius.circular(12),
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 10,
                                        vertical: 8,
                                      ),
                                      decoration: BoxDecoration(
                                        color: selected
                                            ? p.primary.withOpacity(
                                                p.isDark ? 0.22 : 0.12)
                                            : Colors.transparent,
                                        borderRadius: BorderRadius.circular(12),
                                        border: selected
                                            ? Border.all(
                                                color: p.accent,
                                                width: 1.1,
                                              )
                                            : null,
                                      ),
                                      child: Row(
                                        children: [
                                          Expanded(
                                            child: Column(
                                              crossAxisAlignment:
                                                  CrossAxisAlignment.start,
                                              children: [
                                                Row(
                                                  children: [
                                                    Flexible(
                                                      child: Text(
                                                        item.name,
                                                        overflow: TextOverflow
                                                            .ellipsis,
                                                        style: TextStyle(
                                                          fontSize: 13,
                                                          fontWeight:
                                                              FontWeight.w700,
                                                          color: p.textPrimary,
                                                        ),
                                                      ),
                                                    ),
                                                    if (_showAllCategories) ...[
                                                      const SizedBox(width: 6),
                                                      Text(
                                                        '· ${_categoryLabel(item.categoryId)}',
                                                        style: TextStyle(
                                                          fontSize: 10.5,
                                                          color: p.textMuted,
                                                        ),
                                                      ),
                                                    ],
                                                  ],
                                                ),
                                                const SizedBox(height: 2),
                                                Text(
                                                  'Koli: ${_fmtUnit(item.koliTavaPerKoli)} · '
                                                  'Şirink: ${item.isCarton ? "—" : _fmtUnit(item.shrinkPerKoli!)} · '
                                                  'Etiket: ${_fmtUnit(item.labelPerUnit)}',
                                                  style: TextStyle(
                                                    fontSize: 11,
                                                    color: p.textMuted,
                                                    fontFeatures: const [
                                                      FontFeature
                                                          .tabularFigures()
                                                    ],
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                          const SizedBox(width: 8),
                                          Container(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 8,
                                              vertical: 3,
                                            ),
                                            decoration: BoxDecoration(
                                              color: (item.isCarton
                                                      ? p.warning
                                                      : p.accent)
                                                  .withOpacity(
                                                      p.isDark ? 0.16 : 0.12),
                                              borderRadius:
                                                  BorderRadius.circular(99),
                                            ),
                                            child: Text(
                                              item.isCarton
                                                  ? 'Karton'
                                                  : 'Şirink',
                                              style: TextStyle(
                                                fontSize: 10.5,
                                                fontWeight: FontWeight.w700,
                                                color: item.isCarton
                                                    ? p.warning
                                                    : p.accent,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  );
                                },
                              ),
                      ),
                      const SizedBox(height: 14),
                      // Carton (No Shrink) Toggle
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          color: _isCarton
                              ? p.warning.withOpacity(p.isDark ? 0.14 : 0.10)
                              : p.surfaceElevated.withOpacity(0.5),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: _isCarton
                                ? p.warning.withOpacity(0.55)
                                : p.borderSubtle,
                          ),
                        ),
                        child: Row(
                          children: [
                            Icon(
                              _isCarton
                                  ? Icons.inventory_2_rounded
                                  : Icons.layers_outlined,
                              size: 19,
                              color: _isCarton ? p.warning : p.textMuted,
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Karton Koli (Şirink Naylonu Yok)',
                                    style: TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w700,
                                      color: p.textPrimary,
                                    ),
                                  ),
                                  Text(
                                    'Karton ürünlerde şirink naylonu hesaplanmaz (0 kg)',
                                    style: TextStyle(
                                      fontSize: 11,
                                      color: p.textMuted,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Switch.adaptive(
                              value: _isCarton,
                              activeColor: p.warning,
                              onChanged: (val) {
                                setState(() {
                                  _isCarton = val;
                                });
                              },
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),
                      // 4 Unit Inputs
                      Row(
                        children: [
                          Expanded(
                            child: _unitField(
                              p: p,
                              controller: _unitKoliTavaCtrl,
                              label: '1 Koli/Tava (kg)',
                              helper:
                                  '× ${widget.koli} = ${_fmtResultKg(calc.koliTavaTare)} kg',
                              onChanged: (_) => setState(() {}),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: _unitField(
                              p: p,
                              controller: _unitShrinkCtrl,
                              label: '1 Koli Şirink (kg)',
                              enabled: !_isCarton,
                              helper: _isCarton
                                  ? 'Karton (Hesaplanmaz)'
                                  : '× ${widget.koli} = ${_fmtResultKg(calc.shrinkTare)} kg',
                              onChanged: (_) => setState(() {}),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Expanded(
                            child: _unitField(
                              p: p,
                              controller: _unitLabelCtrl,
                              label: '1 Adet Etiket (kg)',
                              helper:
                                  '× ${widget.adet} = ${_fmtResultKg(calc.labelTare)} kg',
                              onChanged: (_) => setState(() {}),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: _unitField(
                              p: p,
                              controller: _unitOtherCtrl,
                              label: _otherPerKoli
                                  ? '1 Koli Diğer (kg)'
                                  : 'Diğer (kg)',
                              helper: _otherPerKoli
                                  ? '× ${widget.koli} = ${_fmtResultKg(calc.otherTare)} kg'
                                  : 'Sabit: ${_fmtResultKg(calc.otherTare)} kg',
                              suffixWidget: InkWell(
                                onTap: () => setState(
                                    () => _otherPerKoli = !_otherPerKoli),
                                borderRadius: BorderRadius.circular(8),
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 6,
                                    vertical: 4,
                                  ),
                                  child: Text(
                                    _otherPerKoli ? '×Koli' : 'Sabit',
                                    style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w700,
                                      color: p.accent,
                                    ),
                                  ),
                                ),
                              ),
                              onChanged: (_) => setState(() {}),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      // Live Computed Results Card
                      Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          gradient: p.heroGradient,
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(
                            color: p.accent.withOpacity(p.isDark ? 0.25 : 0.15),
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  'HESAPLANAN KISMİ PALET DARALARI',
                                  style: TextStyle(
                                    fontSize: 10,
                                    fontWeight: FontWeight.w700,
                                    letterSpacing: 0.85,
                                    color: Colors.white.withOpacity(0.72),
                                  ),
                                ),
                                Text(
                                  'Toplam: ${_fmtResultKg(calc.totalPackagingTare)} kg',
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w800,
                                    color: p.isDark ? p.accent : Colors.white,
                                    fontFeatures: const [
                                      FontFeature.tabularFigures()
                                    ],
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 10),
                            Row(
                              children: [
                                _resultChip(
                                  'Koli/Tava',
                                  '${_fmtResultKg(calc.koliTavaTare)} kg',
                                ),
                                const SizedBox(width: 8),
                                _resultChip(
                                  'Şirink',
                                  _isCarton
                                      ? '— (0 kg)'
                                      : '${_fmtResultKg(calc.shrinkTare)} kg',
                                ),
                                const SizedBox(width: 8),
                                _resultChip(
                                  'Etiket',
                                  '${_fmtResultKg(calc.labelTare)} kg',
                                ),
                                const SizedBox(width: 8),
                                _resultChip(
                                  'Diğer',
                                  '${_fmtResultKg(calc.otherTare)} kg',
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 14),
              SizedBox(
                width: double.infinity,
                height: 48,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: p.buttonGradient,
                    borderRadius: BorderRadius.circular(15),
                  ),
                  child: ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.transparent,
                      shadowColor: Colors.transparent,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(15),
                      ),
                    ),
                    onPressed: _apply,
                    icon: const Icon(Icons.check_rounded, size: 20),
                    label: const Text(
                      'Kısmi Palet Daralarına Uygula',
                      style: TextStyle(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w700,
                      ),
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

  Widget _miniFilterChip({
    required CosmicPalette p,
    required String label,
    required bool selected,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(99),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(
          gradient: selected ? p.buttonGradient : null,
          color: selected ? null : p.surfaceElevated.withOpacity(0.6),
          borderRadius: BorderRadius.circular(99),
          border: selected ? null : Border.all(color: p.borderSubtle),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w700,
            color: selected ? Colors.white : p.textMuted,
          ),
        ),
      ),
    );
  }

  Widget _unitField({
    required CosmicPalette p,
    required TextEditingController controller,
    required String label,
    required String helper,
    bool enabled = true,
    Widget? suffixWidget,
    ValueChanged<String>? onChanged,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TextField(
          controller: controller,
          enabled: enabled,
          onChanged: onChanged,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w600,
            color: enabled ? p.textPrimary : p.textMuted,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
          decoration: InputDecoration(
            labelText: label,
            isDense: true,
            hintText: enabled ? '0' : '—',
            suffixIcon: suffixWidget != null
                ? Padding(
                    padding: const EdgeInsets.only(right: 6),
                    child: Center(widthFactor: 1, child: suffixWidget),
                  )
                : null,
          ),
        ),
        const SizedBox(height: 4),
        Padding(
          padding: const EdgeInsets.only(left: 4),
          child: Text(
            helper,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: enabled ? p.accent : p.warning,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ),
      ],
    );
  }

  Widget _resultChip(String label, String value) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 7),
        decoration: BoxDecoration(
          color: Colors.white.withOpacity(0.10),
          borderRadius: BorderRadius.circular(11),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 9.5,
                fontWeight: FontWeight.w600,
                color: Colors.white.withOpacity(0.72),
              ),
            ),
            const SizedBox(height: 2),
            Text(
              value,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w800,
                color: Colors.white,
                fontFeatures: [FontFeature.tabularFigures()],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
