class PalletConfig {
  final String marka;
  final String partiNo;
  final int standardKoli;
  final int unitsPerKoli;
  final double transpaletTare;
  final double koliTavaTare;
  final double shrinkTare;
  final double labelTare;
  final double otherTare;

  const PalletConfig({
    this.marka = '',
    this.partiNo = '',
    this.standardKoli = 108,
    this.unitsPerKoli = 12,
    this.transpaletTare = 435.0,
    this.koliTavaTare = 4.96,
    this.shrinkTare = 3.45,
    this.labelTare = 0.68,
    this.otherTare = 0.0,
  });

  int get standardAdet => standardKoli * unitsPerKoli;

  PalletConfig copyWith({
    String? marka,
    String? partiNo,
    int? standardKoli,
    int? unitsPerKoli,
    double? transpaletTare,
    double? koliTavaTare,
    double? shrinkTare,
    double? labelTare,
    double? otherTare,
  }) {
    return PalletConfig(
      marka: marka ?? this.marka,
      partiNo: partiNo ?? this.partiNo,
      standardKoli: standardKoli ?? this.standardKoli,
      unitsPerKoli: unitsPerKoli ?? this.unitsPerKoli,
      transpaletTare: transpaletTare ?? this.transpaletTare,
      koliTavaTare: koliTavaTare ?? this.koliTavaTare,
      shrinkTare: shrinkTare ?? this.shrinkTare,
      labelTare: labelTare ?? this.labelTare,
      otherTare: otherTare ?? this.otherTare,
    );
  }
}

class SavedProduct {
  final String marka;
  final String partiNo;
  final int standardKoli;
  final int unitsPerKoli;
  final double transpaletTare;
  final double koliTavaTare;
  final double shrinkTare;
  final double labelTare;
  final double otherTare;
  final double lastJarLidTare;

  const SavedProduct({
    required this.marka,
    this.partiNo = '',
    required this.standardKoli,
    required this.unitsPerKoli,
    required this.transpaletTare,
    required this.koliTavaTare,
    required this.shrinkTare,
    required this.labelTare,
    required this.otherTare,
    this.lastJarLidTare = 0.0,
  });

  factory SavedProduct.fromConfig(
    PalletConfig config, {
    double lastJarLidTare = 0.0,
  }) {
    return SavedProduct(
      marka: config.marka.trim(),
      partiNo: config.partiNo.trim(),
      standardKoli: config.standardKoli,
      unitsPerKoli: config.unitsPerKoli,
      transpaletTare: config.transpaletTare,
      koliTavaTare: config.koliTavaTare,
      shrinkTare: config.shrinkTare,
      labelTare: config.labelTare,
      otherTare: config.otherTare,
      lastJarLidTare: lastJarLidTare,
    );
  }

  PalletConfig toConfig() {
    return PalletConfig(
      marka: marka,
      partiNo: partiNo,
      standardKoli: standardKoli,
      unitsPerKoli: unitsPerKoli,
      transpaletTare: transpaletTare,
      koliTavaTare: koliTavaTare,
      shrinkTare: shrinkTare,
      labelTare: labelTare,
      otherTare: otherTare,
    );
  }

  Map<String, dynamic> toJson() => {
        'marka': marka,
        'partiNo': partiNo,
        'standardKoli': standardKoli,
        'unitsPerKoli': unitsPerKoli,
        'transpaletTare': transpaletTare,
        'koliTavaTare': koliTavaTare,
        'shrinkTare': shrinkTare,
        'labelTare': labelTare,
        'otherTare': otherTare,
        'lastJarLidTare': lastJarLidTare,
      };

  factory SavedProduct.fromJson(Map<String, dynamic> json) {
    return SavedProduct(
      marka: (json['marka'] ?? '') as String,
      partiNo: (json['partiNo'] ?? '') as String,
      standardKoli: (json['standardKoli'] as num?)?.toInt() ?? 108,
      unitsPerKoli: (json['unitsPerKoli'] as num?)?.toInt() ?? 12,
      transpaletTare: (json['transpaletTare'] as num?)?.toDouble() ?? 435.0,
      koliTavaTare: (json['koliTavaTare'] as num?)?.toDouble() ?? 0.0,
      shrinkTare: (json['shrinkTare'] as num?)?.toDouble() ?? 0.0,
      labelTare: (json['labelTare'] as num?)?.toDouble() ?? 0.0,
      otherTare: (json['otherTare'] as num?)?.toDouble() ?? 0.0,
      lastJarLidTare: (json['lastJarLidTare'] as num?)?.toDouble() ?? 0.0,
    );
  }
}

class PalletEntry {
  final String id;
  final String marka;
  final String partiNo;
  final int koli;
  final int adet;
  final double grossWeight;
  final double transpaletTare;
  final double palletTare;
  final double jarLidTare;
  final double koliTavaTare;
  final double shrinkTare;
  final double labelTare;
  final double otherTare;
  final bool isFullPallet;

  const PalletEntry({
    required this.id,
    this.marka = '',
    this.partiNo = '',
    required this.koli,
    required this.adet,
    required this.grossWeight,
    required this.transpaletTare,
    required this.palletTare,
    required this.jarLidTare,
    required this.koliTavaTare,
    required this.shrinkTare,
    required this.labelTare,
    required this.otherTare,
    required this.isFullPallet,
  });

  String get displayMarka =>
      marka.trim().isEmpty ? 'İsimsiz Ürün' : marka.trim();

  double get totalTare =>
      transpaletTare +
      palletTare +
      jarLidTare +
      koliTavaTare +
      shrinkTare +
      labelTare +
      otherTare;

  double get netWeightKg => grossWeight - totalTare;

  double get unitNetWeightGrams {
    if (adet <= 0) return 0.0;
    return (netWeightKg * 1000.0) / adet;
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'marka': marka,
        'partiNo': partiNo,
        'koli': koli,
        'adet': adet,
        'grossWeight': grossWeight,
        'transpaletTare': transpaletTare,
        'palletTare': palletTare,
        'jarLidTare': jarLidTare,
        'koliTavaTare': koliTavaTare,
        'shrinkTare': shrinkTare,
        'labelTare': labelTare,
        'otherTare': otherTare,
        'isFullPallet': isFullPallet,
      };

  factory PalletEntry.fromJson(Map<String, dynamic> json) {
    return PalletEntry(
      id: (json['id'] ?? '') as String,
      marka: (json['marka'] ?? '') as String,
      partiNo: (json['partiNo'] ?? '') as String,
      koli: (json['koli'] as num?)?.toInt() ?? 0,
      adet: (json['adet'] as num?)?.toInt() ?? 0,
      grossWeight: (json['grossWeight'] as num?)?.toDouble() ?? 0.0,
      transpaletTare: (json['transpaletTare'] as num?)?.toDouble() ?? 435.0,
      palletTare: (json['palletTare'] as num?)?.toDouble() ?? 0.0,
      jarLidTare: (json['jarLidTare'] as num?)?.toDouble() ?? 0.0,
      koliTavaTare: (json['koliTavaTare'] as num?)?.toDouble() ?? 0.0,
      shrinkTare: (json['shrinkTare'] as num?)?.toDouble() ?? 0.0,
      labelTare: (json['labelTare'] as num?)?.toDouble() ?? 0.0,
      otherTare: (json['otherTare'] as num?)?.toDouble() ?? 0.0,
      isFullPallet: (json['isFullPallet'] as bool?) ?? false,
    );
  }
}

class SessionSummary {
  final int palletCount;
  final int totalKoli;
  final int totalAdet;
  final double totalNetWeightKg;
  final double averagePalletNetKg;
  final double averageUnitNetGrams;
  final double sumUnitNetGrams;
  final double simpleAverageUnitNetGrams;

  const SessionSummary({
    required this.palletCount,
    required this.totalKoli,
    required this.totalAdet,
    required this.totalNetWeightKg,
    required this.averagePalletNetKg,
    required this.averageUnitNetGrams,
    this.sumUnitNetGrams = 0.0,
    this.simpleAverageUnitNetGrams = 0.0,
  });

  factory SessionSummary.fromEntries(List<PalletEntry> entries) {
    if (entries.isEmpty) {
      return const SessionSummary(
        palletCount: 0,
        totalKoli: 0,
        totalAdet: 0,
        totalNetWeightKg: 0.0,
        averagePalletNetKg: 0.0,
        averageUnitNetGrams: 0.0,
        sumUnitNetGrams: 0.0,
        simpleAverageUnitNetGrams: 0.0,
      );
    }

    int sumKoli = 0;
    int sumAdet = 0;
    double sumNet = 0.0;
    double sumUnitGrams = 0.0;

    for (final e in entries) {
      sumKoli += e.koli;
      sumAdet += e.adet;
      sumNet += e.netWeightKg;
      sumUnitGrams += e.unitNetWeightGrams;
    }

    return SessionSummary(
      palletCount: entries.length,
      totalKoli: sumKoli,
      totalAdet: sumAdet,
      totalNetWeightKg: sumNet,
      averagePalletNetKg: sumNet / entries.length,
      averageUnitNetGrams: sumAdet > 0 ? (sumNet * 1000.0) / sumAdet : 0.0,
      sumUnitNetGrams: sumUnitGrams,
      simpleAverageUnitNetGrams: sumUnitGrams / entries.length,
    );
  }
}

class ProductGroup {
  final String productName;
  final List<PalletEntry> entries;
  final SessionSummary summary;

  const ProductGroup({
    required this.productName,
    required this.entries,
    required this.summary,
  });

  static List<ProductGroup> groupEntries(List<PalletEntry> allEntries) {
    final Map<String, List<PalletEntry>> grouped = {};
    final Map<String, String> displayNames = {};

    for (final entry in allEntries) {
      final name = entry.displayMarka;
      final key = name.toLowerCase();
      displayNames.putIfAbsent(key, () => name);
      grouped.putIfAbsent(key, () => []).add(entry);
    }

    return grouped.entries.map((e) {
      return ProductGroup(
        productName: displayNames[e.key]!,
        entries: e.value,
        summary: SessionSummary.fromEntries(e.value),
      );
    }).toList();
  }
}
