import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:sehati_ai/inti/data/katalog_makanan_lengkap.dart';
import 'package:sehati_ai/inti/tema/tema_aplikasi.dart';
import 'package:sehati_ai/layar/layar_input_manual_makanan.dart';
import 'package:sehati_ai/penyedia/penyedia_aktivitas.dart';
import 'package:sehati_ai/penyedia/penyedia_bahasa.dart';
import 'package:sehati_ai/penyedia/penyedia_tema.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const notifChannel = MethodChannel('dexterous.com/flutter/local_notifications');
  const stepChannel = MethodChannel('com.sehati.ai/step_notification');

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(notifChannel, (call) async {
      if (call.method == 'pendingNotificationRequests') {
        return <Map<String, dynamic>>[];
      }
      if (call.method == 'initialize' ||
          call.method == 'requestNotificationsPermission') {
        return true;
      }
      return null;
    });
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(stepChannel, (_) async => null);
  });

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(notifChannel, null);
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(stepChannel, null);
  });

  group('KatalogMakananLengkap catalog & contextual search', () {
    test('All visual slots have complete Indonesian and International foods & drinks', () async {
      for (final slot in FoodVisualSlot.values) {
        final items = KatalogMakananLengkap.bySlot(slot);
        expect(items, isNotEmpty, reason: 'Slot ${slot.key} must not be empty');
      }

      // Check diverse Indonesian regions & international cuisines exist
      final regions = KatalogMakananLengkap.allItems.map((e) => e.region).toSet();
      expect(regions.any((r) => r.contains('Nusantara')), true);
      expect(regions.any((r) => r.contains('Jawa')), true);
      expect(regions.any((r) => r.contains('Sunda')), true);
      expect(regions.any((r) => r.contains('Sumatra')), true);
      expect(regions.any((r) => r.contains('Jepang')), true);
      expect(regions.any((r) => r.contains('Korea')), true);
      expect(regions.any((r) => r.contains('Italia')), true);
      expect(regions.any((r) => r.contains('Western')), true);
      expect(regions.any((r) => r.contains('Timur Tengah')), true);

      // Ensure Nusantara-focused catalog & fresh fruit classification work strictly
      await KatalogMakananLengkap.ensureLoaded();
      expect(KatalogMakananLengkap.allItems.length, greaterThan(500));
      expect(
        KatalogMakananLengkap.inferSlot('Pisang Goreng', null),
        FoodVisualSlot.jajan,
      );
      expect(
        KatalogMakananLengkap.inferSlot('Apel Hijau / Malang', null),
        FoodVisualSlot.buah,
      );
      final buahNames = KatalogMakananLengkap.bySlot(FoodVisualSlot.buah)
          .map((e) => e.name.toLowerCase())
          .toList();
      expect(buahNames.any((n) => n.contains('apel hijau')), true);
      expect(buahNames.any((n) => n.contains('pisang raja')), true);
      expect(buahNames.any((n) => n.contains('goreng')), false);
      expect(
        KatalogMakananLengkap.search(slot: FoodVisualSlot.pokok, query: 'ketoprak'),
        isNotEmpty,
      );
      expect(
        KatalogMakananLengkap.search(slot: FoodVisualSlot.lauk, query: 'sate padang'),
        isNotEmpty,
      );
      expect(
        KatalogMakananLengkap.search(slot: FoodVisualSlot.jajan, query: 'tahu gejrot'),
        isNotEmpty,
      );
    });

    test('Contextual search narrows strictly to active plate slot, drink, or snack', () {
      final laukMatches = KatalogMakananLengkap.search(
        slot: FoodVisualSlot.lauk,
        query: 'bakar',
      );
      expect(laukMatches, isNotEmpty);
      expect(
        laukMatches.every((i) => i.slot == FoodVisualSlot.lauk),
        true,
      );

      final pokokMatches = KatalogMakananLengkap.search(
        slot: FoodVisualSlot.pokok,
        query: 'nasi',
      );
      expect(pokokMatches, isNotEmpty);
      expect(
        pokokMatches.every((i) => i.slot == FoodVisualSlot.pokok),
        true,
      );

      final buahMatches = KatalogMakananLengkap.search(
        slot: FoodVisualSlot.buah,
        query: 'pisang',
      );
      expect(buahMatches, isNotEmpty);
      expect(
        buahMatches.every((i) => i.slot == FoodVisualSlot.buah),
        true,
      );

      final bobaMatches = KatalogMakananLengkap.search(
        slot: FoodVisualSlot.minuman,
        query: 'boba',
      );
      expect(bobaMatches, isNotEmpty);
      expect(
        bobaMatches.every((i) => i.slot == FoodVisualSlot.minuman && i.baseMl > 0),
        true,
      );
    });
  });

  group('ManualFoodSearchScreen visual tabs & responsive layout', () {
    Widget createSubject(Size size) {
      return MultiProvider(
        providers: [
          ChangeNotifierProvider(create: (_) => ActivityProvider()),
          ChangeNotifierProvider(create: (_) => ThemeProvider(initialDark: false)),
          ChangeNotifierProvider(create: (_) => LanguageProvider(initialCode: 'id')),
        ],
        child: MaterialApp(
          theme: AppTheme.light,
          darkTheme: AppTheme.dark,
          home: MediaQuery(
            data: MediaQueryData(
              size: size,
              padding: const EdgeInsets.only(top: 24, bottom: 48),
            ),
            child: const ManualFoodSearchScreen(),
          ),
        ),
      );
    }

    testWidgets(
      'Renders Isi Porsi, Minuman adaptif & Jajanan tabs cleanly at 320x568 without Jurnal, +Manual, +Kustom, or Jenis Minuman',
      (tester) async {
        tester.view.physicalSize = const Size(320, 568);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        await tester.pumpWidget(createSubject(const Size(320, 568)));
        await tester.pump(const Duration(milliseconds: 300));
        expect(tester.takeException(), isNull);

        // Verify Isi Porsi header (no Isi Piringku, no Jurnal), empty initial session ('0 item'),
        // segmented tabs & Piring excludes Camilan
        expect(find.text('Isi Porsi'), findsOneWidget);
        expect(find.text('Isi Piringku'), findsNothing);
        expect(find.text('Jurnal'), findsNothing);
        expect(find.textContaining('0 makanan • 0 minuman • 0 jajanan'), findsOneWidget);
        expect(find.text('Piring'), findsOneWidget);
        expect(find.text('Minuman'), findsOneWidget);
        expect(find.text('Jajanan'), findsOneWidget);
        expect(find.textContaining('Camilan'), findsNothing);
        expect(find.textContaining('Database:'), findsNothing);
        expect(find.text('Pokok'), findsOneWidget);
        expect(find.text('Sayur'), findsOneWidget);
        expect(find.text('Lauk'), findsOneWidget);
        expect(find.text('Buah'), findsOneWidget);

        // Verify Rincian Menu Terpilih is initially empty (0 item) before picking anything
        final mainScroll = find
            .descendant(
              of: find.byType(Expanded),
              matching: find.byType(Scrollable),
            )
            .first;
        await tester.drag(mainScroll, const Offset(0, -340));
        await tester.pump(const Duration(milliseconds: 120));
        expect(find.text('0 item'), findsOneWidget);
        expect(find.textContaining('Belum ada menu terpilih'), findsOneWidget);
        await tester.drag(mainScroll, const Offset(0, 200));
        await tester.pump(const Duration(milliseconds: 120));

        // Tap Buah quadrant on plate -> opens Buah-Buahan picker bottom sheet (no +Manual, no Database:)
        await tester.tap(find.text('Buah'));
        await tester.pumpAndSettle(const Duration(milliseconds: 250));
        expect(find.text('Buah-Buahan'), findsOneWidget);
        expect(find.textContaining('+ Manual'), findsNothing);
        expect(find.textContaining('Database:'), findsNothing);

        // Add first fruit item & close sheet
        await tester.tap(find.text('+ Tambah').first);
        await tester.pump(const Duration(milliseconds: 200));
        await tester.tap(find.text('Selesai Memilih'));
        await tester.pumpAndSettle(const Duration(milliseconds: 250));
        await tester.drag(mainScroll, const Offset(0, 200));
        await tester.pump(const Duration(milliseconds: 120));
        expect(find.text('1/4 Pilar Gizi'), findsOneWidget);
        expect(tester.takeException(), isNull);

        // Switch to Minuman tab -> no Jenis Minuman / + Kustom / "Ketuk visual..." hint;
        // sizes & toppings adjust to each selected beverage.
        await tester.ensureVisible(find.text('Minuman'));
        await tester.tap(find.text('Minuman'));
        await tester.pump(const Duration(milliseconds: 250));
        expect(find.textContaining('JENIS MINUMAN'), findsNothing);
        expect(find.textContaining('+ Kustom'), findsNothing);
        expect(find.textContaining('Ketuk visual untuk cari'), findsNothing);
        expect(find.text('Pilih Minuman'), findsOneWidget);

        // Tap visual cup card -> choose Air Putih first (4 container sizes + lemon/mint toppings, no Boba)
        await tester.tap(find.text('Pilih Minuman'));
        await tester.pumpAndSettle(const Duration(milliseconds: 250));
        await tester.tap(find.text('Air Putih / Air Mineral').first);
        await tester.pumpAndSettle(const Duration(milliseconds: 250));
        expect(find.text('Botol (600ml)'), findsOneWidget);
        expect(find.text('Botol Besar (1500ml)'), findsOneWidget);
        expect(find.text('0% Murni Tanpa Gula Tambahan'), findsOneWidget);
        expect(find.text('Boba Mutiara'), findsNothing);

        // Switch drink via tapping visual drink card -> choose Boba Milk Tea
        await tester.tap(find.text('Air Putih / Air Mineral').first);
        await tester.pumpAndSettle(const Duration(milliseconds: 250));
        expect(find.textContaining('+ Manual'), findsNothing);
        await tester.enterText(find.byType(TextField).first, 'boba');
        await tester.pump(const Duration(milliseconds: 250));
        await tester.tap(find.text('Brown Sugar Boba Milk Tea (Taiwan)').first);
        await tester.pumpAndSettle(const Duration(milliseconds: 250));

        // Now cup sizes & toppings have adapted to Boba Milk Tea (4 varied sizes including Jumbo 700ml!)
        await tester.drag(find.byType(ListView).first, const Offset(0, -300));
        await tester.pump(const Duration(milliseconds: 120));
        await tester.tap(find.text('Jumbo (700ml)'));
        await tester.pump(const Duration(milliseconds: 200));
        expect(find.textContaining('700ml'), findsWidgets);

        await tester.drag(find.byType(ListView).first, const Offset(0, -320));
        await tester.pump(const Duration(milliseconds: 120));
        expect(find.textContaining('Boba Mutiara'), findsOneWidget);
        await tester.tap(find.text('Tambahkan Gelas Ini ke Daftar'));
        await tester.pump(const Duration(milliseconds: 250));
        expect(tester.takeException(), isNull);

        // Switch to Jajanan tab -> tray + quick add grid render without overflow
        for (int i = 0; i < 6 && find.text('Jajanan').evaluate().isEmpty; i++) {
          await tester.drag(find.byType(ListView).first, const Offset(0, 260));
          await tester.pump(const Duration(milliseconds: 120));
        }
        await tester.ensureVisible(find.text('Jajanan'));
        await tester.tap(find.text('Jajanan'));
        await tester.pump(const Duration(milliseconds: 250));
        expect(find.text('Piring Jajanan Kosong'), findsOneWidget);
        expect(tester.takeException(), isNull);

        await tester.drag(find.byType(ListView).first, const Offset(0, -280));
        await tester.pump(const Duration(milliseconds: 120));
        await tester.tap(find.text('+').first);
        await tester.pumpAndSettle(const Duration(milliseconds: 250));
        await tester.drag(find.byType(ListView).first, const Offset(0, 300));
        await tester.pump(const Duration(milliseconds: 120));
        expect(find.text('1 Porsi Jajanan'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'Tapping Makanan Pokok legend opens Makanan Pokok sheet cleanly at 320x568',
      (tester) async {
        tester.view.physicalSize = const Size(320, 568);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        await tester.pumpWidget(createSubject(const Size(320, 568)));
        await tester.pump(const Duration(milliseconds: 300));

        final mainScroll = find
            .descendant(
              of: find.byType(Expanded),
              matching: find.byType(Scrollable),
            )
            .first;
        await tester.drag(mainScroll, const Offset(0, -280));
        await tester.pump(const Duration(milliseconds: 150));
        await tester.tap(find.text('1/3 Pokok'));
        await tester.pumpAndSettle(const Duration(milliseconds: 250));
        expect(find.text('Makanan Pokok'), findsOneWidget);
        expect(find.textContaining('Database:'), findsNothing);
        expect(find.textContaining('+ Manual'), findsNothing);
        await tester.tap(find.text('Selesai Memilih'));
        await tester.pumpAndSettle(const Duration(milliseconds: 250));
        expect(tester.takeException(), isNull);
      },
    );
  });
}
