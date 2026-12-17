import 'package:flutter/material.dart';
import '../models/pallet_models.dart';
import '../theme/app_themes.dart';

Future<void> showSavedProductsSheet({
  required BuildContext context,
  required List<SavedProduct> products,
  required String activeProductName,
  required ValueChanged<SavedProduct> onSelectProduct,
  required ValueChanged<SavedProduct> onDeleteProduct,
  required VoidCallback onNewProduct,
}) {
  return showModalBottomSheet<void>(
    context: context,
    backgroundColor: Colors.transparent,
    isScrollControlled: true,
    constraints: const BoxConstraints(maxWidth: double.infinity),
    builder: (ctx) {
      return _SavedProductsSheetContent(
        products: products,
        activeProductName: activeProductName,
        onSelectProduct: onSelectProduct,
        onDeleteProduct: onDeleteProduct,
        onNewProduct: onNewProduct,
      );
    },
  );
}

class _SavedProductsSheetContent extends StatefulWidget {
  final List<SavedProduct> products;
  final String activeProductName;
  final ValueChanged<SavedProduct> onSelectProduct;
  final ValueChanged<SavedProduct> onDeleteProduct;
  final VoidCallback onNewProduct;

  const _SavedProductsSheetContent({
    required this.products,
    required this.activeProductName,
    required this.onSelectProduct,
    required this.onDeleteProduct,
    required this.onNewProduct,
  });

  @override
  State<_SavedProductsSheetContent> createState() =>
      _SavedProductsSheetContentState();
}

class _SavedProductsSheetContentState
    extends State<_SavedProductsSheetContent> {
  final TextEditingController _searchCtrl = TextEditingController();
  late List<SavedProduct> _localProducts;
  String _query = '';

  @override
  void initState() {
    super.initState();
    _localProducts = List<SavedProduct>.from(widget.products);
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  List<SavedProduct> get _filtered {
    final q = _query.trim().toLowerCase();
    if (q.isEmpty) return _localProducts;
    return _localProducts
        .where((item) => item.marka.toLowerCase().contains(q))
        .toList();
  }

  String _fmtNum(double v) {
    final rounded = double.parse(v.toStringAsFixed(2));
    if (rounded == rounded.roundToDouble()) return rounded.toInt().toString();
    return rounded.toString();
  }

  void _handleDelete(SavedProduct product) {
    setState(() {
      _localProducts.removeWhere(
        (item) => item.marka.toLowerCase() == product.marka.toLowerCase(),
      );
    });
    widget.onDeleteProduct(product);
    if (_localProducts.isEmpty && mounted) {
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = context.cosmic;
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;
    final filtered = _filtered;
    final activeKey = widget.activeProductName.trim().toLowerCase();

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
          border: Border(
            top: BorderSide(color: p.borderSubtle),
          ),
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
                      'Kayıtlı Ürünler (${_localProducts.length})',
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                        color: p.textPrimary,
                        letterSpacing: -0.2,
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
                ],
              ),
              const SizedBox(height: 12),
              if (_localProducts.length >= 4) ...[
                TextField(
                  controller: _searchCtrl,
                  onChanged: (v) => setState(() => _query = v),
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                    color: p.textPrimary,
                  ),
                  decoration: InputDecoration(
                    hintText: 'Ürün ara...',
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
              ],
              if (filtered.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 28),
                  child: Center(
                    child: Text(
                      'Aramaya uygun kayıtlı ürün bulunamadı.',
                      style: TextStyle(color: p.textMuted, fontSize: 13.5),
                    ),
                  ),
                )
              else
                Flexible(
                  child: ListView.separated(
                    shrinkWrap: true,
                    itemCount: filtered.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 8),
                    itemBuilder: (context, index) {
                      final product = filtered[index];
                      final isSelected =
                          product.marka.toLowerCase() == activeKey;
                      final adet = product.standardKoli * product.unitsPerKoli;

                      return InkWell(
                        onTap: () {
                          widget.onSelectProduct(product);
                          Navigator.of(context).pop();
                        },
                        borderRadius: BorderRadius.circular(18),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 180),
                          padding: const EdgeInsets.symmetric(
                              horizontal: 14, vertical: 12),
                          decoration: BoxDecoration(
                            color: isSelected
                                ? p.primary.withOpacity(p.isDark ? 0.16 : 0.09)
                                : p.surfaceElevated.withOpacity(0.55),
                            borderRadius: BorderRadius.circular(18),
                            border: Border.all(
                              color: isSelected ? p.accent : p.borderSubtle,
                              width: isSelected ? 1.4 : 1,
                            ),
                          ),
                          child: Row(
                            children: [
                              Container(
                                width: 36,
                                height: 36,
                                decoration: BoxDecoration(
                                  gradient: isSelected ? p.buttonGradient : null,
                                  color: isSelected
                                      ? null
                                      : p.primary.withOpacity(0.12),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Icon(
                                  isSelected
                                      ? Icons.check_rounded
                                      : Icons.inventory_2_outlined,
                                  size: 18,
                                  color: isSelected ? Colors.white : p.accent,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      product.marka,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontSize: 14.5,
                                        fontWeight: FontWeight.w700,
                                        color: p.textPrimary,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      '${product.standardKoli} koli · $adet adet · Transpalet ${_fmtNum(product.transpaletTare)} kg',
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
                                tooltip: '${product.marka} ürününü sil',
                                visualDensity: VisualDensity.compact,
                                onPressed: () => _handleDelete(product),
                                icon: Icon(
                                  Icons.delete_outline_rounded,
                                  size: 20,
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
