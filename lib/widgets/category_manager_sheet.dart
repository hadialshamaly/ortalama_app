import 'package:flutter/material.dart';
import '../theme/app_themes.dart';
import 'category_tab_view.dart';

Future<void> showCategoryManagerSheet({
  required BuildContext context,
  required List<CategoryDef> categories,
  required int activeIndex,
  required ValueChanged<String> onAddCategory,
  required ValueChanged<String> onDeleteCategory,
  required ValueChanged<int> onSelectCategory,
}) {
  return showModalBottomSheet<void>(
    context: context,
    backgroundColor: Colors.transparent,
    isScrollControlled: true,
    constraints: const BoxConstraints(maxWidth: double.infinity),
    builder: (ctx) {
      return _CategoryManagerSheetContent(
        categories: categories,
        activeIndex: activeIndex,
        onAddCategory: onAddCategory,
        onDeleteCategory: onDeleteCategory,
        onSelectCategory: onSelectCategory,
      );
    },
  );
}

class _CategoryManagerSheetContent extends StatefulWidget {
  final List<CategoryDef> categories;
  final int activeIndex;
  final ValueChanged<String> onAddCategory;
  final ValueChanged<String> onDeleteCategory;
  final ValueChanged<int> onSelectCategory;

  const _CategoryManagerSheetContent({
    required this.categories,
    required this.activeIndex,
    required this.onAddCategory,
    required this.onDeleteCategory,
    required this.onSelectCategory,
  });

  @override
  State<_CategoryManagerSheetContent> createState() =>
      _CategoryManagerSheetContentState();
}

class _CategoryManagerSheetContentState
    extends State<_CategoryManagerSheetContent> {
  final TextEditingController _newCatCtrl = TextEditingController();
  late List<CategoryDef> _localList;

  @override
  void initState() {
    super.initState();
    _localList = List<CategoryDef>.from(widget.categories);
  }

  @override
  void dispose() {
    _newCatCtrl.dispose();
    super.dispose();
  }

  void _handleAdd() {
    final name = _newCatCtrl.text.trim();
    if (name.isEmpty) return;

    final exists = _localList.any(
      (c) => c.title.toLowerCase() == name.toLowerCase(),
    );
    if (exists) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('"$name" sekmesi zaten mevcut.')),
      );
      return;
    }

    widget.onAddCategory(name);
    _newCatCtrl.clear();
    Navigator.of(context).pop();
  }

  void _handleDelete(CategoryDef cat) {
    if (cat.isPermanent) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('"${cat.title}" sabit sekmedir ve silinemez.'),
        ),
      );
      return;
    }
    if (_localList.length <= 1) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('En az bir sekme kalmalıdır.'),
        ),
      );
      return;
    }
    setState(() {
      _localList.removeWhere((c) => c.id == cat.id);
    });
    widget.onDeleteCategory(cat.id);
  }

  @override
  Widget build(BuildContext context) {
    final p = context.cosmic;
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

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
                  Icon(Icons.grid_view_rounded, size: 20, color: p.accent),
                  const SizedBox(width: 8),
                  Text(
                    'Sekmeleri Yönet',
                    style: TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w700,
                      color: p.textPrimary,
                      letterSpacing: -0.2,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                'Yeni sekme ekleyin veya kullanmadıklarınızı silin',
                style: TextStyle(fontSize: 12.5, color: p.textMuted),
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _newCatCtrl,
                      textInputAction: TextInputAction.done,
                      onSubmitted: (_) => _handleAdd(),
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: p.textPrimary,
                      ),
                      decoration: const InputDecoration(
                        hintText: 'Yeni sekme adı (ör. Bal, Krem)...',
                        prefixIcon: Icon(Icons.add_rounded, size: 20),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  SizedBox(
                    height: 46,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: p.buttonGradient,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.transparent,
                          shadowColor: Colors.transparent,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(horizontal: 18),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        onPressed: _handleAdd,
                        child: const Text(
                          'Ekle',
                          style: TextStyle(fontWeight: FontWeight.w700),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Flexible(
                child: ListView.separated(
                  shrinkWrap: true,
                  itemCount: _localList.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 8),
                  itemBuilder: (context, index) {
                    final cat = _localList[index];
                    final isActive = index == widget.activeIndex;
                    return InkWell(
                      onTap: () {
                        widget.onSelectCategory(index);
                        Navigator.of(context).pop();
                      },
                      borderRadius: BorderRadius.circular(16),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 14, vertical: 10),
                        decoration: BoxDecoration(
                          color: isActive
                              ? p.primary.withOpacity(p.isDark ? 0.16 : 0.09)
                              : p.surfaceElevated.withOpacity(0.55),
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: isActive ? p.accent : p.borderSubtle,
                            width: isActive ? 1.3 : 1,
                          ),
                        ),
                        child: Row(
                          children: [
                            Container(
                              width: 8,
                              height: 8,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: isActive
                                    ? p.accent
                                    : p.textMuted.withOpacity(0.4),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                cat.title,
                                style: TextStyle(
                                  fontSize: 14.5,
                                  fontWeight: isActive
                                      ? FontWeight.w700
                                      : FontWeight.w600,
                                  color: p.textPrimary,
                                ),
                              ),
                            ),
                            if (cat.isPermanent)
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 9,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: p.accent.withOpacity(0.14),
                                  borderRadius: BorderRadius.circular(99),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      Icons.lock_outline_rounded,
                                      size: 13,
                                      color: p.accent,
                                    ),
                                    const SizedBox(width: 4),
                                    Text(
                                      'Sabit',
                                      style: TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w700,
                                        color: p.accent,
                                      ),
                                    ),
                                  ],
                                ),
                              )
                            else if (_localList.length > 1)
                              IconButton(
                                tooltip: '${cat.title} sekmesini sil',
                                visualDensity: VisualDensity.compact,
                                onPressed: () => _handleDelete(cat),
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
