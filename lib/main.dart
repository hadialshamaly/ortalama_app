import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'theme/app_themes.dart';
import 'widgets/category_manager_sheet.dart';
import 'widgets/category_tab_view.dart';
import 'widgets/helva_tab_view.dart';
import 'widgets/teneke_tab_view.dart';
import 'widgets/theme_picker_sheet.dart';

void main() {
  runApp(const OrtalamaApp());
}

class OrtalamaApp extends StatefulWidget {
  const OrtalamaApp({super.key});

  @override
  State<OrtalamaApp> createState() => _OrtalamaAppState();
}

class _OrtalamaAppState extends State<OrtalamaApp> {
  static const _themeKey = 'cosmic_theme_id_v1';
  AppThemeId _themeId = AppThemeId.nebulaNight;

  @override
  void initState() {
    super.initState();
    _loadTheme();
  }

  Future<void> _loadTheme() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getString(_themeKey);
    if (mounted && saved != null) {
      setState(() {
        _themeId = AppThemes.fromStorage(saved);
      });
    }
  }

  Future<void> _selectTheme(AppThemeId next) async {
    setState(() {
      _themeId = next;
    });
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_themeKey, next.name);
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Kütle Denkliği & Ortalama',
      debugShowCheckedModeBanner: false,
      theme: AppThemes.buildThemeData(_themeId),
      home: MassBalanceHomePage(
        currentTheme: _themeId,
        onSelectTheme: _selectTheme,
      ),
    );
  }
}

class MassBalanceHomePage extends StatefulWidget {
  final AppThemeId currentTheme;
  final ValueChanged<AppThemeId> onSelectTheme;

  const MassBalanceHomePage({
    super.key,
    required this.currentTheme,
    required this.onSelectTheme,
  });

  @override
  State<MassBalanceHomePage> createState() => _MassBalanceHomePageState();
}

class _MassBalanceHomePageState extends State<MassBalanceHomePage> {
  static const _categoriesKey = 'custom_categories_v1';

  late List<CategoryDef> _categories;
  int _activeIndex = 0;
  late final PageController _pageController;

  @override
  void initState() {
    super.initState();
    _categories = List<CategoryDef>.from(kCategories);
    _pageController = PageController(initialPage: _activeIndex);
    _loadCategories();
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  Future<void> _loadCategories() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_categoriesKey);
    if (raw == null || raw.isEmpty) return;

    try {
      final decoded = jsonDecode(raw) as List<dynamic>;
      final loaded = decoded
          .map((e) => CategoryDef.fromJson(e as Map<String, dynamic>))
          .where((c) => c.id.isNotEmpty && c.title.isNotEmpty)
          .toList();
      if (loaded.isNotEmpty && mounted) {
        final hasTeneke = loaded.any((c) => c.id == kTenekeCategoryId);
        if (!hasTeneke) {
          loaded.add(const CategoryDef(id: kTenekeCategoryId, title: 'Teneke'));
        }
        setState(() {
          _categories = loaded;
          if (_activeIndex >= _categories.length) {
            _activeIndex = _categories.length - 1;
          }
        });
        if (!hasTeneke) {
          _persistCategories();
        }
      }
    } catch (_) {
      // Keep defaults if stored data is malformed.
    }
  }

  Future<void> _persistCategories() async {
    final prefs = await SharedPreferences.getInstance();
    final encoded = jsonEncode(_categories.map((c) => c.toJson()).toList());
    await prefs.setString(_categoriesKey, encoded);
  }

  void _selectCategory(int index) {
    if (index < 0 || index >= _categories.length) return;
    setState(() {
      _activeIndex = index;
    });
    if (_pageController.hasClients) {
      _pageController.animateToPage(
        index,
        duration: const Duration(milliseconds: 260),
        curve: Curves.easeOutCubic,
      );
    }
  }

  void _addCategory(String title) {
    final cleanTitle = title.trim();
    if (cleanTitle.isEmpty) return;

    final slug = cleanTitle
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-z0-9]+'), '_')
        .replaceAll(RegExp(r'^_|_$'), '');
    final id =
        '${slug.isEmpty ? 'cat' : slug}_${DateTime.now().millisecondsSinceEpoch}';

    setState(() {
      _categories.add(CategoryDef(id: id, title: cleanTitle));
      _activeIndex = _categories.length - 1;
    });
    _persistCategories();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_pageController.hasClients) {
        _pageController.animateToPage(
          _activeIndex,
          duration: const Duration(milliseconds: 260),
          curve: Curves.easeOutCubic,
        );
      }
    });
  }

  void _deleteCategory(String id) {
    if (id == kTenekeCategoryId) return;
    if (_categories.length <= 1) return;
    final removeIdx = _categories.indexWhere((c) => c.id == id);
    if (removeIdx < 0) return;

    setState(() {
      _categories.removeAt(removeIdx);
      if (_activeIndex >= _categories.length) {
        _activeIndex = _categories.length - 1;
      } else if (removeIdx < _activeIndex) {
        _activeIndex -= 1;
      }
    });
    _persistCategories();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_pageController.hasClients) {
        _pageController.jumpToPage(_activeIndex);
      }
    });
  }

  void _openCategoryManager() {
    showCategoryManagerSheet(
      context: context,
      categories: _categories,
      activeIndex: _activeIndex,
      onAddCategory: _addCategory,
      onDeleteCategory: _deleteCategory,
      onSelectCategory: _selectCategory,
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = context.cosmic;

    return Scaffold(
      backgroundColor: p.canvas,
      appBar: AppBar(
        backgroundColor: p.canvas.withOpacity(0.94),
        surfaceTintColor: Colors.transparent,
        foregroundColor: p.textPrimary,
        elevation: 0,
        titleSpacing: 16,
        title: Row(
          children: [
            // Original logo untouched by theme styling
            ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: Image.asset(
                'assets/icon/app_logo.png',
                width: 34,
                height: 34,
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => Container(
                  width: 34,
                  height: 34,
                  color: const Color(0xFF0F172A),
                  child: const Icon(
                    Icons.scale,
                    color: Colors.white,
                    size: 18,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Kütle Denkliği & Ortalama',
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: p.textPrimary,
                      letterSpacing: -0.2,
                    ),
                  ),
                  Text(
                    'Net Ağırlık ve 1 Adet Net Ağırlık',
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 11,
                      color: p.textMuted,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: InkWell(
              onTap: () => showCosmicThemePicker(
                context: context,
                currentTheme: widget.currentTheme,
                onSelectTheme: widget.onSelectTheme,
              ),
              borderRadius: BorderRadius.circular(99),
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
                decoration: BoxDecoration(
                  color: p.surfaceElevated.withOpacity(0.9),
                  borderRadius: BorderRadius.circular(99),
                  border: Border.all(color: p.borderSubtle),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 10,
                      height: 10,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: p.buttonGradient,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Icon(
                      Icons.auto_awesome_rounded,
                      size: 16,
                      color: p.textPrimary,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(48),
          child: Container(
            height: 48,
            padding: const EdgeInsets.fromLTRB(12, 2, 12, 8),
            decoration: BoxDecoration(
              border: Border(
                bottom: BorderSide(color: p.borderSubtle, width: 0.8),
              ),
            ),
            child: Row(
              children: [
                Expanded(
                  child: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    physics: const BouncingScrollPhysics(),
                    child: Row(
                      children: List.generate(_categories.length, (i) {
                        final cat = _categories[i];
                        final selected = i == _activeIndex;
                        return Padding(
                          padding: const EdgeInsets.only(right: 6),
                          child: InkWell(
                            onTap: () => _selectCategory(i),
                            onLongPress: _openCategoryManager,
                            borderRadius: BorderRadius.circular(99),
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 200),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 7,
                              ),
                              decoration: BoxDecoration(
                                gradient: selected ? p.buttonGradient : null,
                                color: selected
                                    ? null
                                    : p.surfaceElevated.withOpacity(0.55),
                                borderRadius: BorderRadius.circular(99),
                                border: selected
                                    ? null
                                    : Border.all(color: p.borderSubtle),
                              ),
                              child: Text(
                                cat.title,
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: selected
                                      ? FontWeight.w700
                                      : FontWeight.w500,
                                  color: selected ? Colors.white : p.textMuted,
                                ),
                              ),
                            ),
                          ),
                        );
                      }),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Tooltip(
                  message: 'Sekme Ekle / Sil',
                  child: InkWell(
                    onTap: _openCategoryManager,
                    borderRadius: BorderRadius.circular(99),
                    child: Container(
                      width: 34,
                      height: 34,
                      decoration: BoxDecoration(
                        color: p.surfaceElevated.withOpacity(0.9),
                        shape: BoxShape.circle,
                        border: Border.all(color: p.borderSubtle),
                      ),
                      child: Icon(
                        Icons.add_rounded,
                        size: 19,
                        color: p.accent,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
      body: Stack(
        children: [
          // Subtle ambient space glow (transparent in Classic Light)
          if (p.glowPrimary.alpha > 0)
            Positioned(
              top: -120,
              right: -80,
              child: IgnorePointer(
                child: Container(
                  width: 320,
                  height: 320,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: RadialGradient(
                      colors: [p.glowPrimary, Colors.transparent],
                    ),
                  ),
                ),
              ),
            ),
          if (p.glowAccent.alpha > 0)
            Positioned(
              top: 140,
              left: -110,
              child: IgnorePointer(
                child: Container(
                  width: 280,
                  height: 280,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: RadialGradient(
                      colors: [p.glowAccent, Colors.transparent],
                    ),
                  ),
                ),
              ),
            ),

          // Swipeable category pages
          PageView.builder(
            controller: _pageController,
            itemCount: _categories.length,
            onPageChanged: (index) {
              setState(() {
                _activeIndex = index;
              });
            },
            itemBuilder: (context, index) {
              final cat = _categories[index];
              if (cat.id == kTenekeCategoryId) {
                return const TenekeTabView(key: ValueKey(kTenekeCategoryId));
              }
              if (cat.id == 'helva') {
                return const HelvaTabView(key: ValueKey('helva'));
              }
              return CategoryTabView(
                key: ValueKey(cat.id),
                category: cat,
              );
            },
          ),
        ],
      ),
    );
  }
}
