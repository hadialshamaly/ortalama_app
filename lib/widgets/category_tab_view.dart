import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/pallet_models.dart';
import '../theme/app_themes.dart';
import 'partial_tare_calculator_sheet.dart';
import 'saved_products_sheet.dart';

const String kTenekeCategoryId = 'teneke';

class CategoryDef {
  final String id;
  final String title;

  const CategoryDef({required this.id, required this.title});

  bool get isPermanent => id == kTenekeCategoryId;

  Map<String, dynamic> toJson() => {'id': id, 'title': title};

  factory CategoryDef.fromJson(Map<String, dynamic> json) {
    return CategoryDef(
      id: (json['id'] ?? '') as String,
      title: (json['title'] ?? '') as String,
    );
  }
}

const List<CategoryDef> kCategories = [
  CategoryDef(id: 'recel', title: 'Reçel'),
  CategoryDef(id: 'tahin', title: 'Tahin'),
  CategoryDef(id: 'pekmez', title: 'Pekmez'),
  CategoryDef(id: 'helva', title: 'Helva'),
  CategoryDef(id: 'nar_sosu', title: 'Nar Sosu'),
  CategoryDef(id: 'nar_eksisi', title: 'Nar Ekşisi'),
  CategoryDef(id: kTenekeCategoryId, title: 'Teneke'),
];

class CategoryTabView extends StatefulWidget {
  final CategoryDef category;

  const CategoryTabView({super.key, required this.category});

  @override
  State<CategoryTabView> createState() => _CategoryTabViewState();
}

class _CategoryTabViewState extends State<CategoryTabView>
    with AutomaticKeepAliveClientMixin {
  String get _prefsConfigKey => 'cat_${widget.category.id}_config_v1';
  String get _prefsProductsKey => 'cat_${widget.category.id}_products_v1';
  String get _prefsEntriesKey => 'cat_${widget.category.id}_entries_v1';

  @override
  bool get wantKeepAlive => true;

  PalletConfig _config = const PalletConfig(
    marka: '',
    partiNo: '',
    standardKoli: 108,
    unitsPerKoli: 12,
    transpaletTare: 435.0,
    koliTavaTare: 4.96,
    shrinkTare: 3.45,
    labelTare: 0.68,
    otherTare: 0.0,
  );

  final List<SavedProduct> _savedProducts = [];
  final List<PalletEntry> _entries = [];
  bool _configExpanded = true;
  bool _adetManuallyEdited = false;
  PartialTareApplyResult? _lastPartialUnitSpec;
  Timer? _autoProportionalTimer;
  bool _autoProportionalPending = false;

  static const Duration _autoProportionalDelay = Duration(milliseconds: 2500);

  late final TextEditingController _markaCtrl;
  late final TextEditingController _stdKoliCtrl;
  late final TextEditingController _unitsPerKoliCtrl;
  late final TextEditingController _transpaletCtrl;
  late final TextEditingController _cfgKoliTavaCtrl;
  late final TextEditingController _cfgShrinkCtrl;
  late final TextEditingController _cfgLabelCtrl;
  late final TextEditingController _cfgOtherCtrl;

  late final TextEditingController _koliCtrl;
  late final TextEditingController _adetCtrl;
  late final TextEditingController _grossCtrl;
  late final TextEditingController _palletTareCtrl;
  late final TextEditingController _jarLidCtrl;
  late final TextEditingController _rowKoliTavaCtrl;
  late final TextEditingController _rowShrinkCtrl;
  late final TextEditingController _rowLabelCtrl;
  late final TextEditingController _rowOtherCtrl;

  late final FocusNode _grossFocus;
  late final FocusNode _palletTareFocus;

  @override
  void initState() {
    super.initState();
    _markaCtrl = TextEditingController(text: _config.marka);
    _stdKoliCtrl = TextEditingController(text: '${_config.standardKoli}');
    _unitsPerKoliCtrl = TextEditingController(text: '${_config.unitsPerKoli}');
    _transpaletCtrl =
        TextEditingController(text: _fmtInput(_config.transpaletTare));
    _cfgKoliTavaCtrl =
        TextEditingController(text: _fmtInput(_config.koliTavaTare));
    _cfgShrinkCtrl = TextEditingController(text: _fmtInput(_config.shrinkTare));
    _cfgLabelCtrl = TextEditingController(text: _fmtInput(_config.labelTare));
    _cfgOtherCtrl = TextEditingController(text: _fmtInput(_config.otherTare));

    _koliCtrl = TextEditingController(text: '${_config.standardKoli}');
    _adetCtrl = TextEditingController(text: '${_config.standardAdet}');
    _grossCtrl = TextEditingController();
    _palletTareCtrl = TextEditingController();
    _jarLidCtrl = TextEditingController();
    _rowKoliTavaCtrl =
        TextEditingController(text: _fmtInput(_config.koliTavaTare));
    _rowShrinkCtrl = TextEditingController(text: _fmtInput(_config.shrinkTare));
    _rowLabelCtrl = TextEditingController(text: _fmtInput(_config.labelTare));
    _rowOtherCtrl = TextEditingController(text: _fmtInput(_config.otherTare));

    _grossFocus = FocusNode();
    _palletTareFocus = FocusNode();

    _loadSavedData();
  }

  @override
  void dispose() {
    _autoProportionalTimer?.cancel();
    for (final c in [
      _markaCtrl,
      _stdKoliCtrl,
      _unitsPerKoliCtrl,
      _transpaletCtrl,
      _cfgKoliTavaCtrl,
      _cfgShrinkCtrl,
      _cfgLabelCtrl,
      _cfgOtherCtrl,
      _koliCtrl,
      _adetCtrl,
      _grossCtrl,
      _palletTareCtrl,
      _jarLidCtrl,
      _rowKoliTavaCtrl,
      _rowShrinkCtrl,
      _rowLabelCtrl,
      _rowOtherCtrl,
    ]) {
      c.dispose();
    }
    _grossFocus.dispose();
    _palletTareFocus.dispose();
    super.dispose();
  }

  Future<void> _loadSavedData() async {
    final prefs = await SharedPreferences.getInstance();
    final configRaw = prefs.getString(_prefsConfigKey);
    final productsRaw = prefs.getString(_prefsProductsKey);
    final entriesRaw = prefs.getString(_prefsEntriesKey);

    if (!mounted) return;
    setState(() {
      if (configRaw != null && configRaw.isNotEmpty) {
        final decoded = jsonDecode(configRaw) as Map<String, dynamic>;
        final saved = SavedProduct.fromJson(decoded);
        _config = saved.toConfig();
        _markaCtrl.text = saved.marka;
        _stdKoliCtrl.text = '${saved.standardKoli}';
        _unitsPerKoliCtrl.text = '${saved.unitsPerKoli}';
        _transpaletCtrl.text = _fmtInput(saved.transpaletTare);
        _cfgKoliTavaCtrl.text = _fmtInput(saved.koliTavaTare);
        _cfgShrinkCtrl.text = _fmtInput(saved.shrinkTare);
        _cfgLabelCtrl.text = _fmtInput(saved.labelTare);
        _cfgOtherCtrl.text = _fmtInput(saved.otherTare);
        _koliCtrl.text = '${saved.standardKoli}';
        _adetCtrl.text = '${saved.standardKoli * saved.unitsPerKoli}';
        if (saved.lastJarLidTare > 0) {
          _jarLidCtrl.text = _fmtInput(saved.lastJarLidTare);
        }
        _syncRowTaresToConfig();
      }
      if (productsRaw != null && productsRaw.isNotEmpty) {
        final decoded = jsonDecode(productsRaw) as List<dynamic>;
        _savedProducts
          ..clear()
          ..addAll(
            decoded
                .map((e) => SavedProduct.fromJson(e as Map<String, dynamic>)),
          );
      }
      if (entriesRaw != null && entriesRaw.isNotEmpty) {
        final decoded = jsonDecode(entriesRaw) as List<dynamic>;
        _entries
          ..clear()
          ..addAll(
            decoded.map((e) => PalletEntry.fromJson(e as Map<String, dynamic>)),
          );
      }
    });
  }

  Future<void> _persistConfig() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = SavedProduct.fromConfig(
      _config,
      lastJarLidTare: _parseDouble(_jarLidCtrl.text),
    );
    await prefs.setString(_prefsConfigKey, jsonEncode(saved.toJson()));
  }

  Future<void> _persistProducts() async {
    final prefs = await SharedPreferences.getInstance();
    final encoded = jsonEncode(_savedProducts.map((e) => e.toJson()).toList());
    await prefs.setString(_prefsProductsKey, encoded);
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

  String _fmtTableNum(double v) {
    final rounded = double.parse(v.toStringAsFixed(2));
    if (rounded == rounded.roundToDouble()) {
      return rounded.toInt().toString();
    }
    return rounded.toString();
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
    return currentKoli > 0 && currentKoli == _config.standardKoli;
  }

  void _onConfigChanged() {
    final wasFull = _isFullPallet;
    setState(() {
      _config = PalletConfig(
        marka: _markaCtrl.text.trim(),
        standardKoli: _parseInt(_stdKoliCtrl.text, fallback: 1).clamp(1, 99999),
        unitsPerKoli:
            _parseInt(_unitsPerKoliCtrl.text, fallback: 1).clamp(1, 99999),
        transpaletTare: _parseDouble(_transpaletCtrl.text),
        koliTavaTare: _parseDouble(_cfgKoliTavaCtrl.text),
        shrinkTare: _parseDouble(_cfgShrinkCtrl.text),
        labelTare: _parseDouble(_cfgLabelCtrl.text),
        otherTare: _parseDouble(_cfgOtherCtrl.text),
      );

      if (_isFullPallet || wasFull) {
        _syncRowTaresToConfig();
      }
      if (!_adetManuallyEdited) {
        final koli = _parseInt(_koliCtrl.text);
        _adetCtrl.text = '${koli * _config.unitsPerKoli}';
      }
    });
    _persistConfig();
  }

  void _syncRowTaresToConfig() {
    _rowKoliTavaCtrl.text = _fmtInput(_config.koliTavaTare);
    _rowShrinkCtrl.text = _fmtInput(_config.shrinkTare);
    _rowLabelCtrl.text = _fmtInput(_config.labelTare);
    _rowOtherCtrl.text = _fmtInput(_config.otherTare);
  }

  void _saveCurrentProduct({bool showFeedback = false}) {
    final name = _config.marka.trim();
    if (name.isEmpty) {
      if (showFeedback) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Kaydetmek için önce "Marka / Ürün" adını girin.'),
          ),
        );
      }
      return;
    }

    final product = SavedProduct.fromConfig(
      _config,
      lastJarLidTare: _parseDouble(_jarLidCtrl.text),
    );

    setState(() {
      final idx = _savedProducts.indexWhere(
        (p) => p.marka.toLowerCase() == name.toLowerCase(),
      );
      if (idx >= 0) {
        _savedProducts[idx] = product;
      } else {
        _savedProducts.insert(0, product);
      }
    });
    _persistProducts();

    if (showFeedback) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('"$name" ürünleri arasına kaydedildi.')),
      );
    }
  }

  void _selectSavedProduct(SavedProduct product) {
    setState(() {
      _config = product.toConfig();
      _markaCtrl.text = product.marka;
      _stdKoliCtrl.text = '${product.standardKoli}';
      _unitsPerKoliCtrl.text = '${product.unitsPerKoli}';
      _transpaletCtrl.text = _fmtInput(product.transpaletTare);
      _cfgKoliTavaCtrl.text = _fmtInput(product.koliTavaTare);
      _cfgShrinkCtrl.text = _fmtInput(product.shrinkTare);
      _cfgLabelCtrl.text = _fmtInput(product.labelTare);
      _cfgOtherCtrl.text = _fmtInput(product.otherTare);

      _adetManuallyEdited = false;
      _lastPartialUnitSpec = null;
      _cancelAutoProportional();
      _koliCtrl.text = '${product.standardKoli}';
      _adetCtrl.text = '${product.standardKoli * product.unitsPerKoli}';
      _jarLidCtrl.text = product.lastJarLidTare > 0
          ? _fmtInput(product.lastJarLidTare)
          : '';
      _configExpanded = false;
      _syncRowTaresToConfig();
    });
    _persistConfig();
    _grossFocus.requestFocus();
  }

  void _deleteSavedProduct(SavedProduct product) {
    setState(() {
      _savedProducts.removeWhere(
        (p) => p.marka.toLowerCase() == product.marka.toLowerCase(),
      );
    });
    _persistProducts();
  }

  void _startNewProduct() {
    setState(() {
      _markaCtrl.clear();
      _jarLidCtrl.clear();
      _grossCtrl.clear();
      _palletTareCtrl.clear();
      _config = _config.copyWith(marka: '', partiNo: '');
      _configExpanded = true;
    });
  }

  void _cancelAutoProportional() {
    _autoProportionalTimer?.cancel();
    _autoProportionalTimer = null;
    _autoProportionalPending = false;
  }

  void _scheduleAutoProportionalIfPartial() {
    _cancelAutoProportional();
    final koli = _parseInt(_koliCtrl.text);
    final adet = _parseInt(_adetCtrl.text);
    if (koli <= 0 || koli >= _config.standardKoli || adet <= 0) {
      return;
    }

    _autoProportionalPending = true;
    _autoProportionalTimer = Timer(_autoProportionalDelay, () {
      if (!mounted) return;
      final currentKoli = _parseInt(_koliCtrl.text);
      final currentAdet = _parseInt(_adetCtrl.text);
      if (currentKoli > 0 &&
          currentKoli < _config.standardKoli &&
          currentAdet > 0) {
        _applyProportionalTares();
      } else {
        setState(() {
          _autoProportionalPending = false;
        });
      }
    });
  }

  void _onKoliChanged(String value) {
    setState(() {
      final koli = _parseInt(value);
      if (!_adetManuallyEdited) {
        _adetCtrl.text = '${koli * _config.unitsPerKoli}';
      }
      if (koli == _config.standardKoli && _config.standardKoli > 0) {
        _lastPartialUnitSpec = null;
        _cancelAutoProportional();
        _syncRowTaresToConfig();
      } else {
        _scheduleAutoProportionalIfPartial();
      }
    });
  }

  void _onAdetChanged(String value) {
    setState(() {
      _adetManuallyEdited = true;
      _scheduleAutoProportionalIfPartial();
    });
  }

  String _fmtCalculatedTare(double v) {
    if (v == 0) return '0';
    if (v > 0 && v < 0.01) {
      return v.toStringAsFixed(3);
    }
    return v.toStringAsFixed(2);
  }

  void _applyProportionalTares() {
    _cancelAutoProportional();
    final adet = _parseInt(_adetCtrl.text);
    final stdAdet = _config.standardAdet;
    if (stdAdet <= 0 || adet <= 0) {
      setState(() {});
      return;
    }

    final ratio = adet / stdAdet;
    setState(() {
      _lastPartialUnitSpec = null;
      _rowKoliTavaCtrl.text = (_config.koliTavaTare * ratio).toStringAsFixed(2);
      _rowShrinkCtrl.text = (_config.shrinkTare * ratio).toStringAsFixed(2);
      _rowLabelCtrl.text = (_config.labelTare * ratio).toStringAsFixed(2);
      _rowOtherCtrl.text = (_config.otherTare * ratio).toStringAsFixed(2);
    });
  }

  Future<void> _openPartialUnitCalculator() async {
    setState(() {
      _cancelAutoProportional();
    });
    final koli = _parseInt(_koliCtrl.text);
    final adet = _parseInt(_adetCtrl.text);
    final result = await showPartialTareCalculatorSheet(
      context: context,
      categoryId: widget.category.id,
      categoryTitle: widget.category.title,
      activeMarka: _config.marka,
      koli: koli,
      adet: adet,
      previousSpec: _lastPartialUnitSpec,
    );

    if (!mounted || result == null) return;
    setState(() {
      _lastPartialUnitSpec = result;
      _rowKoliTavaCtrl.text =
          _fmtCalculatedTare(result.calculation.koliTavaTare);
      _rowShrinkCtrl.text =
          result.isCarton ? '0' : _fmtCalculatedTare(result.calculation.shrinkTare);
      _rowLabelCtrl.text = _fmtCalculatedTare(result.calculation.labelTare);
      _rowOtherCtrl.text = _fmtCalculatedTare(result.calculation.otherTare);
    });
  }

  PalletEntry _buildCurrentPreview() {
    final koli = _parseInt(_koliCtrl.text);
    final adet = _parseInt(_adetCtrl.text);
    final isFull = _isFullPallet;

    return PalletEntry(
      id: DateTime.now().microsecondsSinceEpoch.toString(),
      marka: _config.marka,
      koli: koli,
      adet: adet,
      grossWeight: _parseDouble(_grossCtrl.text),
      transpaletTare: _config.transpaletTare,
      palletTare: _parseDouble(_palletTareCtrl.text),
      jarLidTare: _parseDouble(_jarLidCtrl.text),
      koliTavaTare:
          isFull ? _config.koliTavaTare : _parseDouble(_rowKoliTavaCtrl.text),
      shrinkTare:
          isFull ? _config.shrinkTare : _parseDouble(_rowShrinkCtrl.text),
      labelTare:
          isFull ? _config.labelTare : _parseDouble(_rowLabelCtrl.text),
      otherTare:
          isFull ? _config.otherTare : _parseDouble(_rowOtherCtrl.text),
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

    if (_config.marka.trim().isNotEmpty) {
      _saveCurrentProduct();
    }

    setState(() {
      _entries.add(preview);
      _grossCtrl.clear();
      _palletTareCtrl.clear();
      _adetManuallyEdited = false;
      _lastPartialUnitSpec = null;
      _cancelAutoProportional();
      _koliCtrl.text = '${_config.standardKoli}';
      _adetCtrl.text = '${_config.standardAdet}';
      _syncRowTaresToConfig();
    });
    _persistEntries();
    _persistConfig();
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
            _buildProductConfigSection(p),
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
                        horizontal: 16, vertical: 10),
                  ),
                  icon: const Icon(Icons.delete_sweep_outlined, size: 18),
                  label: Text(
                    '${widget.category.title} Listesini Temizle',
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildProductConfigSection(CosmicPalette p) {
    final activeName = _config.marka.trim().toLowerCase();
    final selectedProduct = _savedProducts.cast<SavedProduct?>().firstWhere(
          (item) => item!.marka.toLowerCase() == activeName,
          orElse: () => null,
        );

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
          if (_savedProducts.isNotEmpty) ...[
            Row(
              children: [
                Expanded(
                  child: InkWell(
                    onTap: () => showSavedProductsSheet(
                      context: context,
                      products: _savedProducts,
                      activeProductName: _config.marka,
                      onSelectProduct: _selectSavedProduct,
                      onDeleteProduct: _deleteSavedProduct,
                      onNewProduct: _startNewProduct,
                    ),
                    borderRadius: BorderRadius.circular(14),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 14, vertical: 11),
                      decoration: BoxDecoration(
                        color: p.inputFill,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: p.borderSubtle),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            Icons.inventory_2_outlined,
                            size: 18,
                            color: p.accent,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Kayıtlı Ürünler (${_savedProducts.length})',
                                  style: TextStyle(
                                    fontSize: 10.5,
                                    fontWeight: FontWeight.w600,
                                    color: p.textMuted,
                                  ),
                                ),
                                const SizedBox(height: 1),
                                Text(
                                  selectedProduct != null
                                      ? '${selectedProduct.marka} (${selectedProduct.standardKoli} koli)'
                                      : 'Kayıtlı ürünlerden seçin...',
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w600,
                                    color: selectedProduct != null
                                        ? p.textPrimary
                                        : p.textMuted,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Icon(
                            Icons.unfold_more_rounded,
                            size: 20,
                            color: p.textMuted,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 6),
                IconButton(
                  tooltip: 'Yeni Ürün',
                  onPressed: _startNewProduct,
                  icon: Icon(
                    Icons.add_circle_outline,
                    color: p.accent,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
          ],
          InkWell(
            onTap: () => setState(() => _configExpanded = !_configExpanded),
            borderRadius: BorderRadius.circular(12),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 2),
              child: Row(
                children: [
                  Container(
                    width: 34,
                    height: 34,
                    decoration: BoxDecoration(
                      color: p.primary.withOpacity(0.14),
                      borderRadius: BorderRadius.circular(11),
                    ),
                    child: Icon(Icons.tune_rounded, size: 18, color: p.accent),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _config.marka.isNotEmpty
                              ? '${_config.marka} • Sabit Daralar'
                              : 'Ürün & Sabit Daralar',
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 14.5,
                            fontWeight: FontWeight.w700,
                            color: p.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '${_config.standardKoli} koli · ${_config.standardAdet} adet · Transpalet ${_fmtTableNum(_config.transpaletTare)} kg',
                          overflow: TextOverflow.ellipsis,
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
                    tooltip: 'Ürünü Kaydet',
                    onPressed: () => _saveCurrentProduct(showFeedback: true),
                    icon: Icon(
                      Icons.bookmark_add_outlined,
                      size: 20,
                      color: p.accent,
                    ),
                  ),
                  Icon(
                    _configExpanded
                        ? Icons.keyboard_arrow_up_rounded
                        : Icons.keyboard_arrow_down_rounded,
                    color: p.textMuted,
                  ),
                ],
              ),
            ),
          ),
          AnimatedCrossFade(
            firstChild: const SizedBox.shrink(),
            secondChild: Padding(
              padding: const EdgeInsets.only(top: 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _numField(
                    controller: _markaCtrl,
                    label: 'Marka / Ürün',
                    isText: true,
                    onChanged: (_) => _onConfigChanged(),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: _numField(
                          controller: _stdKoliCtrl,
                          label: 'Std. Koli',
                          isInteger: true,
                          onChanged: (_) => _onConfigChanged(),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _numField(
                          controller: _unitsPerKoliCtrl,
                          label: 'Koli İçi',
                          isInteger: true,
                          onChanged: (_) => _onConfigChanged(),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _numField(
                          controller: _transpaletCtrl,
                          label: 'Transpalet (kg)',
                          onChanged: (_) => _onConfigChanged(),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Text(
                    'TAM PALET SABİT DARALARI (KG)',
                    style: TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.9,
                      color: p.textMuted,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: _numField(
                          controller: _cfgKoliTavaCtrl,
                          label: 'Koli / Tava',
                          suffix: 'kg',
                          onChanged: (_) => _onConfigChanged(),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _numField(
                          controller: _cfgShrinkCtrl,
                          label: 'Şirink Naylonu',
                          suffix: 'kg',
                          onChanged: (_) => _onConfigChanged(),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: _numField(
                          controller: _cfgLabelCtrl,
                          label: 'Etiket / Garanti',
                          suffix: 'kg',
                          onChanged: (_) => _onConfigChanged(),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _numField(
                          controller: _cfgOtherCtrl,
                          label: 'Diğer',
                          suffix: 'kg',
                          onChanged: (_) => _onConfigChanged(),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            crossFadeState: _configExpanded
                ? CrossFadeState.showSecond
                : CrossFadeState.showFirst,
            duration: const Duration(milliseconds: 220),
          ),
        ],
      ),
    );
  }

  Widget _buildEntrySection(CosmicPalette p, PalletEntry preview) {
    final isFull = _isFullPallet;
    final hasGross = preview.grossWeight > 0;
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
                          ? 'Tam Palet (${_config.standardKoli} Koli)'
                          : 'Kısmi Palet',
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
          _numField(
            controller: _jarLidCtrl,
            label: 'Kavanoz + Kapak Darası',
            suffix: 'kg',
            prefixIcon: Icons.inventory_outlined,
            onChanged: (_) => setState(() {}),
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
          // Sleek Cosmic Live Result Strip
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
                      '${preview.totalTare.toStringAsFixed(2)} kg',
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
          // Gradient Cosmic CTA Button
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
          if (!isFull) ...[
            const SizedBox(height: 16),
            Divider(color: p.borderSubtle, height: 1),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              alignment: WrapAlignment.spaceBetween,
              children: [
                Text(
                  'Kısmi Palet Daraları',
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: p.textSecondary,
                  ),
                ),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    FilledButton.tonalIcon(
                      onPressed: _openPartialUnitCalculator,
                      style: FilledButton.styleFrom(
                        backgroundColor:
                            p.primary.withOpacity(p.isDark ? 0.22 : 0.12),
                        foregroundColor: p.accent,
                        visualDensity: VisualDensity.compact,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 6,
                        ),
                      ),
                      icon: const Icon(Icons.auto_fix_high_rounded, size: 15),
                      label: const Text(
                        'Birimden Hesapla',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    TextButton.icon(
                      onPressed: _applyProportionalTares,
                      style: TextButton.styleFrom(
                        foregroundColor: p.textSecondary,
                        visualDensity: VisualDensity.compact,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 6,
                        ),
                      ),
                      icon: const Icon(Icons.calculate_outlined, size: 15),
                      label: const Text(
                        'Orana Göre',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
            if (_autoProportionalPending) ...[
              const SizedBox(height: 8),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: p.primary.withOpacity(p.isDark ? 0.14 : 0.08),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: p.accent.withOpacity(0.35),
                  ),
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.schedule_rounded,
                      size: 14,
                      color: p.accent,
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        'Orana göre otomatik dolduruluyor...',
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w600,
                          color: p.textSecondary,
                        ),
                      ),
                    ),
                    InkWell(
                      onTap: () => setState(_cancelAutoProportional),
                      child: Text(
                        'İptal',
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                          color: p.warning,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
            if (_lastPartialUnitSpec != null) ...[
              const SizedBox(height: 8),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: (_lastPartialUnitSpec!.isCarton ? p.warning : p.accent)
                      .withOpacity(p.isDark ? 0.14 : 0.09),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color:
                        (_lastPartialUnitSpec!.isCarton ? p.warning : p.accent)
                            .withOpacity(0.35),
                  ),
                ),
                child: Row(
                  children: [
                    Icon(
                      _lastPartialUnitSpec!.isCarton
                          ? Icons.inventory_2_rounded
                          : Icons.auto_fix_high_rounded,
                      size: 14,
                      color: _lastPartialUnitSpec!.isCarton
                          ? p.warning
                          : p.accent,
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        '${_lastPartialUnitSpec!.presetName ?? "Manuel birim"}'
                        '${_lastPartialUnitSpec!.isCarton ? " · Karton (Şirink Yok)" : ""}',
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w600,
                          color: p.textPrimary,
                        ),
                      ),
                    ),
                    InkWell(
                      onTap: _openPartialUnitCalculator,
                      child: Text(
                        'Düzenle',
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                          color: p.accent,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 8),
            _ResponsiveGrid(
              children: [
                _numField(
                  controller: _rowKoliTavaCtrl,
                  label: 'Koli / Tava Darası',
                  suffix: 'kg',
                  onChanged: (_) => setState(_cancelAutoProportional),
                ),
                _numField(
                  controller: _rowShrinkCtrl,
                  label: 'Şirink Naylonu',
                  suffix: 'kg',
                  onChanged: (_) => setState(_cancelAutoProportional),
                ),
                _numField(
                  controller: _rowLabelCtrl,
                  label: 'Etiket / Garanti Bandı',
                  suffix: 'kg',
                  onChanged: (_) => setState(_cancelAutoProportional),
                ),
                _numField(
                  controller: _rowOtherCtrl,
                  label: 'Diğer',
                  suffix: 'kg',
                  onChanged: (_) => setState(_cancelAutoProportional),
                ),
              ],
            ),
          ],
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
                'Henüz palet eklenmedi. Yukarıdan ağırlıkları girip "Paleti Listeye Ekle" butonuna basın.\nHer yeni ürün adı için ayrı bir ortalama ve palet tablosu oluşturulur.',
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
              // Minimalist Cosmic Summary Header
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
                              horizontal: 12, vertical: 6),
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
                          DataColumn(
                              label: Text('Kavanoz+Kapak'), numeric: true),
                          DataColumn(label: Text('Koli/Tava'), numeric: true),
                          DataColumn(label: Text('Şirink'), numeric: true),
                          DataColumn(label: Text('Etiket'), numeric: true),
                          DataColumn(label: Text('Diğer'), numeric: true),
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
                              DataCell(Text(_fmtTableNum(e.grossWeight))),
                              DataCell(Text(_fmtTableNum(e.transpaletTare))),
                              DataCell(Text(_fmtTableNum(e.palletTare))),
                              DataCell(Text(_fmtTableNum(e.jarLidTare))),
                              DataCell(Text(_fmtTableNum(e.koliTavaTare))),
                              DataCell(Text(_fmtTableNum(e.shrinkTare))),
                              DataCell(Text(_fmtTableNum(e.labelTare))),
                              DataCell(Text(_fmtTableNum(e.otherTare))),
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
                                  icon: const Icon(Icons.delete_outline,
                                      size: 18),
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
    bool isText = false,
    bool readOnly = false,
    bool emphasized = false,
    ValueChanged<String>? onChanged,
  }) {
    final p = context.cosmic;
    return TextField(
      controller: controller,
      focusNode: focusNode,
      readOnly: readOnly,
      onChanged: onChanged,
      onSubmitted: onSubmitted,
      textInputAction: textInputAction,
      keyboardType: isText
          ? TextInputType.text
          : TextInputType.numberWithOptions(decimal: !isInteger),
      style: TextStyle(
        fontSize: fontSize,
        color: readOnly ? p.textMuted : p.textPrimary,
        fontWeight: emphasized ? FontWeight.w700 : FontWeight.w600,
        fontFeatures: isText ? null : const [FontFeature.tabularFigures()],
      ),
      decoration: InputDecoration(
        labelText: label,
        suffixText: suffix,
        prefixIcon: prefixIcon != null ? Icon(prefixIcon, size: 18) : null,
        fillColor: emphasized
            ? p.surfaceElevated
            : (readOnly ? p.canvasAlt : p.inputFill),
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

class _ResponsiveGrid extends StatelessWidget {
  final List<Widget> children;

  const _ResponsiveGrid({required this.children});

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final crossCount = constraints.maxWidth >= 600 ? 4 : 2;
        final itemWidth =
            (constraints.maxWidth - (crossCount - 1) * 10) / crossCount;
        return Wrap(
          spacing: 10,
          runSpacing: 10,
          children: children
              .map((child) => SizedBox(width: itemWidth, child: child))
              .toList(),
        );
      },
    );
  }
}
