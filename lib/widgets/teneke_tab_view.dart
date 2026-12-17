import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/pallet_models.dart';
import '../theme/app_themes.dart';

const List<String> kTenekeProducts = [
  'Şitoğlu 19kg Tahin',
  'Şitoğlu 23kg Pekmezi',
  'Şitoğlu 4kg Tahin',
  'Şitoğlu 24kg Pekmezi',
];

class TenekeTabView extends StatefulWidget {
  const TenekeTabView({super.key});

  @override
  State<TenekeTabView> createState() => _TenekeTabViewState();
}

class _TenekeTabViewState extends State<TenekeTabView>
    with AutomaticKeepAliveClientMixin {
  static const _prefsEntriesKey = 'cat_teneke_entries_v1';
  static const _prefsSettingsKey = 'cat_teneke_settings_v1';
  static const _prefsProductsKey = 'cat_teneke_products_v1';

  @override
  bool get wantKeepAlive => true;

  late List<String> _products;
  late String _selectedProduct;
  final Map<String, double> _lastTenekeTareByProduct = {};
  bool _tenekeTarePerUnit = false;
  final List<PalletEntry> _entries = [];

  late final TextEditingController _transpaletCtrl;
  late final TextEditingController _adetCtrl;
  late final TextEditingController _tenekeTareCtrl;
  late final TextEditingController _grossCtrl;
  late final TextEditingController _palletTareCtrl;
  late final TextEditingController _otherCtrl;

  late final FocusNode _grossFocus;
  late final FocusNode _palletTareFocus;

  @override
  void initState() {
    super.initState();
    _products = List<String>.from(kTenekeProducts);
    _selectedProduct = _products.first;
    _transpaletCtrl = TextEditingController(text: '435');
    _adetCtrl = TextEditingController();
    _tenekeTareCtrl = TextEditingController();
    _grossCtrl = TextEditingController();
    _palletTareCtrl = TextEditingController();
    _otherCtrl = TextEditingController();

    _grossFocus = FocusNode();
    _palletTareFocus = FocusNode();

    _loadSavedData();
  }

  @override
  void dispose() {
    for (final c in [
      _transpaletCtrl,
      _adetCtrl,
      _tenekeTareCtrl,
      _grossCtrl,
      _palletTareCtrl,
      _otherCtrl,
    ]) {
      c.dispose();
    }
    _grossFocus.dispose();
    _palletTareFocus.dispose();
    super.dispose();
  }

  Future<void> _loadSavedData() async {
    final prefs = await SharedPreferences.getInstance();
    final entriesRaw = prefs.getString(_prefsEntriesKey);
    final settingsRaw = prefs.getString(_prefsSettingsKey);
    final productsRaw = prefs.getString(_prefsProductsKey);

    if (!mounted) return;
    setState(() {
      if (productsRaw != null && productsRaw.isNotEmpty) {
        try {
          final decoded = jsonDecode(productsRaw) as List<dynamic>;
          final loaded = decoded
              .whereType<String>()
              .map((s) => s.trim())
              .where((s) => s.isNotEmpty)
              .toList();
          if (loaded.isNotEmpty) {
            _products = loaded;
            _selectedProduct = _products.first;
          }
        } catch (_) {
          // Keep defaults.
        }
      }

      if (settingsRaw != null && settingsRaw.isNotEmpty) {
        try {
          final decoded = jsonDecode(settingsRaw) as Map<String, dynamic>;
          final transpalet =
              (decoded['transpaletTare'] as num?)?.toDouble() ?? 435.0;
          _transpaletCtrl.text = _fmtInput(transpalet);

          final savedSelected = decoded['selectedProduct'] as String?;
          if (savedSelected != null && _products.contains(savedSelected)) {
            _selectedProduct = savedSelected;
          }

          _tenekeTarePerUnit =
              (decoded['tenekeTarePerUnit'] as bool?) ?? false;

          final perProd = decoded['lastTenekeTareByProduct'];
          if (perProd is Map<String, dynamic>) {
            _lastTenekeTareByProduct.clear();
            perProd.forEach((k, v) {
              if (v is num) {
                _lastTenekeTareByProduct[k] = v.toDouble();
              }
            });
          }

          final savedTare = _lastTenekeTareByProduct[_selectedProduct];
          if (savedTare != null && savedTare > 0) {
            _tenekeTareCtrl.text = _fmtInput(savedTare);
          }
        } catch (_) {
          // Keep defaults if stored data is malformed.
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
    await prefs.setString(_prefsProductsKey, jsonEncode(_products));
  }

  Future<void> _openTenekeProductDialog({String? existing}) async {
    final ctrl = TextEditingController(text: existing ?? '');
    final p = context.cosmic;
    final result = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: p.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(
          existing != null ? 'Teneke Ürününü Düzenle' : 'Yeni Teneke Ürünü',
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w700,
            color: p.textPrimary,
          ),
        ),
        content: TextField(
          controller: ctrl,
          autofocus: true,
          style: TextStyle(color: p.textPrimary, fontWeight: FontWeight.w600),
          decoration: const InputDecoration(
            labelText: 'Ürün Adı',
            hintText: 'Örn. Şitoğlu 10kg Tahin',
          ),
          onSubmitted: (v) => Navigator.of(ctx).pop(v.trim()),
        ),
        actions: [
          if (existing != null && _products.length > 1)
            TextButton(
              onPressed: () {
                Navigator.of(ctx).pop('__DELETE__');
              },
              style: TextButton.styleFrom(foregroundColor: p.danger),
              child: const Text('Sil'),
            ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('İptal'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(ctrl.text.trim()),
            child: Text(existing != null ? 'Kaydet' : 'Ekle'),
          ),
        ],
      ),
    );
    ctrl.dispose();
    if (!mounted || result == null || result.isEmpty) return;

    if (result == '__DELETE__' && existing != null) {
      setState(() {
        _products.remove(existing);
        if (_selectedProduct == existing && _products.isNotEmpty) {
          _selectedProduct = _products.first;
        }
      });
      _persistProducts();
      _persistSettings();
      return;
    }

    setState(() {
      if (existing != null) {
        final idx = _products.indexOf(existing);
        if (idx >= 0) {
          _products[idx] = result;
        }
        final oldTare = _lastTenekeTareByProduct.remove(existing);
        if (oldTare != null) {
          _lastTenekeTareByProduct[result] = oldTare;
        }
        if (_selectedProduct == existing) {
          _selectedProduct = result;
        }
      } else {
        if (!_products.any((e) => e.toLowerCase() == result.toLowerCase())) {
          _products.add(result);
        }
        _selectedProduct = result;
      }
    });
    _persistProducts();
    _persistSettings();
  }

  Future<void> _persistSettings() async {
    final prefs = await SharedPreferences.getInstance();
    final payload = {
      'transpaletTare': _parseDouble(_transpaletCtrl.text, fallback: 435.0),
      'selectedProduct': _selectedProduct,
      'tenekeTarePerUnit': _tenekeTarePerUnit,
      'lastTenekeTareByProduct': _lastTenekeTareByProduct,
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

  String _fmtTrunc2(double v) {
    final truncated = (v * 100).truncateToDouble() / 100.0;
    return truncated.toStringAsFixed(2);
  }

  void _selectProduct(String productName) {
    if (_selectedProduct == productName) return;
    setState(() {
      _selectedProduct = productName;
      final savedTare = _lastTenekeTareByProduct[productName];
      _tenekeTareCtrl.text =
          (savedTare != null && savedTare > 0) ? _fmtInput(savedTare) : '';
    });
    _persistSettings();
  }

  double _effectiveTenekeTare(int adet) {
    final raw = _parseDouble(_tenekeTareCtrl.text);
    if (_tenekeTarePerUnit) {
      return adet > 0 ? raw * adet : 0.0;
    }
    return raw;
  }

  PalletEntry _buildCurrentPreview() {
    final adet = _parseInt(_adetCtrl.text);
    return PalletEntry(
      id: DateTime.now().microsecondsSinceEpoch.toString(),
      marka: _selectedProduct,
      koli: 0,
      adet: adet,
      grossWeight: _parseDouble(_grossCtrl.text),
      transpaletTare: _parseDouble(_transpaletCtrl.text),
      palletTare: _parseDouble(_palletTareCtrl.text),
      jarLidTare: _effectiveTenekeTare(adet),
      koliTavaTare: 0.0,
      shrinkTare: 0.0,
      labelTare: 0.0,
      otherTare: _parseDouble(_otherCtrl.text),
      isFullPallet: false,
    );
  }

  void _addEntry() {
    final preview = _buildCurrentPreview();
    if (preview.grossWeight <= 0 || preview.adet <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Lütfen Teneke Adedi ve Çıkan Ürün Ağırlığı değerlerini girin.',
          ),
        ),
      );
      return;
    }

    final rawTare = _parseDouble(_tenekeTareCtrl.text);
    if (rawTare > 0) {
      _lastTenekeTareByProduct[_selectedProduct] = rawTare;
    }

    setState(() {
      _entries.add(preview);
      _adetCtrl.clear();
      _grossCtrl.clear();
      _palletTareCtrl.clear();
      _otherCtrl.clear();
    });
    _persistEntries();
    _persistSettings();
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
                    'Teneke Listesini Temizle',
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
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: p.primary.withOpacity(0.14),
                  borderRadius: BorderRadius.circular(11),
                ),
                child: Icon(
                  Icons.local_drink_outlined,
                  size: 18,
                  color: p.accent,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Teneke Ürün Çeşitleri',
                      style: TextStyle(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w700,
                        color: p.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Şirinksiz · Kartonsuz · Değişken Adet',
                      style: TextStyle(
                        fontSize: 11.5,
                        color: p.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                tooltip: 'Seçili Ürünü Düzenle',
                visualDensity: VisualDensity.compact,
                onPressed: () =>
                    _openTenekeProductDialog(existing: _selectedProduct),
                icon: Icon(Icons.edit_outlined, size: 19, color: p.accent),
              ),
              IconButton(
                tooltip: 'Yeni Teneke Ürünü Ekle',
                visualDensity: VisualDensity.compact,
                onPressed: () => _openTenekeProductDialog(),
                icon: Icon(Icons.add_circle_outline, size: 20, color: p.accent),
              ),
            ],
          ),
          const SizedBox(height: 14),
          LayoutBuilder(
            builder: (context, constraints) {
              final cols = constraints.maxWidth >= 560 ? 2 : 1;
              final width = (constraints.maxWidth - (cols - 1) * 10) / cols;
              return Wrap(
                spacing: 10,
                runSpacing: 10,
                children: _products.map((product) {
                  final selected = product == _selectedProduct;
                  return SizedBox(
                    width: width,
                    child: InkWell(
                      onTap: () => _selectProduct(product),
                      borderRadius: BorderRadius.circular(14),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 180),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 13,
                          vertical: 11,
                        ),
                        decoration: BoxDecoration(
                          gradient: selected ? p.buttonGradient : null,
                          color: selected
                              ? null
                              : p.surfaceElevated.withOpacity(0.55),
                          borderRadius: BorderRadius.circular(14),
                          border: selected
                              ? null
                              : Border.all(color: p.borderSubtle),
                        ),
                        child: Row(
                          children: [
                            Icon(
                              selected
                                  ? Icons.check_circle_rounded
                                  : Icons.circle_outlined,
                              size: 18,
                              color: selected ? Colors.white : p.textMuted,
                            ),
                            const SizedBox(width: 9),
                            Expanded(
                              child: Text(
                                product,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 13.5,
                                  fontWeight: selected
                                      ? FontWeight.w700
                                      : FontWeight.w600,
                                  color:
                                      selected ? Colors.white : p.textPrimary,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                }).toList(),
              );
            },
          ),
          const SizedBox(height: 14),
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

  Widget _buildEntrySection(CosmicPalette p, PalletEntry preview) {
    final hasGross = preview.grossWeight > 0 && preview.adet > 0;
    final unitNetKg = hasGross ? preview.netWeightKg / preview.adet : 0.0;
    final adet = _parseInt(_adetCtrl.text);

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
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Teneke Girişi',
                      style: TextStyle(
                        fontSize: 16.5,
                        fontWeight: FontWeight.w700,
                        color: p.textPrimary,
                        letterSpacing: -0.2,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      _selectedProduct,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: p.accent,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 11, vertical: 5),
                decoration: BoxDecoration(
                  color: p.accent.withOpacity(p.isDark ? 0.14 : 0.10),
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
                        color: p.accent,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      'Adet Bazlı',
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                        color: p.accent,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: _numField(
                  controller: _adetCtrl,
                  label: 'Teneke Adedi',
                  suffix: 'adet',
                  isInteger: true,
                  onChanged: (_) => setState(() {}),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _numField(
                      controller: _tenekeTareCtrl,
                      label: _tenekeTarePerUnit
                          ? '1 Teneke Darası'
                          : 'Teneke Darası',
                      suffix: _tenekeTarePerUnit ? null : 'kg',
                      suffixWidget: InkWell(
                        onTap: () {
                          setState(() {
                            _tenekeTarePerUnit = !_tenekeTarePerUnit;
                          });
                          _persistSettings();
                        },
                        borderRadius: BorderRadius.circular(8),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 4,
                          ),
                          child: Text(
                            _tenekeTarePerUnit ? '×Adet' : 'Toplam',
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
                    if (_tenekeTarePerUnit && adet > 0)
                      Padding(
                        padding: const EdgeInsets.only(left: 4, top: 4),
                        child: Text(
                          'Toplam: ${_fmtTableNum(_effectiveTenekeTare(adet))} kg',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: p.accent,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ],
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
          const SizedBox(height: 10),
          _numField(
            controller: _otherCtrl,
            label: 'Diğer Dara (Opsiyonel)',
            suffix: 'kg',
            onChanged: (_) => setState(() {}),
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
                            '1 TENEKE NET',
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
                            hasGross ? '${_fmtTrunc2(unitNetKg)} kg' : '—',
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
                      'Toplam Dara (Transpalet + Palet + Teneke + Diğer)',
                      style: TextStyle(
                        fontSize: 11.5,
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
                  'Teneke Girişini Listeye Ekle',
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
                Icons.local_drink_outlined,
                size: 30,
                color: p.textMuted.withOpacity(0.55),
              ),
              const SizedBox(height: 10),
              Text(
                'Henüz teneke girişi eklenmedi. Yukarıdan ürün çeşidini seçip adet ve ağırlıkları girin.\nHer teneke ürünü kendi ortalaması ve tablosunda ayrı gruplanır.',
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
      final avgTenekeKg = summary.simpleAverageUnitNetGrams / 1000.0;
      final sumTenekeKg = summary.sumUnitNetGrams / 1000.0;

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
                                '1 Teneke Genel Ortalama',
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
                            '${_fmtTrunc2(avgTenekeKg)} kg',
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
                        _cleanMetric(p, 'Giriş', '${summary.palletCount}'),
                        _cleanMetric(p, 'Toplam Adet', '${summary.totalAdet}'),
                        _cleanMetric(
                          p,
                          'Toplam Net',
                          '${summary.totalNetWeightKg.truncate()} kg',
                        ),
                        _cleanMetric(
                          p,
                          'Ort. Giriş',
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
                      '${group.productName} — Eklenen Girişler (${group.entries.length})',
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
                          DataColumn(label: Text('Adet'), numeric: true),
                          DataColumn(label: Text('Çıkan (kg)'), numeric: true),
                          DataColumn(label: Text('Transpalet'), numeric: true),
                          DataColumn(label: Text('Palet D.'), numeric: true),
                          DataColumn(label: Text('Teneke D.'), numeric: true),
                          DataColumn(label: Text('Diğer'), numeric: true),
                          DataColumn(label: Text('Net (kg)'), numeric: true),
                          DataColumn(label: Text('1 Teneke'), numeric: true),
                          DataColumn(label: Text('Sil')),
                        ],
                        rows: List.generate(group.entries.length, (index) {
                          final e = group.entries[index];
                          final singleKg =
                              e.adet > 0 ? e.netWeightKg / e.adet : 0.0;
                          return DataRow(
                            cells: [
                              DataCell(
                                Text(
                                  '${index + 1}',
                                  style: TextStyle(color: p.textMuted),
                                ),
                              ),
                              DataCell(Text('${e.adet}')),
                              DataCell(Text(_fmtTableNum(e.grossWeight))),
                              DataCell(Text(_fmtTableNum(e.transpaletTare))),
                              DataCell(Text(_fmtTableNum(e.palletTare))),
                              DataCell(Text(_fmtTableNum(e.jarLidTare))),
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
                                  '${_fmtFullWeight(singleKg)} kg',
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
                            'Teneke Ortalaması: ${_fmtTrunc2(sumTenekeKg)} kg ÷ ${summary.palletCount} giriş',
                            style: TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w500,
                              color: p.textSecondary,
                            ),
                          ),
                        ),
                        Text(
                          '${_fmtTrunc2(avgTenekeKg)} kg',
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
    Widget? suffixWidget,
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
        suffixIcon: suffixWidget != null
            ? Padding(
                padding: const EdgeInsets.only(right: 6),
                child: Center(widthFactor: 1, child: suffixWidget),
              )
            : null,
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
