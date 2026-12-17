import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../data/unit_tare_catalog.dart';
import '../models/pallet_models.dart';
import '../theme/app_themes.dart';

class HelvaTabView extends StatefulWidget {
  const HelvaTabView({super.key});

  @override
  State<HelvaTabView> createState() => _HelvaTabViewState();
}

class _HelvaTabViewState extends State<HelvaTabView>
    with AutomaticKeepAliveClientMixin {
  static const _prefsEntriesKey = 'cat_helva_entries_v1';
  static const _prefsSettingsKey = 'cat_helva_settings_v1';
  static const _prefsProductsKey = 'cat_helva_products_v1';

  @override
  bool get wantKeepAlive => true;

  late List<HelvaProductPreset> _products;
  late HelvaProductPreset _selectedProduct;
  bool _adetManuallyEdited = false;
  final List<PalletEntry> _entries = [];

  late final TextEditingController _transpaletCtrl;
  late final TextEditingController _koliCtrl;
  late final TextEditingController _adetCtrl;
  late final TextEditingController _grossCtrl;
  late final TextEditingController _palletTareCtrl;

  late final FocusNode _grossFocus;
  late final FocusNode _palletTareFocus;

  @override
  void initState() {
    super.initState();
    _products = List<HelvaProductPreset>.from(kHelvaCatalog);
    _selectedProduct = _products.first;
    _transpaletCtrl = TextEditingController(text: '435');
    _koliCtrl = TextEditingController(text: '${_selectedProduct.standardKoli}');
    _adetCtrl = TextEditingController(text: '${_selectedProduct.standardAdet}');
    _grossCtrl = TextEditingController();
    _palletTareCtrl = TextEditingController();

    _grossFocus = FocusNode();
    _palletTareFocus = FocusNode();

    _loadSavedData();
  }

  @override
  void dispose() {
    for (final c in [
      _transpaletCtrl,
      _koliCtrl,
      _adetCtrl,
      _grossCtrl,
      _palletTareCtrl,
    ]) {
      c.dispose();
    }
    _grossFocus.dispose();
    _palletTareFocus.dispose();
    super.dispose();
  }

  Future<void> _loadSavedData() async {
    final prefs = await SharedPreferences.getInstance();
    final settingsRaw = prefs.getString(_prefsSettingsKey);
    final entriesRaw = prefs.getString(_prefsEntriesKey);
    final productsRaw = prefs.getString(_prefsProductsKey);

    if (!mounted) return;
    setState(() {
      if (productsRaw != null && productsRaw.isNotEmpty) {
        try {
          final decoded = jsonDecode(productsRaw) as List<dynamic>;
          final loaded = decoded
              .map(
                (e) => HelvaProductPreset.fromJson(e as Map<String, dynamic>),
              )
              .where((item) => item.name.trim().isNotEmpty)
              .toList();
          if (loaded.isNotEmpty) {
            _products = loaded;
            _selectedProduct = _products.first;
            _koliCtrl.text = '${_selectedProduct.standardKoli}';
            _adetCtrl.text = '${_selectedProduct.standardAdet}';
          }
        } catch (_) {
          // Keep defaults if malformed.
        }
      }

      if (settingsRaw != null && settingsRaw.isNotEmpty) {
        try {
          final decoded = jsonDecode(settingsRaw) as Map<String, dynamic>;
          final transpalet =
              (decoded['transpaletTare'] as num?)?.toDouble() ?? 435.0;
          _transpaletCtrl.text = _fmtInput(transpalet);

          final savedName = decoded['selectedProduct'] as String?;
          if (savedName != null) {
            final match = _products.cast<HelvaProductPreset?>().firstWhere(
                  (item) => item!.name == savedName,
                  orElse: () => null,
                );
            if (match != null) {
              _selectedProduct = match;
              _koliCtrl.text = '${match.standardKoli}';
              _adetCtrl.text = '${match.standardAdet}';
              _adetManuallyEdited = false;
            }
          }
        } catch (_) {
          // Keep defaults if malformed.
        }
      }

      if (entriesRaw != null && entriesRaw.isNotEmpty) {
        try {
          final decoded = jsonDecode(entriesRaw) as List<dynamic>;
          _entries
            ..clear()
            ..addAll(
              decoded
                  .map((e) => PalletEntry.fromJson(e as Map<String, dynamic>)),
            );
        } catch (_) {
          // Ignore malformed entries.
        }
      }
    });
  }

  Future<void> _persistProducts() async {
    final prefs = await SharedPreferences.getInstance();
    final encoded = jsonEncode(_products.map((e) => e.toJson()).toList());
    await prefs.setString(_prefsProductsKey, encoded);
  }

  Future<void> _persistSettings() async {
    final prefs = await SharedPreferences.getInstance();
    final payload = {
      'transpaletTare': _parseDouble(_transpaletCtrl.text, fallback: 435.0),
      'selectedProduct': _selectedProduct.name,
    };
    await prefs.setString(_prefsSettingsKey, jsonEncode(payload));
  }

  Future<void> _persistEntries() async {
    final prefs = await SharedPreferences.getInstance();
    final encoded = jsonEncode(_entries.map((e) => e.toJson()).toList());
    await prefs.setString(_prefsEntriesKey, encoded);
  }

  double _parseDouble(String text, {double fallback = 0.0}) {
    final normalized = text.trim().replaceAll(',', '.');
    if (normalized.isEmpty) return fallback;
    return double.tryParse(normalized) ?? fallback;
  }

  int _parseInt(String text, {int fallback = 0}) {
    final normalized = text.trim();
    if (normalized.isEmpty) return fallback;
    return int.tryParse(normalized) ?? fallback;
  }

  String _fmtInput(double v) {
    if (v == 0) return '0';
    if (v == v.roundToDouble()) return v.toInt().toString();
    return v.toString();
  }

  String _fmtFullWeight(double v, {int maxDecimals = 3}) {
    final fixed = v.toStringAsFixed(maxDecimals);
    final trimmed = fixed
        .replaceFirst(RegExp(r'0+$'), '')
        .replaceFirst(RegExp(r'\.$'), '');
    return trimmed == '-0' ? '0' : trimmed;
  }

  bool get _isFullPallet {
    final currentKoli = _parseInt(_koliCtrl.text);
    final currentAdet = _parseInt(_adetCtrl.text);
    return currentKoli == _selectedProduct.standardKoli &&
        currentAdet == _selectedProduct.standardAdet;
  }

  void _selectProduct(HelvaProductPreset product) {
    setState(() {
      _selectedProduct = product;
      _adetManuallyEdited = false;
      _koliCtrl.text = '${product.standardKoli}';
      _adetCtrl.text = '${product.standardAdet}';
    });
    _persistSettings();
    _grossFocus.requestFocus();
  }

  void _onKoliChanged(String value) {
    setState(() {
      final koli = _parseInt(value);
      if (!_adetManuallyEdited) {
        _adetCtrl.text = '${koli * _selectedProduct.unitsPerKoli}';
      }
    });
  }

  void _onAdetChanged(String value) {
    setState(() {
      _adetManuallyEdited = true;
    });
  }

  void _resetToFullPallet() {
    setState(() {
      _adetManuallyEdited = false;
      _koliCtrl.text = '${_selectedProduct.standardKoli}';
      _adetCtrl.text = '${_selectedProduct.standardAdet}';
    });
  }

  PalletEntry _buildCurrentPreview() {
    final koli = _parseInt(_koliCtrl.text);
    final adet = _parseInt(_adetCtrl.text);
    final isFull = _isFullPallet;

    final daraKg = isFull
        ? _selectedProduct.fullPalletDaraKg
        : _selectedProduct.daraKgForAdet(adet);
    final koliKg = isFull
        ? _selectedProduct.fullPalletKoliKg
        : _selectedProduct.koliKgForKoli(koli);
    final labelKg = isFull
        ? _selectedProduct.fullPalletLabelKg
        : _selectedProduct.labelKgForAdet(adet);

    return PalletEntry(
      id: DateTime.now().microsecondsSinceEpoch.toString(),
      marka: _selectedProduct.name,
      koli: koli,
      adet: adet,
      grossWeight: _parseDouble(_grossCtrl.text),
      transpaletTare: _parseDouble(_transpaletCtrl.text),
      palletTare: _parseDouble(_palletTareCtrl.text),
      jarLidTare: daraKg,
      koliTavaTare: koliKg,
      shrinkTare: 0.0,
      labelTare: labelKg,
      otherTare: 0.0,
      isFullPallet: isFull,
    );
  }

  void _addEntry() {
    final preview = _buildCurrentPreview();
    if (preview.grossWeight <= 0 || preview.adet <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Lütfen Çıkan Ürün Ağırlığı ve Adet değerlerini girin.'),
        ),
      );
      return;
    }

    setState(() {
      _entries.add(preview);
      _grossCtrl.clear();
      _palletTareCtrl.clear();
      _adetManuallyEdited = false;
      _koliCtrl.text = '${_selectedProduct.standardKoli}';
      _adetCtrl.text = '${_selectedProduct.standardAdet}';
    });
    _persistEntries();
    _grossFocus.requestFocus();
  }

  void _removeEntry(String id) {
    setState(() {
      _entries.removeWhere((e) => e.id == id);
    });
    _persistEntries();
  }

  void _removeProductGroup(String productName) {
    final key = productName.toLowerCase();
    setState(() {
      _entries.removeWhere((e) => e.displayMarka.toLowerCase() == key);
    });
    _persistEntries();
  }

  void _clearEntries() {
    setState(() {
      _entries.clear();
    });
    _persistEntries();
  }

  Future<void> _openProductEditor({HelvaProductPreset? existing}) async {
    final saved = await showModalBottomSheet<HelvaProductPreset>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      constraints: const BoxConstraints(maxWidth: double.infinity),
      builder: (ctx) => _HelvaProductEditorSheet(existing: existing),
    );
    if (saved == null || !mounted) return;

    setState(() {
      if (existing != null) {
        final idx = _products.indexWhere(
          (item) => item.name.toLowerCase() == existing.name.toLowerCase(),
        );
        if (idx >= 0) {
          _products[idx] = saved;
        } else {
          _products.insert(0, saved);
        }
      } else {
        final idx = _products.indexWhere(
          (item) => item.name.toLowerCase() == saved.name.toLowerCase(),
        );
        if (idx >= 0) {
          _products[idx] = saved;
        } else {
          _products.insert(0, saved);
        }
      }
      _selectedProduct = saved;
      _adetManuallyEdited = false;
      _koliCtrl.text = '${saved.standardKoli}';
      _adetCtrl.text = '${saved.standardAdet}';
    });
    _persistProducts();
    _persistSettings();
  }

  void _deleteProduct(HelvaProductPreset product) {
    if (_products.length <= 1) return;
    setState(() {
      _products.removeWhere(
        (item) => item.name.toLowerCase() == product.name.toLowerCase(),
      );
      if (_selectedProduct.name.toLowerCase() == product.name.toLowerCase()) {
        _selectedProduct = _products.first;
        _adetManuallyEdited = false;
        _koliCtrl.text = '${_selectedProduct.standardKoli}';
        _adetCtrl.text = '${_selectedProduct.standardAdet}';
      }
    });
    _persistProducts();
    _persistSettings();
  }

  Future<void> _openProductPicker() async {
    final picked = await showModalBottomSheet<HelvaProductPreset>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      constraints: const BoxConstraints(maxWidth: double.infinity),
      builder: (ctx) => _HelvaProductPickerSheet(
        products: _products,
        selectedName: _selectedProduct.name,
        onNewProduct: () => _openProductEditor(),
        onEditProduct: (item) => _openProductEditor(existing: item),
        onDeleteProduct: _deleteProduct,
      ),
    );
    if (picked != null && mounted) {
      _selectProduct(picked);
    }
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final preview = _buildCurrentPreview();
    final productGroups = ProductGroup.groupEntries(_entries);
    final p = context.cosmic;

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 920),
        child: ListView(
          primary: false,
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 36),
          children: [
            _buildProductSelectorSection(p),
            const SizedBox(height: 18),
            _buildEntrySection(p, preview),
            const SizedBox(height: 22),
            ..._buildProductSections(p, productGroups),
            if (_entries.isNotEmpty) ...[
              const SizedBox(height: 6),
              Center(
                child: TextButton.icon(
                  onPressed: _clearEntries,
                  style: TextButton.styleFrom(
                    foregroundColor: p.danger,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 10,
                    ),
                  ),
                  icon: const Icon(Icons.delete_sweep_outlined, size: 18),
                  label: const Text(
                    'Helva Listesini Temizle',
                    style: TextStyle(fontWeight: FontWeight.w600),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildProductSelectorSection(CosmicPalette p) {
    final prod = _selectedProduct;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: p.surface.withOpacity(p.isDark ? 0.78 : 0.94),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: p.borderSubtle),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: InkWell(
                  onTap: _openProductPicker,
                  borderRadius: BorderRadius.circular(14),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 12,
                    ),
                    decoration: BoxDecoration(
                      color: p.inputFill,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: p.accent.withOpacity(0.45)),
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 36,
                          height: 36,
                          decoration: BoxDecoration(
                            color: p.primary.withOpacity(0.14),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Icon(
                            Icons.inventory_2_outlined,
                            size: 19,
                            color: p.accent,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Helva Ürünleri (${_products.length} Ürün)',
                                style: TextStyle(
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.w600,
                                  color: p.textMuted,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                prod.name,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w700,
                                  color: p.textPrimary,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                'Tam Palet: ${prod.standardKoli} koli × ${prod.unitsPerKoli} = ${prod.standardAdet} adet',
                                style: TextStyle(
                                  fontSize: 11.5,
                                  color: p.textMuted,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Icon(
                          Icons.unfold_more_rounded,
                          size: 22,
                          color: p.accent,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 4),
              Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  IconButton(
                    tooltip: 'Ürünü Düzenle',
                    visualDensity: VisualDensity.compact,
                    onPressed: () => _openProductEditor(existing: prod),
                    icon: Icon(
                      Icons.edit_outlined,
                      size: 20,
                      color: p.accent,
                    ),
                  ),
                  IconButton(
                    tooltip: 'Yeni Helva Ürünü Ekle',
                    visualDensity: VisualDensity.compact,
                    onPressed: () => _openProductEditor(),
                    icon: Icon(
                      Icons.add_circle_outline,
                      size: 20,
                      color: p.accent,
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 12),
          // Fixed unit specs chips (read-only)
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _specChip(
                p,
                'Birim Dara',
                '${_fmtFullWeight(prod.daraPerUnitGrams)} g',
              ),
              _specChip(
                p,
                'Birim Koli',
                '${_fmtFullWeight(prod.koliPerKoliKg)} kg',
              ),
              _specChip(
                p,
                'Birim Etiket',
                '${_fmtFullWeight(prod.labelPerUnitGrams)} g',
              ),
              _specChip(
                p,
                'Şirink / Diğer',
                'Yok (0)',
              ),
            ],
          ),
          const SizedBox(height: 12),
          _numField(
            controller: _transpaletCtrl,
            label: 'Elektrikli Transpalet Darası',
            suffix: 'kg',
            prefixIcon: Icons.precision_manufacturing_outlined,
            onChanged: (_) {
              setState(() {});
              _persistSettings();
            },
          ),
        ],
      ),
    );
  }

  Widget _specChip(CosmicPalette p, String label, String value) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: p.surfaceElevated.withOpacity(0.55),
        borderRadius: BorderRadius.circular(11),
        border: Border.all(color: p.borderSubtle),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            '$label: ',
            style: TextStyle(
              fontSize: 11.5,
              color: p.textMuted,
              fontWeight: FontWeight.w500,
            ),
          ),
          Text(
            value,
            style: TextStyle(
              fontSize: 11.5,
              color: p.textPrimary,
              fontWeight: FontWeight.w700,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEntrySection(CosmicPalette p, PalletEntry preview) {
    final isFull = _isFullPallet;
    final hasGross = preview.grossWeight > 0 && preview.adet > 0;
    final badgeColor = isFull ? p.accent : p.warning;

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: p.surface.withOpacity(p.isDark ? 0.85 : 0.98),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: p.borderSubtle),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Palet Girişi',
                  style: TextStyle(
                    fontSize: 16.5,
                    fontWeight: FontWeight.w700,
                    color: p.textPrimary,
                    letterSpacing: -0.2,
                  ),
                ),
              ),
              if (!isFull) ...[
                TextButton(
                  onPressed: _resetToFullPallet,
                  style: TextButton.styleFrom(
                    foregroundColor: p.accent,
                    visualDensity: VisualDensity.compact,
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                  ),
                  child: const Text(
                    'Tam Palet',
                    style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
                  ),
                ),
                const SizedBox(width: 4),
              ],
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 11, vertical: 5),
                decoration: BoxDecoration(
                  color: badgeColor.withOpacity(p.isDark ? 0.14 : 0.10),
                  borderRadius: BorderRadius.circular(99),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 6,
                      height: 6,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: badgeColor,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      isFull
                          ? 'Tam Palet (${_selectedProduct.standardKoli} Koli)'
                          : 'Kısmi Palet (Otomatik)',
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                        color: badgeColor,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: _numField(
                  controller: _koliCtrl,
                  label: 'Koli Sayısı',
                  suffix: 'koli',
                  isInteger: true,
                  onChanged: _onKoliChanged,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _numField(
                  controller: _adetCtrl,
                  label: 'Toplam Adet',
                  suffix: 'adet',
                  isInteger: true,
                  onChanged: _onAdetChanged,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          // Auto-computed Helva packaging tares strip (no shrink, no diğer)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: p.surfaceElevated.withOpacity(0.5),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: p.borderSubtle),
            ),
            child: Row(
              children: [
                _autoTareItem(
                  p,
                  'Dara',
                  '${_fmtFullWeight(preview.jarLidTare)} kg',
                ),
                Container(
                  width: 1,
                  height: 26,
                  color: p.borderSubtle,
                ),
                _autoTareItem(
                  p,
                  'Koli / Tava',
                  '${_fmtFullWeight(preview.koliTavaTare)} kg',
                ),
                Container(
                  width: 1,
                  height: 26,
                  color: p.borderSubtle,
                ),
                _autoTareItem(
                  p,
                  'Etiket',
                  '${_fmtFullWeight(preview.labelTare)} kg',
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: _numField(
                  controller: _grossCtrl,
                  focusNode: _grossFocus,
                  label: 'Çıkan Ürün Ağırlığı',
                  suffix: 'kg',
                  fontSize: 17,
                  emphasized: true,
                  textInputAction: TextInputAction.next,
                  onSubmitted: (_) => _palletTareFocus.requestFocus(),
                  onChanged: (_) => setState(() {}),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _numField(
                  controller: _palletTareCtrl,
                  focusNode: _palletTareFocus,
                  label: 'Palet Darası',
                  suffix: 'kg',
                  fontSize: 17,
                  emphasized: true,
                  textInputAction: TextInputAction.done,
                  onSubmitted: (_) => _addEntry(),
                  onChanged: (_) => setState(() {}),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          // Live Result Strip
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
            decoration: BoxDecoration(
              gradient: p.heroGradient,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: p.accent.withOpacity(p.isDark ? 0.25 : 0.15),
              ),
            ),
            child: Column(
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'NET AĞIRLIK',
                            style: TextStyle(
                              fontSize: 10.5,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 0.9,
                              color: Colors.white.withOpacity(0.72),
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            hasGross
                                ? '${preview.netWeightKg.truncate()} kg'
                                : '—',
                            style: const TextStyle(
                              fontSize: 27,
                              fontWeight: FontWeight.w800,
                              color: Colors.white,
                              letterSpacing: -0.5,
                              fontFeatures: [FontFeature.tabularFigures()],
                            ),
                          ),
                        ],
                      ),
                    ),
                    Container(
                      width: 1,
                      height: 42,
                      color: Colors.white.withOpacity(0.16),
                    ),
                    const SizedBox(width: 18),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '1 ADET NET AĞIRLIK',
                            style: TextStyle(
                              fontSize: 10.5,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 0.9,
                              color: p.isDark
                                  ? p.accent
                                  : Colors.white.withOpacity(0.88),
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            hasGross
                                ? '${preview.unitNetWeightGrams.truncate()} g'
                                : '—',
                            style: TextStyle(
                              fontSize: 27,
                              fontWeight: FontWeight.w800,
                              color: p.isDark ? p.accent : Colors.white,
                              letterSpacing: -0.5,
                              fontFeatures: const [
                                FontFeature.tabularFigures()
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Divider(
                  height: 1,
                  color: Colors.white.withOpacity(0.12),
                ),
                const SizedBox(height: 10),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Toplam Dara',
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.white.withOpacity(0.72),
                      ),
                    ),
                    Text(
                      '${_fmtFullWeight(preview.totalTare)} kg',
                      style: const TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                        fontFeatures: [FontFeature.tabularFigures()],
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          SizedBox(
            width: double.infinity,
            height: 50,
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: p.buttonGradient,
                borderRadius: BorderRadius.circular(16),
                boxShadow: [
                  BoxShadow(
                    color: p.primary.withOpacity(0.32),
                    blurRadius: 16,
                    offset: const Offset(0, 6),
                  ),
                ],
              ),
              child: ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.transparent,
                  shadowColor: Colors.transparent,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
                onPressed: _addEntry,
                icon: const Icon(Icons.add_rounded, size: 22),
                label: const Text(
                  'Paleti Listeye Ekle',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.1,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _autoTareItem(CosmicPalette p, String label, String value) {
    return Expanded(
      child: Column(
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: 10.5,
              fontWeight: FontWeight.w600,
              color: p.textMuted,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            value,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: p.textPrimary,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    );
  }

  List<Widget> _buildProductSections(
    CosmicPalette p,
    List<ProductGroup> groups,
  ) {
    if (groups.isEmpty) {
      return [
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 28, horizontal: 20),
          child: Column(
            children: [
              Icon(
                Icons.nights_stay_outlined,
                size: 30,
                color: p.textMuted.withOpacity(0.55),
              ),
              const SizedBox(height: 10),
              Text(
                'Henüz helva paleti eklenmedi. Yukarıdan ürünü seçip çıkan ağırlık ve palet darasını girin.\nTam palet ve kısmi palet daraları sabit Excel verilerinden otomatik hesaplanır.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 13,
                  height: 1.5,
                  color: p.textMuted,
                ),
              ),
            ],
          ),
        ),
      ];
    }

    return groups.map((group) {
      final summary = group.summary;
      return Padding(
        padding: const EdgeInsets.only(bottom: 18),
        child: Container(
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            color: p.surface.withOpacity(p.isDark ? 0.85 : 0.98),
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: p.borderSubtle),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.fromLTRB(18, 16, 12, 16),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      p.primary.withOpacity(p.isDark ? 0.16 : 0.08),
                      p.accent.withOpacity(p.isDark ? 0.08 : 0.04),
                    ],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                group.productName,
                                style: TextStyle(
                                  color: p.textPrimary,
                                  fontSize: 16.5,
                                  fontWeight: FontWeight.w700,
                                  letterSpacing: -0.2,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                'Genel Ortalama (Aritmetik Ortalama)',
                                style: TextStyle(
                                  color: p.textMuted,
                                  fontSize: 11.5,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            gradient: p.buttonGradient,
                            borderRadius: BorderRadius.circular(99),
                          ),
                          child: Text(
                            '${summary.simpleAverageUnitNetGrams.truncate()} g',
                            style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w800,
                              color: Colors.white,
                              fontFeatures: [FontFeature.tabularFigures()],
                            ),
                          ),
                        ),
                        const SizedBox(width: 4),
                        IconButton(
                          tooltip: '${group.productName} listesini sil',
                          onPressed: () =>
                              _removeProductGroup(group.productName),
                          icon: Icon(
                            Icons.delete_outline,
                            color: p.textMuted,
                            size: 20,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    Wrap(
                      spacing: 20,
                      runSpacing: 10,
                      children: [
                        _cleanMetric(p, 'Palet', '${summary.palletCount}'),
                        _cleanMetric(p, 'Koli', '${summary.totalKoli}'),
                        _cleanMetric(p, 'Adet', '${summary.totalAdet}'),
                        _cleanMetric(
                          p,
                          'Toplam Net',
                          '${summary.totalNetWeightKg.truncate()} kg',
                        ),
                        _cleanMetric(
                          p,
                          'Ort. Palet',
                          '${summary.averagePalletNetKg.truncate()} kg',
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              Divider(height: 1, color: p.borderSubtle),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${group.productName} — Eklenen Paletler (${group.entries.length})',
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                        color: p.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 8),
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: DataTable(
                        columnSpacing: 18,
                        horizontalMargin: 4,
                        headingRowHeight: 38,
                        dataRowMinHeight: 42,
                        dataRowMaxHeight: 48,
                        dividerThickness: 0.6,
                        headingTextStyle: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: p.textMuted,
                        ),
                        dataTextStyle: TextStyle(
                          fontSize: 13,
                          color: p.textPrimary,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                        columns: const [
                          DataColumn(label: Text('#')),
                          DataColumn(label: Text('Koli'), numeric: true),
                          DataColumn(label: Text('Adet'), numeric: true),
                          DataColumn(label: Text('Çıkan (kg)'), numeric: true),
                          DataColumn(label: Text('Transpalet'), numeric: true),
                          DataColumn(label: Text('Palet D.'), numeric: true),
                          DataColumn(label: Text('Dara'), numeric: true),
                          DataColumn(label: Text('Koli/Tava'), numeric: true),
                          DataColumn(label: Text('Etiket'), numeric: true),
                          DataColumn(label: Text('Net (kg)'), numeric: true),
                          DataColumn(label: Text('1 Adet (g)'), numeric: true),
                          DataColumn(label: Text('Sil')),
                        ],
                        rows: List.generate(group.entries.length, (index) {
                          final e = group.entries[index];
                          return DataRow(
                            cells: [
                              DataCell(
                                Text(
                                  '${index + 1}',
                                  style: TextStyle(color: p.textMuted),
                                ),
                              ),
                              DataCell(Text('${e.koli}')),
                              DataCell(Text('${e.adet}')),
                              DataCell(Text(_fmtFullWeight(e.grossWeight))),
                              DataCell(Text(_fmtFullWeight(e.transpaletTare))),
                              DataCell(Text(_fmtFullWeight(e.palletTare))),
                              DataCell(Text(_fmtFullWeight(e.jarLidTare))),
                              DataCell(Text(_fmtFullWeight(e.koliTavaTare))),
                              DataCell(Text(_fmtFullWeight(e.labelTare))),
                              DataCell(
                                Text(
                                  _fmtFullWeight(e.netWeightKg),
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                              DataCell(
                                Text(
                                  '${_fmtFullWeight(e.unitNetWeightGrams)} g',
                                  style: TextStyle(
                                    fontWeight: FontWeight.w700,
                                    color: p.accent,
                                  ),
                                ),
                              ),
                              DataCell(
                                IconButton(
                                  icon: const Icon(
                                    Icons.delete_outline,
                                    size: 18,
                                  ),
                                  color: p.danger,
                                  onPressed: () => _removeEntry(e.id),
                                ),
                              ),
                            ],
                          );
                        }),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Divider(height: 1, color: p.borderSubtle),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Icon(Icons.functions_rounded, size: 17, color: p.accent),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'Palet Ortalaması: ${summary.sumUnitNetGrams.truncate()} g ÷ ${summary.palletCount} palet',
                            style: TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w500,
                              color: p.textSecondary,
                            ),
                          ),
                        ),
                        Text(
                          '${summary.simpleAverageUnitNetGrams.truncate()} g',
                          style: TextStyle(
                            fontSize: 16.5,
                            fontWeight: FontWeight.w800,
                            color: p.accent,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      );
    }).toList();
  }

  Widget _cleanMetric(CosmicPalette p, String label, String value) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: 11,
            color: p.textMuted,
            fontWeight: FontWeight.w500,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          value,
          style: TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w700,
            color: p.textPrimary,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
      ],
    );
  }

  Widget _numField({
    required TextEditingController controller,
    required String label,
    String? suffix,
    IconData? prefixIcon,
    FocusNode? focusNode,
    TextInputAction? textInputAction,
    ValueChanged<String>? onSubmitted,
    double fontSize = 14.5,
    bool isInteger = false,
    bool emphasized = false,
    ValueChanged<String>? onChanged,
  }) {
    final p = context.cosmic;
    return TextField(
      controller: controller,
      focusNode: focusNode,
      onChanged: onChanged,
      onSubmitted: onSubmitted,
      textInputAction: textInputAction,
      keyboardType: TextInputType.numberWithOptions(decimal: !isInteger),
      style: TextStyle(
        fontSize: fontSize,
        color: p.textPrimary,
        fontWeight: emphasized ? FontWeight.w700 : FontWeight.w600,
        fontFeatures: const [FontFeature.tabularFigures()],
      ),
      decoration: InputDecoration(
        labelText: label,
        suffixText: suffix,
        prefixIcon: prefixIcon != null ? Icon(prefixIcon, size: 18) : null,
        fillColor: emphasized ? p.surfaceElevated : p.inputFill,
        enabledBorder: emphasized
            ? OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: BorderSide(
                  color: p.primary.withOpacity(0.35),
                  width: 1.1,
                ),
              )
            : null,
      ),
    );
  }
}

class _HelvaProductPickerSheet extends StatefulWidget {
  final List<HelvaProductPreset> products;
  final String selectedName;
  final VoidCallback onNewProduct;
  final ValueChanged<HelvaProductPreset> onEditProduct;
  final ValueChanged<HelvaProductPreset> onDeleteProduct;

  const _HelvaProductPickerSheet({
    required this.products,
    required this.selectedName,
    required this.onNewProduct,
    required this.onEditProduct,
    required this.onDeleteProduct,
  });

  @override
  State<_HelvaProductPickerSheet> createState() =>
      _HelvaProductPickerSheetState();
}

class _HelvaProductPickerSheetState extends State<_HelvaProductPickerSheet> {
  final TextEditingController _searchCtrl = TextEditingController();
  late List<HelvaProductPreset> _localProducts;
  String _query = '';

  @override
  void initState() {
    super.initState();
    _localProducts = List<HelvaProductPreset>.from(widget.products);
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  List<HelvaProductPreset> get _filtered {
    final q = _query.trim().toLowerCase();
    if (q.isEmpty) return _localProducts;
    return _localProducts
        .where((item) => item.name.toLowerCase().contains(q))
        .toList();
  }

  void _handleDelete(HelvaProductPreset item) {
    if (_localProducts.length <= 1) return;
    setState(() {
      _localProducts.removeWhere(
        (p) => p.name.toLowerCase() == item.name.toLowerCase(),
      );
    });
    widget.onDeleteProduct(item);
  }

  @override
  Widget build(BuildContext context) {
    final p = context.cosmic;
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;
    final items = _filtered;

    return Padding(
      padding: EdgeInsets.only(bottom: bottomInset),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(context).size.height * 0.82,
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
              const SizedBox(height: 16),
              Row(
                children: [
                  Icon(Icons.inventory_2_outlined, size: 20, color: p.accent),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Helva Ürünleri (${_localProducts.length})',
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                        color: p.textPrimary,
                      ),
                    ),
                  ),
                  TextButton.icon(
                    onPressed: () {
                      Navigator.of(context).pop();
                      widget.onNewProduct();
                    },
                    style: TextButton.styleFrom(
                      foregroundColor: p.accent,
                      visualDensity: VisualDensity.compact,
                    ),
                    icon: const Icon(Icons.add_rounded, size: 18),
                    label: const Text(
                      'Yeni Ürün',
                      style: TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
                  IconButton(
                    visualDensity: VisualDensity.compact,
                    onPressed: () => Navigator.of(context).pop(),
                    icon: Icon(Icons.close_rounded, color: p.textMuted),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _searchCtrl,
                onChanged: (v) => setState(() => _query = v),
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                  color: p.textPrimary,
                ),
                decoration: InputDecoration(
                  hintText: 'Helva ürünü ara (Serel, Migros, T.K, Hun...)...',
                  prefixIcon: const Icon(Icons.search_rounded, size: 20),
                  suffixIcon: _query.isNotEmpty
                      ? IconButton(
                          icon: const Icon(Icons.close_rounded, size: 18),
                          onPressed: () {
                            _searchCtrl.clear();
                            setState(() => _query = '');
                          },
                        )
                      : null,
                ),
              ),
              const SizedBox(height: 12),
              Flexible(
                child: items.isEmpty
                    ? Padding(
                        padding: const EdgeInsets.symmetric(vertical: 28),
                        child: Center(
                          child: Text(
                            'Aramaya uygun helva ürünü bulunamadı.',
                            style: TextStyle(color: p.textMuted, fontSize: 13.5),
                          ),
                        ),
                      )
                    : ListView.separated(
                        shrinkWrap: true,
                        itemCount: items.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 8),
                        itemBuilder: (context, index) {
                          final item = items[index];
                          final selected = item.name == widget.selectedName;
                          return InkWell(
                            onTap: () => Navigator.of(context).pop(item),
                            borderRadius: BorderRadius.circular(16),
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 11,
                              ),
                              decoration: BoxDecoration(
                                color: selected
                                    ? p.primary
                                        .withOpacity(p.isDark ? 0.16 : 0.09)
                                    : p.surfaceElevated.withOpacity(0.55),
                                borderRadius: BorderRadius.circular(16),
                                border: Border.all(
                                  color: selected ? p.accent : p.borderSubtle,
                                  width: selected ? 1.4 : 1,
                                ),
                              ),
                              child: Row(
                                children: [
                                  Container(
                                    width: 34,
                                    height: 34,
                                    decoration: BoxDecoration(
                                      gradient:
                                          selected ? p.buttonGradient : null,
                                      color: selected
                                          ? null
                                          : p.primary.withOpacity(0.12),
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                    child: Icon(
                                      selected
                                          ? Icons.check_rounded
                                          : Icons.inventory_2_outlined,
                                      size: 17,
                                      color:
                                          selected ? Colors.white : p.accent,
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          item.name,
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(
                                            fontSize: 14,
                                            fontWeight: FontWeight.w700,
                                            color: p.textPrimary,
                                          ),
                                        ),
                                        const SizedBox(height: 2),
                                        Text(
                                          '${item.standardKoli} koli × ${item.unitsPerKoli} (${item.standardAdet} adet) · '
                                          'Dara ${item.daraPerUnitGrams}g · Koli ${item.koliPerKoliKg}kg · Etiket ${item.labelPerUnitGrams}g',
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(
                                            fontSize: 11,
                                            color: p.textMuted,
                                            fontFeatures: const [
                                              FontFeature.tabularFigures()
                                            ],
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  IconButton(
                                    tooltip: 'Düzenle',
                                    visualDensity: VisualDensity.compact,
                                    onPressed: () {
                                      Navigator.of(context).pop();
                                      widget.onEditProduct(item);
                                    },
                                    icon: Icon(
                                      Icons.edit_outlined,
                                      size: 18,
                                      color: p.accent,
                                    ),
                                  ),
                                  if (_localProducts.length > 1)
                                    IconButton(
                                      tooltip: 'Sil',
                                      visualDensity: VisualDensity.compact,
                                      onPressed: () => _handleDelete(item),
                                      icon: Icon(
                                        Icons.delete_outline_rounded,
                                        size: 18,
                                        color: p.danger,
                                      ),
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
        ),
      ),
    );
  }
}

class _HelvaProductEditorSheet extends StatefulWidget {
  final HelvaProductPreset? existing;

  const _HelvaProductEditorSheet({this.existing});

  @override
  State<_HelvaProductEditorSheet> createState() =>
      _HelvaProductEditorSheetState();
}

class _HelvaProductEditorSheetState extends State<_HelvaProductEditorSheet> {
  late final TextEditingController _nameCtrl;
  late final TextEditingController _stdKoliCtrl;
  late final TextEditingController _unitsPerKoliCtrl;
  late final TextEditingController _daraCtrl;
  late final TextEditingController _koliCtrl;
  late final TextEditingController _labelCtrl;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    _nameCtrl = TextEditingController(text: e?.name ?? '');
    _stdKoliCtrl = TextEditingController(text: '${e?.standardKoli ?? 108}');
    _unitsPerKoliCtrl = TextEditingController(text: '${e?.unitsPerKoli ?? 12}');
    _daraCtrl = TextEditingController(
      text: e != null ? '${e.daraPerUnitGrams}' : '',
    );
    _koliCtrl = TextEditingController(
      text: e != null ? '${e.koliPerKoliKg}' : '',
    );
    _labelCtrl = TextEditingController(
      text: e != null ? '${e.labelPerUnitGrams}' : '',
    );
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _stdKoliCtrl.dispose();
    _unitsPerKoliCtrl.dispose();
    _daraCtrl.dispose();
    _koliCtrl.dispose();
    _labelCtrl.dispose();
    super.dispose();
  }

  double _parseDouble(String text) {
    final normalized = text.trim().replaceAll(',', '.');
    return double.tryParse(normalized) ?? 0.0;
  }

  int _parseInt(String text, {int fallback = 1}) {
    final v = int.tryParse(text.trim()) ?? fallback;
    return v < 1 ? fallback : v;
  }

  void _save() {
    final name = _nameCtrl.text.trim();
    if (name.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Lütfen ürün adını girin.')),
      );
      return;
    }
    Navigator.of(context).pop(
      HelvaProductPreset(
        name: name,
        standardKoli: _parseInt(_stdKoliCtrl.text, fallback: 108),
        unitsPerKoli: _parseInt(_unitsPerKoliCtrl.text, fallback: 12),
        daraPerUnitGrams: _parseDouble(_daraCtrl.text),
        koliPerKoliKg: _parseDouble(_koliCtrl.text),
        labelPerUnitGrams: _parseDouble(_labelCtrl.text),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = context.cosmic;
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;
    final isEdit = widget.existing != null;

    return Padding(
      padding: EdgeInsets.only(bottom: bottomInset),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
        decoration: BoxDecoration(
          color: p.surface,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
          border: Border(top: BorderSide(color: p.borderSubtle)),
        ),
        child: SafeArea(
          top: false,
          child: SingleChildScrollView(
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
                    Icon(
                      isEdit ? Icons.edit_outlined : Icons.add_box_outlined,
                      size: 20,
                      color: p.accent,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        isEdit ? 'Helva Ürününü Düzenle' : 'Yeni Helva Ürünü',
                        style: TextStyle(
                          fontSize: 16.5,
                          fontWeight: FontWeight.w700,
                          color: p.textPrimary,
                        ),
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
                TextField(
                  controller: _nameCtrl,
                  style: TextStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w600,
                    color: p.textPrimary,
                  ),
                  decoration: const InputDecoration(
                    labelText: 'Marka / Ürün Adı',
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _stdKoliCtrl,
                        keyboardType: TextInputType.number,
                        style: TextStyle(
                          fontSize: 14.5,
                          fontWeight: FontWeight.w600,
                          color: p.textPrimary,
                        ),
                        decoration: const InputDecoration(
                          labelText: 'Std. Koli',
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextField(
                        controller: _unitsPerKoliCtrl,
                        keyboardType: TextInputType.number,
                        style: TextStyle(
                          fontSize: 14.5,
                          fontWeight: FontWeight.w600,
                          color: p.textPrimary,
                        ),
                        decoration: const InputDecoration(
                          labelText: 'Koli İçi Adet',
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _daraCtrl,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        style: TextStyle(
                          fontSize: 14.5,
                          fontWeight: FontWeight.w600,
                          color: p.textPrimary,
                        ),
                        decoration: const InputDecoration(
                          labelText: 'Birim Dara',
                          suffixText: 'g',
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextField(
                        controller: _koliCtrl,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        style: TextStyle(
                          fontSize: 14.5,
                          fontWeight: FontWeight.w600,
                          color: p.textPrimary,
                        ),
                        decoration: const InputDecoration(
                          labelText: 'Birim Koli',
                          suffixText: 'kg',
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: _labelCtrl,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  style: TextStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w600,
                    color: p.textPrimary,
                  ),
                  decoration: const InputDecoration(
                    labelText: 'Birim Etiket / Garanti Bandı',
                    suffixText: 'g',
                  ),
                ),
                const SizedBox(height: 16),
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
                      onPressed: _save,
                      icon: const Icon(Icons.check_rounded, size: 20),
                      label: Text(
                        isEdit ? 'Değişiklikleri Kaydet' : 'Ürünü Ekle',
                        style: const TextStyle(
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
      ),
    );
  }
}
