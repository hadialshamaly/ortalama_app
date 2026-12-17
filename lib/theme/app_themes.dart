import 'package:flutter/material.dart';

enum AppThemeId {
  nebulaNight,
  deepSpace,
  eclipseRose,
  classicLight,
}

@immutable
class CosmicPalette extends ThemeExtension<CosmicPalette> {
  final AppThemeId id;
  final String name;
  final String subtitle;
  final Brightness brightness;
  final Color canvas;
  final Color canvasAlt;
  final Color surface;
  final Color surfaceElevated;
  final Color inputFill;
  final Color borderSubtle;
  final Color primary;
  final Color accent;
  final Color glowPrimary;
  final Color glowAccent;
  final Color textPrimary;
  final Color textSecondary;
  final Color textMuted;
  final Color success;
  final Color warning;
  final Color danger;

  const CosmicPalette({
    required this.id,
    required this.name,
    required this.subtitle,
    required this.brightness,
    required this.canvas,
    required this.canvasAlt,
    required this.surface,
    required this.surfaceElevated,
    required this.inputFill,
    required this.borderSubtle,
    required this.primary,
    required this.accent,
    required this.glowPrimary,
    required this.glowAccent,
    required this.textPrimary,
    required this.textSecondary,
    required this.textMuted,
    required this.success,
    required this.warning,
    required this.danger,
  });

  bool get isDark => brightness == Brightness.dark;

  LinearGradient get heroGradient => LinearGradient(
        colors: isDark
            ? [
                Color.lerp(surfaceElevated, primary, 0.24)!,
                Color.lerp(surface, accent, 0.20)!,
              ]
            : [
                primary,
                Color.lerp(primary, accent, 0.45)!,
              ],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      );

  LinearGradient get buttonGradient => LinearGradient(
        colors: [primary, accent],
        begin: Alignment.centerLeft,
        end: Alignment.centerRight,
      );

  @override
  CosmicPalette copyWith({
    AppThemeId? id,
    String? name,
    String? subtitle,
    Brightness? brightness,
    Color? canvas,
    Color? canvasAlt,
    Color? surface,
    Color? surfaceElevated,
    Color? inputFill,
    Color? borderSubtle,
    Color? primary,
    Color? accent,
    Color? glowPrimary,
    Color? glowAccent,
    Color? textPrimary,
    Color? textSecondary,
    Color? textMuted,
    Color? success,
    Color? warning,
    Color? danger,
  }) {
    return CosmicPalette(
      id: id ?? this.id,
      name: name ?? this.name,
      subtitle: subtitle ?? this.subtitle,
      brightness: brightness ?? this.brightness,
      canvas: canvas ?? this.canvas,
      canvasAlt: canvasAlt ?? this.canvasAlt,
      surface: surface ?? this.surface,
      surfaceElevated: surfaceElevated ?? this.surfaceElevated,
      inputFill: inputFill ?? this.inputFill,
      borderSubtle: borderSubtle ?? this.borderSubtle,
      primary: primary ?? this.primary,
      accent: accent ?? this.accent,
      glowPrimary: glowPrimary ?? this.glowPrimary,
      glowAccent: glowAccent ?? this.glowAccent,
      textPrimary: textPrimary ?? this.textPrimary,
      textSecondary: textSecondary ?? this.textSecondary,
      textMuted: textMuted ?? this.textMuted,
      success: success ?? this.success,
      warning: warning ?? this.warning,
      danger: danger ?? this.danger,
    );
  }

  @override
  CosmicPalette lerp(ThemeExtension<CosmicPalette>? other, double t) {
    if (other is! CosmicPalette) return this;
    return CosmicPalette(
      id: t < 0.5 ? id : other.id,
      name: t < 0.5 ? name : other.name,
      subtitle: t < 0.5 ? subtitle : other.subtitle,
      brightness: t < 0.5 ? brightness : other.brightness,
      canvas: Color.lerp(canvas, other.canvas, t)!,
      canvasAlt: Color.lerp(canvasAlt, other.canvasAlt, t)!,
      surface: Color.lerp(surface, other.surface, t)!,
      surfaceElevated: Color.lerp(surfaceElevated, other.surfaceElevated, t)!,
      inputFill: Color.lerp(inputFill, other.inputFill, t)!,
      borderSubtle: Color.lerp(borderSubtle, other.borderSubtle, t)!,
      primary: Color.lerp(primary, other.primary, t)!,
      accent: Color.lerp(accent, other.accent, t)!,
      glowPrimary: Color.lerp(glowPrimary, other.glowPrimary, t)!,
      glowAccent: Color.lerp(glowAccent, other.glowAccent, t)!,
      textPrimary: Color.lerp(textPrimary, other.textPrimary, t)!,
      textSecondary: Color.lerp(textSecondary, other.textSecondary, t)!,
      textMuted: Color.lerp(textMuted, other.textMuted, t)!,
      success: Color.lerp(success, other.success, t)!,
      warning: Color.lerp(warning, other.warning, t)!,
      danger: Color.lerp(danger, other.danger, t)!,
    );
  }
}

class AppThemes {
  static const CosmicPalette nebulaNight = CosmicPalette(
    id: AppThemeId.nebulaNight,
    name: 'Nebula Night',
    subtitle: 'Mor & Pembe Uzay Gecesi',
    brightness: Brightness.dark,
    canvas: Color(0xFF090614),
    canvasAlt: Color(0xFF120B24),
    surface: Color(0xFF130E26),
    surfaceElevated: Color(0xFF1B1435),
    inputFill: Color(0xFF191230),
    borderSubtle: Color(0x28C084FC),
    primary: Color(0xFFA855F7),
    accent: Color(0xFFF472B6),
    glowPrimary: Color(0x33A855F7),
    glowAccent: Color(0x28EC4899),
    textPrimary: Color(0xFFF8F5FF),
    textSecondary: Color(0xFFC4B5DF),
    textMuted: Color(0xFF8B7BA8),
    success: Color(0xFF34D399),
    warning: Color(0xFFFBBF24),
    danger: Color(0xFFFB7185),
  );

  static const CosmicPalette deepSpace = CosmicPalette(
    id: AppThemeId.deepSpace,
    name: 'Deep Space',
    subtitle: 'Karanlık Gece & Aurora',
    brightness: Brightness.dark,
    canvas: Color(0xFF050814),
    canvasAlt: Color(0xFF0A1128),
    surface: Color(0xFF0C1224),
    surfaceElevated: Color(0xFF131C36),
    inputFill: Color(0xFF111931),
    borderSubtle: Color(0x26818CF8),
    primary: Color(0xFF818CF8),
    accent: Color(0xFF38BDF8),
    glowPrimary: Color(0x306366F1),
    glowAccent: Color(0x2438BDF8),
    textPrimary: Color(0xFFF1F5FF),
    textSecondary: Color(0xFFB4C2E0),
    textMuted: Color(0xFF7384A8),
    success: Color(0xFF2DD4BF),
    warning: Color(0xFFFBBF24),
    danger: Color(0xFFF87171),
  );

  static const CosmicPalette eclipseRose = CosmicPalette(
    id: AppThemeId.eclipseRose,
    name: 'Eclipse Rose',
    subtitle: 'Koyu Gül & Galaksi',
    brightness: Brightness.dark,
    canvas: Color(0xFF0D0610),
    canvasAlt: Color(0xFF1A0B20),
    surface: Color(0xFF160D1D),
    surfaceElevated: Color(0xFF22132B),
    inputFill: Color(0xFF1D1025),
    borderSubtle: Color(0x2AF472B6),
    primary: Color(0xFFEC4899),
    accent: Color(0xFFC084FC),
    glowPrimary: Color(0x33EC4899),
    glowAccent: Color(0x26A855F7),
    textPrimary: Color(0xFFFFF5FA),
    textSecondary: Color(0xFFD8B8CE),
    textMuted: Color(0xFF96758C),
    success: Color(0xFF34D399),
    warning: Color(0xFFFBBF24),
    danger: Color(0xFFFB7185),
  );

  static const CosmicPalette classicLight = CosmicPalette(
    id: AppThemeId.classicLight,
    name: 'Klasik Beyaz',
    subtitle: 'Orijinal Sade Açık Tema',
    brightness: Brightness.light,
    canvas: Color(0xFFF3F6F8),
    canvasAlt: Color(0xFFEAEFF3),
    surface: Color(0xFFFFFFFF),
    surfaceElevated: Color(0xFFF8FAFC),
    inputFill: Color(0xFFFFFFFF),
    borderSubtle: Color(0xFFE2E8F0),
    primary: Color(0xFF0F766E),
    accent: Color(0xFF0D9488),
    glowPrimary: Color(0x00000000),
    glowAccent: Color(0x00000000),
    textPrimary: Color(0xFF0F172A),
    textSecondary: Color(0xFF334155),
    textMuted: Color(0xFF64748B),
    success: Color(0xFF059669),
    warning: Color(0xFFD97706),
    danger: Color(0xFFE11D48),
  );

  static const List<CosmicPalette> all = [
    nebulaNight,
    deepSpace,
    eclipseRose,
    classicLight,
  ];

  static CosmicPalette paletteFor(AppThemeId id) {
    switch (id) {
      case AppThemeId.nebulaNight:
        return nebulaNight;
      case AppThemeId.deepSpace:
        return deepSpace;
      case AppThemeId.eclipseRose:
        return eclipseRose;
      case AppThemeId.classicLight:
        return classicLight;
    }
  }

  static AppThemeId fromStorage(String? raw) {
    for (final id in AppThemeId.values) {
      if (id.name == raw) return id;
    }
    return AppThemeId.nebulaNight;
  }

  static ThemeData buildThemeData(AppThemeId id) {
    final p = paletteFor(id);
    final isDark = p.isDark;

    final colorScheme = ColorScheme(
      brightness: p.brightness,
      primary: p.primary,
      onPrimary: Colors.white,
      secondary: p.accent,
      onSecondary: Colors.white,
      error: p.danger,
      onError: Colors.white,
      surface: p.surface,
      onSurface: p.textPrimary,
      primaryContainer: p.primary.withOpacity(isDark ? 0.22 : 0.12),
      onPrimaryContainer: isDark ? p.textPrimary : p.primary,
      secondaryContainer: p.accent.withOpacity(isDark ? 0.22 : 0.12),
      onSecondaryContainer: isDark ? p.textPrimary : p.accent,
      outline: p.borderSubtle,
      surfaceContainerHighest: p.surfaceElevated,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: p.brightness,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: p.canvas,
      dividerColor: p.borderSubtle,
      extensions: [p],
      textTheme: ThemeData(brightness: p.brightness).textTheme.apply(
            bodyColor: p.textPrimary,
            displayColor: p.textPrimary,
          ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: p.inputFill,
        isDense: true,
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        labelStyle: TextStyle(
          color: p.textMuted,
          fontSize: 13,
          fontWeight: FontWeight.w500,
        ),
        floatingLabelStyle: TextStyle(
          color: p.accent,
          fontSize: 12.5,
          fontWeight: FontWeight.w600,
        ),
        hintStyle: TextStyle(color: p.textMuted, fontSize: 13.5),
        suffixStyle: TextStyle(
          color: p.textMuted,
          fontSize: 12.5,
          fontWeight: FontWeight.w600,
        ),
        prefixIconColor: p.textMuted,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: p.borderSubtle, width: 1),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: p.accent, width: 1.5),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: p.surfaceElevated,
        contentTextStyle: TextStyle(
          color: p.textPrimary,
          fontWeight: FontWeight.w500,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: BorderSide(color: p.borderSubtle),
        ),
      ),
      dropdownMenuTheme: DropdownMenuThemeData(
        menuStyle: MenuStyle(
          backgroundColor: WidgetStatePropertyAll(p.surfaceElevated),
          shape: WidgetStatePropertyAll(
            RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
              side: BorderSide(color: p.borderSubtle),
            ),
          ),
        ),
      ),
    );
  }
}

extension CosmicPaletteContext on BuildContext {
  CosmicPalette get cosmic =>
      Theme.of(this).extension<CosmicPalette>() ?? AppThemes.nebulaNight;
}
