import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:sehati_ai/inti/tema/tema_aplikasi.dart';
import 'package:sehati_ai/layar/layar_program.dart';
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

  testWidgets('ActivityProvider Diet activation, cancellation & tailored tips work', (tester) async {
    late ActivityProvider ap;
    await tester.pumpWidget(
      ChangeNotifierProvider(
        lazy: false,
        create: (_) {
          ap = ActivityProvider();
          return ap;
        },
        child: const SizedBox.shrink(),
      ),
    );
    await tester.pump(const Duration(milliseconds: 100));

    expect(ap.activeDietProgram, isNull);
    expect(ap.dietActivityRecommendation, isNull);
    expect(ap.dietFoodRecommendation, isNull);

    ap.setActiveDietProgram('Keto Diet', 1600);
    expect(ap.activeDietProgram, 'Keto Diet');
    expect(ap.calorieTarget, 1600);
    expect(ap.dietActivityRecommendation, isNotEmpty);
    expect(ap.dietFoodRecommendation, isNotEmpty);

    final ketoHighCarbCheck = ap.evaluateFoodForActiveDiet(
      foodName: 'Nasi Putih',
      calories: 204,
      carbs: 44.5,
      protein: 4.2,
      fat: 0.4,
      fiber: 0.6,
      sugar: 0.0,
    );
    expect(ketoHighCarbCheck, contains('Keto'));

    ap.cancelDietProgram();
    expect(ap.activeDietProgram, isNull);
    expect(ap.dietActivityRecommendation, isNull);
    expect(ap.dietFoodRecommendation, isNull);
  });

  testWidgets(
    'ProgramScreen orders tabs Diet->Meditasi->Pencapaian with equal sizes, Cancel Diet & clean auto Achievements',
    (tester) async {
      tester.view.physicalSize = const Size(360, 680);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      late ActivityProvider ap;

      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider(
              create: (_) {
                ap = ActivityProvider()
                  ..setActiveDietProgram('Mediterranean', 1800);
                return ap;
              },
            ),
            ChangeNotifierProvider(create: (_) => ThemeProvider(initialDark: false)),
            ChangeNotifierProvider(create: (_) => LanguageProvider(initialCode: 'id')),
          ],
          child: MaterialApp(
            theme: AppTheme.light,
            home: const ProgramScreen(),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 300));

      // Verify equal tab sizes & ordering: Diet -> Meditasi -> Pencapaian
      final dietFinder = find.text('Diet');
      final medFinder = find.text('Meditasi');
      final achFinder = find.text('Pencapaian');
      expect(dietFinder, findsOneWidget);
      expect(medFinder, findsOneWidget);
      expect(achFinder, findsOneWidget);
      expect(find.text('Tantangan'), findsNothing);

      final dietX = tester.getTopLeft(dietFinder).dx;
      final medX = tester.getTopLeft(medFinder).dx;
      final achX = tester.getTopLeft(achFinder).dx;
      expect(dietX, lessThan(medX));
      expect(medX, lessThan(achX));

      final tabs = tester.widgetList<Tab>(find.byType(Tab)).toList();
      expect(tabs.length, 3);
      final widths = tabs.map((t) => tester.getSize(find.byWidget(t)).width).toList();
      expect((widths[0] - widths[1]).abs(), lessThan(2.0));
      expect((widths[1] - widths[2]).abs(), lessThan(2.0));

      // Active diet banner & Batalkan Diet button
      expect(find.text('Batalkan Diet'), findsOneWidget);
      await tester.tap(find.text('Batalkan Diet'));
      await tester.pump(const Duration(milliseconds: 250));
      expect(ap.activeDietProgram, isNull);

      // Navigate to Pencapaian (after Meditasi) and check clean Steam-style Achievement list
      await tester.tap(achFinder);
      await tester.pumpAndSettle(const Duration(milliseconds: 300));
      expect(find.textContaining('PENCAPAIAN ('), findsOneWidget);
      expect(find.text('Tantangan Otomatis & Real-Time'), findsNothing);
      expect(find.textContaining('STEAM ACHIEVEMENTS'), findsNothing);
      expect(find.text('Tercatat'), findsNothing);
      expect(find.text('Fokuskan'), findsNothing);
      expect(find.text('Konsisten Jam Tidur Ideal'), findsOneWidget);
      expect(find.text('Pelangkah Konsisten'), findsOneWidget);
      expect(find.text('Belum Tercapai'), findsWidgets);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'Pencapaian marks Tercapai automatically when healthy sleep target is met without buttons on narrow 320px screen',
    (tester) async {
      SharedPreferences.setMockInitialValues({
        'challenge_days_sleep_bedtime_7d': [
          '2026-11-26',
          '2026-11-27',
          '2026-11-28',
          '2026-11-29',
          '2026-11-30',
          '2026-12-01',
          '2026-12-02',
        ],
      });

      tester.view.physicalSize = const Size(320, 568);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider(create: (_) => ActivityProvider()),
            ChangeNotifierProvider(create: (_) => ThemeProvider(initialDark: false)),
            ChangeNotifierProvider(create: (_) => LanguageProvider(initialCode: 'id')),
          ],
          child: MaterialApp(
            theme: AppTheme.light,
            home: const ProgramScreen(),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 300));

      await tester.tap(find.text('Pencapaian'));
      await tester.pumpAndSettle(const Duration(milliseconds: 300));

      expect(find.text('PENCAPAIAN (1 / 10)'), findsOneWidget);
      expect(find.text('Konsisten Jam Tidur Ideal'), findsOneWidget);
      expect(find.text('Tercapai'), findsOneWidget);
      expect(find.text('Belum Tercapai'), findsWidgets);
      expect(tester.takeException(), isNull);
    },
  );
}
