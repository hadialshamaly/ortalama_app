class UnitTarePreset {
  final String name;
  final String categoryId;
  final double koliTavaPerKoli;
  final double? shrinkPerKoli;
  final double labelPerUnit;
  final double otherTare;

  const UnitTarePreset({
    required this.name,
    required this.categoryId,
    required this.koliTavaPerKoli,
    this.shrinkPerKoli,
    required this.labelPerUnit,
    this.otherTare = 0.0,
  });

  /// True when the product is packed in a cardboard box (karton) with no shrink nylon.
  bool get isCarton => shrinkPerKoli == null || shrinkPerKoli! <= 0;
}

class PartialTareCalculation {
  final double koliTavaTare;
  final double shrinkTare;
  final double labelTare;
  final double otherTare;

  const PartialTareCalculation({
    required this.koliTavaTare,
    required this.shrinkTare,
    required this.labelTare,
    required this.otherTare,
  });

  double get totalPackagingTare =>
      koliTavaTare + shrinkTare + labelTare + otherTare;

  factory PartialTareCalculation.compute({
    required int koli,
    required int adet,
    required double koliTavaPerKoli,
    required double? shrinkPerKoli,
    required bool isCarton,
    required double labelPerUnit,
    double otherValue = 0.0,
    bool otherPerKoli = false,
  }) {
    final safeKoli = koli < 0 ? 0 : koli;
    final safeAdet = adet < 0 ? 0 : adet;
    final safeKoliTava = koliTavaPerKoli < 0 ? 0.0 : koliTavaPerKoli;
    final safeShrink =
        (isCarton || shrinkPerKoli == null || shrinkPerKoli < 0)
            ? 0.0
            : shrinkPerKoli;
    final safeLabel = labelPerUnit < 0 ? 0.0 : labelPerUnit;
    final safeOther = otherValue < 0 ? 0.0 : otherValue;

    return PartialTareCalculation(
      koliTavaTare: safeKoli * safeKoliTava,
      shrinkTare: isCarton ? 0.0 : safeKoli * safeShrink,
      labelTare: safeAdet * safeLabel,
      otherTare: otherPerKoli ? safeKoli * safeOther : safeOther,
    );
  }
}

/// Raw per-unit tare values extracted from:
/// - Recel_Hatti_Kutle_Denkligi.xlsx
/// - Pekmez_Hatti_Kutle_Denkligi.xlsx
/// - Tahin_Hatti_Kutle_Denkligi.xlsx
const List<UnitTarePreset> kUnitTareCatalog = [
  // ================= REÇEL HATTI =================
  UnitTarePreset(
    name: 'İlkgün 2000g Reçeli',
    categoryId: 'recel',
    koliTavaPerKoli: 0.25,
    shrinkPerKoli: null,
    labelPerUnit: 0.00171,
  ),
  UnitTarePreset(
    name: 'İlkgün 1000g Reçeli',
    categoryId: 'recel',
    koliTavaPerKoli: 0.153,
    shrinkPerKoli: null,
    labelPerUnit: 0.00127,
  ),
  UnitTarePreset(
    name: 'İlkgün 380g vişne - çilek',
    categoryId: 'recel',
    koliTavaPerKoli: 0.139,
    shrinkPerKoli: null,
    labelPerUnit: 0.00109,
  ),
  UnitTarePreset(
    name: 'Boltane 2000g Reçeli',
    categoryId: 'recel',
    koliTavaPerKoli: 0.048,
    shrinkPerKoli: 0.028,
    labelPerUnit: 0.00166,
  ),
  UnitTarePreset(
    name: 'Boltane 380g Reçeli',
    categoryId: 'recel',
    koliTavaPerKoli: 0.04,
    shrinkPerKoli: 0.023,
    labelPerUnit: 0.00123,
  ),
  UnitTarePreset(
    name: 'MİGROS 380g Reçeli',
    categoryId: 'recel',
    koliTavaPerKoli: 0.04,
    shrinkPerKoli: 0.023,
    labelPerUnit: 0.00128,
  ),
  UnitTarePreset(
    name: 'MİGROS 360g Reçeli',
    categoryId: 'recel',
    koliTavaPerKoli: 0.039,
    shrinkPerKoli: 0.018,
    labelPerUnit: 0.00107,
  ),
  UnitTarePreset(
    name: 'T.K 380g Reçeli',
    categoryId: 'recel',
    koliTavaPerKoli: 0.13,
    shrinkPerKoli: null,
    labelPerUnit: 0.00069,
  ),
  UnitTarePreset(
    name: 'Bahçemiz K.Ç 300g Reçeli',
    categoryId: 'recel',
    koliTavaPerKoli: 0.034,
    shrinkPerKoli: 0.021,
    labelPerUnit: 0.00111,
  ),
  UnitTarePreset(
    name: 'Bahçemiz K.Ç 380g Reçeli',
    categoryId: 'recel',
    koliTavaPerKoli: 0.04,
    shrinkPerKoli: 0.023,
    labelPerUnit: 0.00125,
  ),
  UnitTarePreset(
    name: 'Bahçemiz K.Ç 800g Reçeli',
    categoryId: 'recel',
    koliTavaPerKoli: 0.045,
    shrinkPerKoli: 0.027,
    labelPerUnit: 0.00139,
  ),
  UnitTarePreset(
    name: 'Bahçemiz K.Ç 1800g Reçeli',
    categoryId: 'recel',
    koliTavaPerKoli: 0.042,
    shrinkPerKoli: 0.029,
    labelPerUnit: 0.00157,
  ),
  UnitTarePreset(
    name: 'Carrfour 380g Reçeli',
    categoryId: 'recel',
    koliTavaPerKoli: 0.04,
    shrinkPerKoli: 0.023,
    labelPerUnit: 0.00125,
  ),
  UnitTarePreset(
    name: 'Carrfour 700g Reçeli',
    categoryId: 'recel',
    koliTavaPerKoli: 0.065,
    shrinkPerKoli: 0.034,
    labelPerUnit: 0.00155,
  ),
  UnitTarePreset(
    name: 'Carrfour 2000g Reçeli',
    categoryId: 'recel',
    koliTavaPerKoli: 0.048,
    shrinkPerKoli: 0.028,
    labelPerUnit: 0.00169,
  ),
  UnitTarePreset(
    name: 'Şitoğlu 800gr çilek - vişne',
    categoryId: 'recel',
    koliTavaPerKoli: 0.05,
    shrinkPerKoli: 0.033,
    labelPerUnit: 0.00121,
  ),
  UnitTarePreset(
    name: 'Şitoğlu 1800gr Reçeli',
    categoryId: 'recel',
    koliTavaPerKoli: 0.044,
    shrinkPerKoli: 0.026,
    labelPerUnit: 0.00188,
  ),

  // ================= PEKMEZ HATTI =================
  UnitTarePreset(
    name: 'HUN 600gr Harnup',
    categoryId: 'pekmez',
    koliTavaPerKoli: 0.023,
    shrinkPerKoli: 0.028,
    labelPerUnit: 0.0019,
  ),
  UnitTarePreset(
    name: 'Serel 400gr Üzüm Pekmezi',
    categoryId: 'pekmez',
    koliTavaPerKoli: 0.166,
    shrinkPerKoli: null,
    labelPerUnit: 0.00052,
  ),
  UnitTarePreset(
    name: 'Taşkale 800gr Üzüm Pekmezi',
    categoryId: 'pekmez',
    koliTavaPerKoli: 0.0268,
    shrinkPerKoli: 0.0223,
    labelPerUnit: 0.00178,
  ),
  UnitTarePreset(
    name: 'MİGROS 800gr Üzüm Pekmezi',
    categoryId: 'pekmez',
    koliTavaPerKoli: 0.058,
    shrinkPerKoli: 0.034,
    labelPerUnit: 0.00166,
  ),
  UnitTarePreset(
    name: 'Serel 800gr Harnup Pekmezi',
    categoryId: 'pekmez',
    koliTavaPerKoli: 0.139,
    shrinkPerKoli: null,
    labelPerUnit: 0.00052,
  ),
  UnitTarePreset(
    name: 'Şitoğlu Keçi. 640gr Pekmezi (HURMA ÖZÜ +)',
    categoryId: 'pekmez',
    koliTavaPerKoli: 0.166,
    shrinkPerKoli: null,
    labelPerUnit: 0.00209,
  ),
  UnitTarePreset(
    name: 'HUN 800gr Üzüm Pekmezi',
    categoryId: 'pekmez',
    koliTavaPerKoli: 0.057,
    shrinkPerKoli: 0.031,
    labelPerUnit: 0.00166,
  ),
  UnitTarePreset(
    name: 'Şitoğlu 1000gr Üzüm Pekmezi',
    categoryId: 'pekmez',
    koliTavaPerKoli: 0.045,
    shrinkPerKoli: 0.032,
    labelPerUnit: 0.00054,
  ),
  UnitTarePreset(
    name: 'Şitoğlu 1500gr Üzüm Pekmezi',
    categoryId: 'pekmez',
    koliTavaPerKoli: 0.066,
    shrinkPerKoli: 0.046,
    labelPerUnit: 0.00066,
  ),
  UnitTarePreset(
    name: 'Şitoğlu 800gr Üzüm Pekmezi',
    categoryId: 'pekmez',
    koliTavaPerKoli: 0.058,
    shrinkPerKoli: 0.035,
    labelPerUnit: 0.00119,
  ),
  UnitTarePreset(
    name: 'Şitoğlu 1000gr Kış Pekmezi',
    categoryId: 'pekmez',
    koliTavaPerKoli: 0.037,
    shrinkPerKoli: 0.032,
    labelPerUnit: 0.0006,
  ),
  UnitTarePreset(
    name: 'T.K 800gr Üzüm Pek.',
    categoryId: 'pekmez',
    koliTavaPerKoli: 0.077,
    shrinkPerKoli: 0.041,
    labelPerUnit: 0.00185,
  ),
  UnitTarePreset(
    name: 'T.K 450gr DUT Pekmezi',
    categoryId: 'pekmez',
    koliTavaPerKoli: 0.046,
    shrinkPerKoli: 0.032,
    labelPerUnit: 0.00053,
  ),

  // ================= TAHİN HATTI =================
  UnitTarePreset(
    name: 'T.K 300gr TAHİN',
    categoryId: 'tahin',
    koliTavaPerKoli: 0.04,
    shrinkPerKoli: 0.026,
    labelPerUnit: 0.00098,
  ),
  UnitTarePreset(
    name: 'T.K 600gr TAHİN',
    categoryId: 'tahin',
    koliTavaPerKoli: 0.048,
    shrinkPerKoli: 0.034,
    labelPerUnit: 0.0012,
  ),
  UnitTarePreset(
    name: 'Şitoğlu 600gr TAHİN',
    categoryId: 'tahin',
    koliTavaPerKoli: 0.065,
    shrinkPerKoli: 0.034,
    labelPerUnit: 0.00155,
  ),
  UnitTarePreset(
    name: 'Şitoğlu 1200gr',
    categoryId: 'tahin',
    koliTavaPerKoli: 0.065,
    shrinkPerKoli: 0.04,
    labelPerUnit: 0.00086,
  ),
  UnitTarePreset(
    name: 'Şitoğlu 760gr',
    categoryId: 'tahin',
    koliTavaPerKoli: 0.035,
    shrinkPerKoli: 0.034,
    labelPerUnit: 0.00068,
  ),
  UnitTarePreset(
    name: 'Şitoğlu 470gr',
    categoryId: 'tahin',
    koliTavaPerKoli: 0.04,
    shrinkPerKoli: 0.023,
    labelPerUnit: 0.0045,
  ),
  UnitTarePreset(
    name: 'MİGROS 600gr',
    categoryId: 'tahin',
    koliTavaPerKoli: 0.065,
    shrinkPerKoli: 0.034,
    labelPerUnit: 0.00169,
  ),
  UnitTarePreset(
    name: 'HUN 600gr TAHİN',
    categoryId: 'tahin',
    koliTavaPerKoli: 0.057,
    shrinkPerKoli: 0.031,
    labelPerUnit: 0.00166,
  ),
  UnitTarePreset(
    name: 'Carrfour 600gr T.',
    categoryId: 'tahin',
    koliTavaPerKoli: 0.065,
    shrinkPerKoli: 0.034,
    labelPerUnit: 0.00165,
  ),
  UnitTarePreset(
    name: 'Carrfour 290g T.',
    categoryId: 'tahin',
    koliTavaPerKoli: 0.04,
    shrinkPerKoli: 0.026,
    labelPerUnit: 0.00125,
  ),
  UnitTarePreset(
    name: 'Carrfour 390g T.',
    categoryId: 'tahin',
    koliTavaPerKoli: 0.045,
    shrinkPerKoli: 0.029,
    labelPerUnit: 0.00132,
  ),
  UnitTarePreset(
    name: 'Carrfour 1200gr T.',
    categoryId: 'tahin',
    koliTavaPerKoli: 0.065,
    shrinkPerKoli: 0.04,
    labelPerUnit: 0.00082,
  ),
  UnitTarePreset(
    name: 'Carrfour 760gr T.',
    categoryId: 'tahin',
    koliTavaPerKoli: 0.045,
    shrinkPerKoli: 0.034,
    labelPerUnit: 0.00064,
  ),
  UnitTarePreset(
    name: 'Carrfour 470g T.',
    categoryId: 'tahin',
    koliTavaPerKoli: 0.04,
    shrinkPerKoli: 0.023,
    labelPerUnit: 0.00042,
  ),
  UnitTarePreset(
    name: 'Serel 600gr TAHİN',
    categoryId: 'tahin',
    koliTavaPerKoli: 0.2,
    shrinkPerKoli: null,
    labelPerUnit: 0.00052,
  ),
  UnitTarePreset(
    name: 'Serel 1000gr TAHİN',
    categoryId: 'tahin',
    koliTavaPerKoli: 0.185,
    shrinkPerKoli: null,
    labelPerUnit: 0.00073,
  ),
];

List<UnitTarePreset> unitPresetsForCategory(String categoryId) {
  final matches =
      kUnitTareCatalog.where((p) => p.categoryId == categoryId).toList();
  return matches.isNotEmpty ? matches : kUnitTareCatalog;
}

UnitTarePreset? findMatchingUnitPreset(String categoryId, String marka) {
  final q = marka.trim().toLowerCase();
  if (q.isEmpty) return null;
  for (final preset in kUnitTareCatalog) {
    if (preset.categoryId == categoryId && preset.name.toLowerCase() == q) {
      return preset;
    }
  }
  for (final preset in kUnitTareCatalog) {
    if (preset.name.toLowerCase() == q) {
      return preset;
    }
  }
  return null;
}

/// Fixed product preset from Helva_Hatti_Kutle_Denkligi-v.xlsx.
/// Helva products have NO shrink nylon and NO diğer tare.
class HelvaProductPreset {
  final String name;
  final int standardKoli;
  final int unitsPerKoli;

  /// Packaging tare per 1 unit (adet), in grams (Excel column H: DARA).
  final double daraPerUnitGrams;

  /// Carton/box tare per 1 koli, in kilograms (Excel column I: KOLİ/TAVA DARASI).
  final double koliPerKoliKg;

  /// Label/band tare per 1 unit (adet), in grams (Excel column K: ETİKET/GARANTİ BANDI).
  final double labelPerUnitGrams;

  const HelvaProductPreset({
    required this.name,
    required this.standardKoli,
    required this.unitsPerKoli,
    required this.daraPerUnitGrams,
    required this.koliPerKoliKg,
    required this.labelPerUnitGrams,
  });

  int get standardAdet => standardKoli * unitsPerKoli;

  double daraKgForAdet(int adet) =>
      adet > 0 ? (adet * daraPerUnitGrams) / 1000.0 : 0.0;

  double koliKgForKoli(int koli) => koli > 0 ? koli * koliPerKoliKg : 0.0;

  double labelKgForAdet(int adet) =>
      adet > 0 ? (adet * labelPerUnitGrams) / 1000.0 : 0.0;

  double get fullPalletDaraKg => daraKgForAdet(standardAdet);
  double get fullPalletKoliKg => koliKgForKoli(standardKoli);
  double get fullPalletLabelKg => labelKgForAdet(standardAdet);

  Map<String, dynamic> toJson() => {
        'name': name,
        'standardKoli': standardKoli,
        'unitsPerKoli': unitsPerKoli,
        'daraPerUnitGrams': daraPerUnitGrams,
        'koliPerKoliKg': koliPerKoliKg,
        'labelPerUnitGrams': labelPerUnitGrams,
      };

  factory HelvaProductPreset.fromJson(Map<String, dynamic> json) {
    return HelvaProductPreset(
      name: (json['name'] ?? '') as String,
      standardKoli: (json['standardKoli'] as num?)?.toInt() ?? 108,
      unitsPerKoli: (json['unitsPerKoli'] as num?)?.toInt() ?? 12,
      daraPerUnitGrams: (json['daraPerUnitGrams'] as num?)?.toDouble() ?? 0.0,
      koliPerKoliKg: (json['koliPerKoliKg'] as num?)?.toDouble() ?? 0.0,
      labelPerUnitGrams:
          (json['labelPerUnitGrams'] as num?)?.toDouble() ?? 0.0,
    );
  }
}

/// All 20 fixed Helva presets extracted from Helva_Hatti_Kutle_Denkligi-v.xlsx.
const List<HelvaProductPreset> kHelvaCatalog = [
  HelvaProductPreset(
    name: 'Serel 500gr A.F',
    standardKoli: 216,
    unitsPerKoli: 6,
    daraPerUnitGrams: 24,
    koliPerKoliKg: 0.1,
    labelPerUnitGrams: 3.97,
  ),
  HelvaProductPreset(
    name: 'Serel 500gr Sade',
    standardKoli: 108,
    unitsPerKoli: 12,
    daraPerUnitGrams: 24,
    koliPerKoliKg: 0.175,
    labelPerUnitGrams: 3.7,
  ),
  HelvaProductPreset(
    name: 'Serel 500gr Kakaolu',
    standardKoli: 108,
    unitsPerKoli: 12,
    daraPerUnitGrams: 24,
    koliPerKoliKg: 0.175,
    labelPerUnitGrams: 3.7,
  ),
  HelvaProductPreset(
    name: 'Serel 500gr Cevizli',
    standardKoli: 216,
    unitsPerKoli: 6,
    daraPerUnitGrams: 24,
    koliPerKoliKg: 0.1,
    labelPerUnitGrams: 3.68,
  ),
  HelvaProductPreset(
    name: 'MİGROS 500gr Sade',
    standardKoli: 77,
    unitsPerKoli: 12,
    daraPerUnitGrams: 27,
    koliPerKoliKg: 0.305,
    labelPerUnitGrams: 3.71,
  ),
  HelvaProductPreset(
    name: 'MİGROS 500gr Kakaolu',
    standardKoli: 77,
    unitsPerKoli: 12,
    daraPerUnitGrams: 27,
    koliPerKoliKg: 0.305,
    labelPerUnitGrams: 3.67,
  ),
  HelvaProductPreset(
    name: 'MİGROS 500gr A.F',
    standardKoli: 77,
    unitsPerKoli: 12,
    daraPerUnitGrams: 27,
    koliPerKoliKg: 0.305,
    labelPerUnitGrams: 3.74,
  ),
  HelvaProductPreset(
    name: 'T.K 500gr A.F',
    standardKoli: 77,
    unitsPerKoli: 12,
    daraPerUnitGrams: 27,
    koliPerKoliKg: 0.29,
    labelPerUnitGrams: 3.78,
  ),
  HelvaProductPreset(
    name: 'T.K 500gr Sade',
    standardKoli: 77,
    unitsPerKoli: 12,
    daraPerUnitGrams: 27,
    koliPerKoliKg: 0.29,
    labelPerUnitGrams: 3.68,
  ),
  HelvaProductPreset(
    name: 'T.K 500gr Keçi',
    standardKoli: 77,
    unitsPerKoli: 12,
    daraPerUnitGrams: 27,
    koliPerKoliKg: 0.29,
    labelPerUnitGrams: 3.8,
  ),
  HelvaProductPreset(
    name: 'Taşkale 500gr Sade',
    standardKoli: 108,
    unitsPerKoli: 12,
    daraPerUnitGrams: 8,
    koliPerKoliKg: 0.145,
    labelPerUnitGrams: 2.75,
  ),
  HelvaProductPreset(
    name: 'Taşkale 500gr Kakaolu',
    standardKoli: 108,
    unitsPerKoli: 12,
    daraPerUnitGrams: 8,
    koliPerKoliKg: 0.145,
    labelPerUnitGrams: 2.87,
  ),
  HelvaProductPreset(
    name: 'Taşkale 500gr A.F',
    standardKoli: 108,
    unitsPerKoli: 12,
    daraPerUnitGrams: 8,
    koliPerKoliKg: 0.145,
    labelPerUnitGrams: 2.99,
  ),
  HelvaProductPreset(
    name: 'Hun 500gr A.F',
    standardKoli: 216,
    unitsPerKoli: 6,
    daraPerUnitGrams: 8,
    koliPerKoliKg: 0.095,
    labelPerUnitGrams: 2.81,
  ),
  HelvaProductPreset(
    name: 'Hun 500gr Cevizli',
    standardKoli: 108,
    unitsPerKoli: 12,
    daraPerUnitGrams: 8,
    koliPerKoliKg: 0.205,
    labelPerUnitGrams: 3.03,
  ),
  HelvaProductPreset(
    name: 'Hun 500gr Sade',
    standardKoli: 108,
    unitsPerKoli: 12,
    daraPerUnitGrams: 8,
    koliPerKoliKg: 0.205,
    labelPerUnitGrams: 2.83,
  ),
  HelvaProductPreset(
    name: 'Hun 500gr Kakaolu',
    standardKoli: 108,
    unitsPerKoli: 12,
    daraPerUnitGrams: 8,
    koliPerKoliKg: 0.205,
    labelPerUnitGrams: 2.74,
  ),
  HelvaProductPreset(
    name: 'Şitoğlu 500gr Sade',
    standardKoli: 77,
    unitsPerKoli: 12,
    daraPerUnitGrams: 27,
    koliPerKoliKg: 0.29,
    labelPerUnitGrams: 3.7,
  ),
  HelvaProductPreset(
    name: 'Şitoğlu 500gr Kakaolu',
    standardKoli: 77,
    unitsPerKoli: 12,
    daraPerUnitGrams: 27,
    koliPerKoliKg: 0.29,
    labelPerUnitGrams: 3.63,
  ),
  HelvaProductPreset(
    name: 'Şitoğlu 500gr A.F',
    standardKoli: 77,
    unitsPerKoli: 12,
    daraPerUnitGrams: 27,
    koliPerKoliKg: 0.29,
    labelPerUnitGrams: 3.68,
  ),
];
