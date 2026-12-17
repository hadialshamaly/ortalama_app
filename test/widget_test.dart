import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ortalama_app/data/unit_tare_catalog.dart';
import 'package:ortalama_app/main.dart';
import 'package:ortalama_app/models/pallet_models.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  group('Kütle Denkliği Hesaplamaları', () {
    test('Pekmez 108 koli tam palet (13.11.2026) doğru hesaplanır', () {
      const entry = PalletEntry(
        id: '1',
        koli: 108,
        adet: 1296,
        grossWeight: 1287,
        transpaletTare: 435,
        palletTare: 28,
        jarLidTare: 233,
        koliTavaTare: 4.96,
        shrinkTare: 3.45,
        labelTare: 0.68,
        otherTare: 0,
        isFullPallet: true,
      );

      expect(entry.totalTare, closeTo(705.09, 0.01));
      expect(entry.netWeightKg, closeTo(581.91, 0.01));
      expect(entry.unitNetWeightGrams, closeTo(449.0, 0.05));
    });

    test('Migros 500gr Kakaolu 77 koli tam palet (05.11.2026) doğru hesaplanır',
        () {
      const entry = PalletEntry(
        id: '2',
        koli: 77,
        adet: 924,
        grossWeight: 971,
        transpaletTare: 435,
        palletTare: 21,
        jarLidTare: 24.9,
        koliTavaTare: 23.4,
        shrinkTare: 0,
        labelTare: 3.39,
        otherTare: 0,
        isFullPallet: true,
      );

      expect(entry.totalTare, closeTo(507.69, 0.01));
      expect(entry.netWeightKg, closeTo(463.31, 0.01));
      expect(entry.unitNetWeightGrams, closeTo(501.4, 0.1));
    });

    test('Kısmi palet (483 adet) doğru hesaplanır', () {
      const entry = PalletEntry(
        id: '3',
        koli: 41,
        adet: 483,
        grossWeight: 724,
        transpaletTare: 435,
        palletTare: 20,
        jarLidTare: 13.0,
        koliTavaTare: 12.2,
        shrinkTare: 0,
        labelTare: 1.77,
        otherTare: 0,
        isFullPallet: false,
      );

      expect(entry.netWeightKg, closeTo(242.03, 0.01));
      expect(entry.unitNetWeightGrams, closeTo(501.1, 0.1));
    });

    test(
        'Genel Ortalama (SessionSummary) birden fazla palet için doğru çalışır',
        () {
      const entries = [
        PalletEntry(
          id: '1',
          koli: 108,
          adet: 1296,
          grossWeight: 1287,
          transpaletTare: 435,
          palletTare: 28,
          jarLidTare: 233,
          koliTavaTare: 4.96,
          shrinkTare: 3.45,
          labelTare: 0.68,
          otherTare: 0,
          isFullPallet: true,
        ),
        PalletEntry(
          id: '2',
          koli: 108,
          adet: 1296,
          grossWeight: 1283,
          transpaletTare: 435,
          palletTare: 21,
          jarLidTare: 233,
          koliTavaTare: 4.96,
          shrinkTare: 3.45,
          labelTare: 0.68,
          otherTare: 0,
          isFullPallet: true,
        ),
      ];

      final summary = SessionSummary.fromEntries(entries);
      expect(summary.palletCount, 2);
      expect(summary.totalKoli, 216);
      expect(summary.totalAdet, 2592);
      expect(summary.totalNetWeightKg, closeTo(1166.82, 0.01));
      expect(summary.averagePalletNetKg, closeTo(583.41, 0.01));
      expect(summary.averageUnitNetGrams, closeTo(450.16, 0.05));
      expect(summary.sumUnitNetGrams, closeTo(900.32, 0.05));
      expect(summary.simpleAverageUnitNetGrams, closeTo(450.16, 0.05));
    });

    test('Farklı ürünler kendi ortalama ve listelerinde ayrı gruplanır', () {
      const entries = [
        PalletEntry(
          id: '1',
          marka: 'T.K 450gr Dut Pekmezi',
          koli: 108,
          adet: 1296,
          grossWeight: 1287,
          transpaletTare: 435,
          palletTare: 28,
          jarLidTare: 233,
          koliTavaTare: 4.96,
          shrinkTare: 3.45,
          labelTare: 0.68,
          otherTare: 0,
          isFullPallet: true,
        ),
        PalletEntry(
          id: '2',
          marka: 'Migros 500gr Kakaolu',
          koli: 77,
          adet: 924,
          grossWeight: 971,
          transpaletTare: 435,
          palletTare: 21,
          jarLidTare: 24.9,
          koliTavaTare: 23.4,
          shrinkTare: 0,
          labelTare: 3.39,
          otherTare: 0,
          isFullPallet: true,
        ),
      ];

      final groups = ProductGroup.groupEntries(entries);
      expect(groups.length, 2);
      expect(groups[0].productName, 'T.K 450gr Dut Pekmezi');
      expect(groups[0].summary.averageUnitNetGrams, closeTo(449.0, 0.05));
      expect(groups[1].productName, 'Migros 500gr Kakaolu');
      expect(groups[1].summary.averageUnitNetGrams, closeTo(501.4, 0.1));
    });
  });

  testWidgets('Uygulama açılır, ürünü otomatik kaydeder ve listeye ekler',
      (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(const OrtalamaApp());
    await tester.pumpAndSettle();

    expect(find.text('Kütle Denkliği & Ortalama'), findsOneWidget);
    expect(find.text('Reçel'), findsOneWidget);
    expect(find.text('Tahin'), findsOneWidget);
    expect(find.text('Pekmez'), findsOneWidget);
    expect(find.text('Helva'), findsOneWidget);
    expect(find.text('Nar Sosu'), findsOneWidget);
    expect(find.text('Nar Ekşisi'), findsOneWidget);
    expect(find.text('Tam Palet (108 Koli)'), findsOneWidget);

    await tester.enterText(
      find.widgetWithText(TextField, 'Marka / Ürün'),
      'Dut Pekmezi',
    );
    await tester.enterText(
      find.widgetWithText(TextField, 'Çıkan Ürün Ağırlığı'),
      '1287',
    );
    await tester.enterText(
      find.widgetWithText(TextField, 'Palet Darası'),
      '28',
    );
    await tester.enterText(
      find.widgetWithText(TextField, 'Kavanoz + Kapak Darası'),
      '233',
    );
    await tester.pump();

    expect(find.text('581 kg'), findsOneWidget);
    expect(find.text('449 g'), findsOneWidget);

    await tester.ensureVisible(find.text('Paleti Listeye Ekle'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Paleti Listeye Ekle'));
    await tester.pumpAndSettle();

    // Verify product section table
    await tester.ensureVisible(find.text('Dut Pekmezi — Eklenen Paletler (1)'));
    await tester.pumpAndSettle();
    expect(find.text('Dut Pekmezi — Eklenen Paletler (1)'), findsOneWidget);

    // Scroll back up to verify product was auto-saved in Kayıtlı Ürünler
    await tester.scrollUntilVisible(
      find.text('Dut Pekmezi (108 koli)'),
      -300,
      scrollable: find
          .descendant(
            of: find.byType(ListView),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    expect(find.text('Dut Pekmezi (108 koli)'), findsOneWidget);
  });

  group('Kısmi Palet Birim Hesaplayıcı (Excel Ham Verileri)', () {
    test('Şirinkli üründe (Boltane 380g) kısmi palet daraları doğru hesaplanır',
        () {
      final preset = kUnitTareCatalog
          .firstWhere((p) => p.name == 'Boltane 380g Reçeli');
      expect(preset.isCarton, isFalse);

      final calc = PartialTareCalculation.compute(
        koli: 27,
        adet: 324,
        koliTavaPerKoli: preset.koliTavaPerKoli,
        shrinkPerKoli: preset.shrinkPerKoli,
        isCarton: preset.isCarton,
        labelPerUnit: preset.labelPerUnit,
      );

      expect(calc.koliTavaTare, closeTo(1.08, 0.001));
      expect(calc.shrinkTare, closeTo(0.621, 0.001));
      expect(calc.labelTare, closeTo(0.39852, 0.0001));
      expect(calc.otherTare, 0.0);
    });

    test('Karton üründe (İlkgün 2000g) şirink naylonu hesaplanmaz (0 kg)', () {
      final preset = kUnitTareCatalog
          .firstWhere((p) => p.name == 'İlkgün 2000g Reçeli');
      expect(preset.isCarton, isTrue);

      final calc = PartialTareCalculation.compute(
        koli: 27,
        adet: 324,
        koliTavaPerKoli: preset.koliTavaPerKoli,
        shrinkPerKoli: 0.05, // ignored when isCarton is true
        isCarton: true,
        labelPerUnit: preset.labelPerUnit,
      );

      expect(calc.koliTavaTare, closeTo(6.75, 0.001));
      expect(calc.shrinkTare, 0.0);
      expect(calc.labelTare, closeTo(0.55404, 0.0001));
    });

    testWidgets(
        'Birimden Hesapla yalnızca kısmi palette görünür ve karton ürünü uygular',
        (WidgetTester tester) async {
      SharedPreferences.setMockInitialValues({});
      await tester.pumpWidget(const OrtalamaApp());
      await tester.pumpAndSettle();

      // Full pallet (108 koli) -> Birimden Hesapla should NOT be visible
      expect(find.text('Tam Palet (108 Koli)'), findsOneWidget);
      expect(find.text('Birimden Hesapla'), findsNothing);

      // Change to partial pallet (27 koli = quarter pallet)
      await tester.enterText(
        find.widgetWithText(TextField, 'Koli Sayısı'),
        '27',
      );
      await tester.pumpAndSettle();

      expect(find.text('Kısmi Palet'), findsOneWidget);
      await tester.ensureVisible(find.text('Birimden Hesapla'));
      await tester.pumpAndSettle();
      expect(find.text('Birimden Hesapla'), findsOneWidget);

      // Open calculator sheet
      await tester.tap(find.text('Birimden Hesapla'));
      await tester.pumpAndSettle();

      expect(find.text('Kısmi Palet Birim Hesaplayıcı'), findsOneWidget);

      // Select a carton preset (İlkgün 2000g Reçeli)
      await tester.tap(find.text('İlkgün 2000g Reçeli'));
      await tester.pumpAndSettle();

      // Apply to partial pallet fields
      await tester.tap(find.text('Kısmi Palet Daralarına Uygula'));
      await tester.pumpAndSettle();

      // Verify calculated values applied (27 * 0.25 = 6.75, shrink = 0, 324 * 0.00171 = 0.55)
      final koliTavaField = tester.widget<TextField>(
        find.widgetWithText(TextField, 'Koli / Tava Darası'),
      );
      final shrinkField = tester.widget<TextField>(
        find.widgetWithText(TextField, 'Şirink Naylonu').last,
      );
      final labelField = tester.widget<TextField>(
        find.widgetWithText(TextField, 'Etiket / Garanti Bandı'),
      );

      expect(koliTavaField.controller?.text, '6.75');
      expect(shrinkField.controller?.text, '0');
      expect(labelField.controller?.text, '0.55');
    });

    testWidgets(
        'Kısmi palet girilince hemen değil 2.5 sn sonra otomatik Orana Göre hesaplanır',
        (WidgetTester tester) async {
      SharedPreferences.setMockInitialValues({});
      await tester.pumpWidget(const OrtalamaApp());
      await tester.pumpAndSettle();

      // Default full pallet: 108 koli, koliTava=4.96, shrink=3.45, label=0.68
      // Enter 27 koli (quarter pallet = 25%)
      await tester.enterText(
        find.widgetWithText(TextField, 'Koli Sayısı'),
        '27',
      );
      await tester.pump();

      // After 1 second: should NOT have calculated yet, pending badge visible
      await tester.pump(const Duration(seconds: 1));
      expect(find.text('Orana göre otomatik dolduruluyor...'), findsOneWidget);
      var koliTavaField = tester.widget<TextField>(
        find.widgetWithText(TextField, 'Koli / Tava Darası'),
      );
      expect(koliTavaField.controller?.text, '4.96');

      // Change mind to 54 koli (half pallet = 50%) before timer fires -> resets timer
      await tester.enterText(
        find.widgetWithText(TextField, 'Koli Sayısı'),
        '54',
      );
      await tester.pump(const Duration(milliseconds: 1800));
      // Still not fired because timer reset
      koliTavaField = tester.widget<TextField>(
        find.widgetWithText(TextField, 'Koli / Tava Darası'),
      );
      expect(koliTavaField.controller?.text, '4.96');

      // Complete the remaining delay (total > 2.5s since last edit)
      await tester.pump(const Duration(milliseconds: 900));
      expect(find.text('Orana göre otomatik dolduruluyor...'), findsNothing);

      // Verify proportional values for 54/108 = 0.5:
      // 4.96 * 0.5 = 2.48, 3.45 * 0.5 = 1.73, 0.68 * 0.5 = 0.34
      koliTavaField = tester.widget<TextField>(
        find.widgetWithText(TextField, 'Koli / Tava Darası'),
      );
      final shrinkField = tester.widget<TextField>(
        find.widgetWithText(TextField, 'Şirink Naylonu').last,
      );
      final labelField = tester.widget<TextField>(
        find.widgetWithText(TextField, 'Etiket / Garanti Bandı'),
      );
      expect(koliTavaField.controller?.text, '2.48');
      expect(shrinkField.controller?.text, '1.73');
      expect(labelField.controller?.text, '0.34');
    });
  });

  group('Teneke Sabit Sekmesi', () {
    testWidgets(
        'Teneke sekmesi sabit olarak görünür, 4 ürünü içerir ve adet bazlı hesaplar',
        (WidgetTester tester) async {
      // Simulate older saved categories without Teneke to verify auto-injection
      SharedPreferences.setMockInitialValues({
        'custom_categories_v1': '[{"id":"recel","title":"Reçel"}]',
      });
      await tester.pumpWidget(const OrtalamaApp());
      await tester.pumpAndSettle();

      // Teneke tab must be auto-added and visible
      expect(find.text('Teneke'), findsOneWidget);

      // Tap Teneke tab
      await tester.tap(find.text('Teneke'));
      await tester.pumpAndSettle();

      // Verify all 4 built-in Teneke products
      expect(find.text('Şitoğlu 19kg Tahin'), findsWidgets);
      expect(find.text('Şitoğlu 23kg Pekmezi'), findsOneWidget);
      expect(find.text('Şitoğlu 4kg Tahin'), findsOneWidget);
      expect(find.text('Şitoğlu 24kg Pekmezi'), findsOneWidget);

      // Ensure no Koli / Shrink / Etiket fields exist
      expect(find.text('Koli Sayısı'), findsNothing);
      expect(find.text('Şirink Naylonu'), findsNothing);

      // Enter 20 teneke of Şitoğlu 19kg Tahin:
      // Gross = 860, Transpalet = 435, Palet = 25, Teneke = 18, Diger = 2
      // Total tare = 480.00 kg, Net = 380 kg, 1 Teneke = 19.00 kg
      await tester.enterText(
        find.widgetWithText(TextField, 'Teneke Adedi'),
        '20',
      );
      await tester.enterText(
        find.widgetWithText(TextField, 'Teneke Darası'),
        '18',
      );
      await tester.enterText(
        find.widgetWithText(TextField, 'Çıkan Ürün Ağırlığı'),
        '860',
      );
      await tester.enterText(
        find.widgetWithText(TextField, 'Palet Darası'),
        '25',
      );
      await tester.enterText(
        find.widgetWithText(TextField, 'Diğer Dara (Opsiyonel)'),
        '2',
      );
      await tester.pump();

      expect(find.text('380 kg'), findsOneWidget);
      expect(find.text('19.00 kg'), findsOneWidget);
      expect(find.text('480.00 kg'), findsOneWidget);

      await tester.ensureVisible(find.text('Teneke Girişini Listeye Ekle'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Teneke Girişini Listeye Ekle'));
      await tester.pumpAndSettle();

      await tester.ensureVisible(
        find.text('Şitoğlu 19kg Tahin — Eklenen Girişler (1)'),
      );
      await tester.pumpAndSettle();
      expect(
        find.text('Şitoğlu 19kg Tahin — Eklenen Girişler (1)'),
        findsOneWidget,
      );
    });
  });

  group('Helva Sabit Kataloğu (Helva_Hatti_Kutle_Denkligi-v.xlsx)', () {
    test('20 helva ürünü eksiksiz yüklenir ve tam/kısmi palet doğru hesaplanır',
        () {
      expect(kHelvaCatalog.length, 20);

      final migros = kHelvaCatalog
          .firstWhere((p) => p.name == 'MİGROS 500gr Kakaolu');
      expect(migros.standardKoli, 77);
      expect(migros.unitsPerKoli, 12);
      expect(migros.standardAdet, 924);

      // Full pallet
      expect(migros.fullPalletDaraKg, closeTo(24.948, 0.0001));
      expect(migros.fullPalletKoliKg, closeTo(23.485, 0.0001));
      expect(migros.fullPalletLabelKg, closeTo(3.39108, 0.0001));

      // Partial pallet (40 koli = 480 adet)
      expect(migros.daraKgForAdet(480), closeTo(12.96, 0.0001));
      expect(migros.koliKgForKoli(40), closeTo(12.2, 0.0001));
      expect(migros.labelKgForAdet(480), closeTo(1.7616, 0.0001));
    });

    testWidgets(
        'Helva sekmesi sabit ürün seçer, tam ve kısmi palet daralarını otomatik hesaplar',
        (WidgetTester tester) async {
      SharedPreferences.setMockInitialValues({});
      await tester.pumpWidget(const OrtalamaApp());
      await tester.pumpAndSettle();

      // Tap Helva tab
      await tester.tap(find.text('Helva'));
      await tester.pumpAndSettle();

      // Open Helva product picker and search/select MİGROS 500gr Kakaolu
      await tester.tap(find.text('Serel 500gr A.F'));
      await tester.pumpAndSettle();

      await tester.enterText(
        find.byType(TextField).last,
        'MİGROS 500gr Kakaolu',
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('MİGROS 500gr Kakaolu').last);
      await tester.pumpAndSettle();

      // Verify full pallet badge & auto-calculated tares (no shrink/diğer)
      expect(find.text('Tam Palet (77 Koli)'), findsOneWidget);
      expect(find.text('24.948 kg'), findsOneWidget);
      expect(find.text('23.485 kg'), findsOneWidget);
      expect(find.text('3.391 kg'), findsOneWidget);

      // Change to partial pallet (40 koli = 480 adet) -> auto recalculates
      await tester.enterText(
        find.widgetWithText(TextField, 'Koli Sayısı'),
        '40',
      );
      await tester.pump();

      expect(find.text('Kısmi Palet (Otomatik)'), findsOneWidget);
      expect(find.text('12.96 kg'), findsOneWidget);
      expect(find.text('12.2 kg'), findsOneWidget);
      expect(find.text('1.762 kg'), findsOneWidget);

      // Enter Gross = 720, Pallet = 20 -> Total tare = 435 + 20 + 12.96 + 12.2 + 1.7616 = 481.9216
      // Net = 238.0784 kg -> 238.078 kg, 1 Adet = 495.997 g
      await tester.enterText(
        find.widgetWithText(TextField, 'Çıkan Ürün Ağırlığı'),
        '720',
      );
      await tester.enterText(
        find.widgetWithText(TextField, 'Palet Darası'),
        '20',
      );
      await tester.pump();

      expect(find.text('238 kg'), findsOneWidget);
      expect(find.text('495 g'), findsOneWidget);

      await tester.ensureVisible(find.text('Paleti Listeye Ekle'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Paleti Listeye Ekle'));
      await tester.pumpAndSettle();

      await tester.ensureVisible(
        find.text('MİGROS 500gr Kakaolu — Eklenen Paletler (1)'),
      );
      await tester.pumpAndSettle();
      expect(
        find.text('MİGROS 500gr Kakaolu — Eklenen Paletler (1)'),
        findsOneWidget,
      );
      // Full decimals are preserved in the bottom DataTable
      expect(find.text('238.078'), findsOneWidget);
      expect(find.text('495.997 g'), findsOneWidget);
    });
  });
}
