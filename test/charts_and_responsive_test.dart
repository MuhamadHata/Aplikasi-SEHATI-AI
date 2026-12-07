import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:sehati_ai/inti/layanan/layanan_optimasi_baterai.dart';
import 'package:sehati_ai/inti/model/catatan_aktivitas.dart';
import 'package:sehati_ai/inti/tema/tema_aplikasi.dart';
import 'package:sehati_ai/main.dart' show MainScaffold;
import 'package:sehati_ai/layar/layar_aktivitas.dart';
import 'package:sehati_ai/layar/layar_beranda.dart';
import 'package:sehati_ai/layar/layar_gula_darah.dart';
import 'package:sehati_ai/layar/layar_kesehatan_bulanan.dart';
import 'package:sehati_ai/layar/layar_latihan_ai.dart';
import 'package:sehati_ai/layar/layar_latihan_aktif.dart';
import 'package:sehati_ai/layar/layar_profil.dart';
import 'package:sehati_ai/layar/layar_program.dart';
import 'package:sehati_ai/layar/layar_sehati_ai.dart';
import 'package:sehati_ai/penyedia/penyedia_aktivitas.dart';
import 'package:sehati_ai/penyedia/penyedia_bahasa.dart';
import 'package:sehati_ai/penyedia/penyedia_gula_darah.dart';
import 'package:sehati_ai/penyedia/penyedia_tema.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const notifChannel = MethodChannel('dexterous.com/flutter/local_notifications');
  const stepChannel = MethodChannel('com.sehati.ai/step_notification');

  setUp(() {
    final now = DateTime.now();
    final mockSummaries = List.generate(12, (i) {
      final d = now.subtract(Duration(days: i));
      final dateStr =
          '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
      return DailySummary(
        date: dateStr,
        caloriesConsumed: 1850 + (i * 25),
        caloriesBurned: 240 + (i * 15),
        steps: 6800 + (i * 350),
        waterGlasses: 6 + (i % 3),
        sleepHours: 7.2,
      ).toJson();
    });

    SharedPreferences.setMockInitialValues({
      'guest_dailySummaries': jsonEncode(mockSummaries),
    });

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

  Widget wrapScreen(
    Widget screen, {
    required Size size,
    EdgeInsets padding = const EdgeInsets.only(top: 24, bottom: 48),
    BloodGlucoseProvider? glucoseProvider,
    ActivityProvider? activityProvider,
  }) {
    return MultiProvider(
      providers: [
        if (activityProvider != null)
          ChangeNotifierProvider.value(value: activityProvider)
        else
          ChangeNotifierProvider(
            create: (_) => ActivityProvider(),
            lazy: false,
          ),
        if (glucoseProvider != null)
          ChangeNotifierProvider.value(value: glucoseProvider)
        else
          ChangeNotifierProvider(
            create: (_) => BloodGlucoseProvider(),
            lazy: false,
          ),
        ChangeNotifierProvider(create: (_) => ThemeProvider(initialDark: false)),
        ChangeNotifierProvider(create: (_) => LanguageProvider(initialCode: 'id')),
      ],
      child: MaterialApp(
        theme: AppTheme.light,
        darkTheme: AppTheme.dark,
        themeMode: ThemeMode.light,
        home: MediaQuery(
          data: MediaQueryData(
            size: size,
            padding: padding,
            viewPadding: padding,
          ),
          child: screen,
        ),
      ),
    );
  }

  group('Responsive charts & Android SafeArea clearance (320x568)', () {
    testWidgets(
      'ActiveWorkoutScreen places bottom CTA above Android 3-button nav bar and never overflows',
      (tester) async {
        const size = Size(320, 568);
        tester.view.physicalSize = size;
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final capturedErrors = <FlutterErrorDetails>[];
        final prevOnError = FlutterError.onError;
        FlutterError.onError = (details) {
          capturedErrors.add(details);
          prevOnError?.call(details);
        };
        try {
          await tester.pumpWidget(
            wrapScreen(const ActiveWorkoutScreen(), size: size),
          );
          await tester.pump(const Duration(milliseconds: 250));
        } finally {
          FlutterError.onError = prevOnError;
        }

        expect(tester.takeException(), isNull,
            reason: capturedErrors.map((e) => e.toString()).join('\n---\n'));
        final ctaFinder = find.text('Tambah Gerakan Latihan');
        expect(ctaFinder, findsOneWidget);

        // Verifies button sits cleanly above the 48px Android nav bar inset (<= 520)
        final ctaRect = tester.getRect(ctaFinder);
        expect(ctaRect.bottom, lessThanOrEqualTo(568 - 48 + 0.5));
      },
    );

    testWidgets(
      'BloodGlucoseScreen chart and tiles render cleanly without overlap on narrow screen',
      (tester) async {
        const size = Size(320, 568);
        tester.view.physicalSize = size;
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final gp = BloodGlucoseProvider();
        await gp.tambahCatatan(
          nilai: 98,
          kondisi: 'puasa',
          waktu: DateTime.now().subtract(const Duration(days: 2)),
        );
        await gp.tambahCatatan(
          nilai: 132,
          kondisi: 'sesudah_makan',
          waktu: DateTime.now().subtract(const Duration(days: 1)),
        );
        await gp.tambahCatatan(
          nilai: 105,
          kondisi: 'puasa',
          waktu: DateTime.now(),
        );

        await tester.pumpWidget(
          wrapScreen(
            const BloodGlucoseScreen(),
            size: size,
            glucoseProvider: gp,
          ),
        );
        await tester.pump(const Duration(milliseconds: 300));
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'MonthlyHealthScreen BarChart, LineChart, and PieChart render cleanly at 320x568',
      (tester) async {
        const size = Size(320, 568);
        tester.view.physicalSize = size;
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        await tester.pumpWidget(
          wrapScreen(
            const MonthlyHealthScreen(),
            size: size,
          ),
        );
        await tester.pump(const Duration(milliseconds: 350));
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'WorkoutAIScreen renders volume chart and tabs cleanly on narrow phone',
      (tester) async {
        const size = Size(320, 568);
        tester.view.physicalSize = size;
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        await tester.pumpWidget(
          wrapScreen(const WorkoutAIScreen(), size: size),
        );
        await tester.pump(const Duration(milliseconds: 300));
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'HomeScreen (Beranda) renders cleanly under AppTheme and full scroll at 390x844 and 320x568',
      (tester) async {
        final capturedErrors = <FlutterErrorDetails>[];
        final prevOnError = FlutterError.onError;
        FlutterError.onError = (details) {
          capturedErrors.add(details);
          prevOnError?.call(details);
        };
        try {
          // 1) Verify full scroll on HomeScreen (guidance seen) at 390x844 and 320x568
          SharedPreferences.setMockInitialValues({'has_seen_home_guidance': true});
          for (final size in [const Size(390, 844), const Size(320, 568)]) {
            tester.view.physicalSize = size;
            tester.view.devicePixelRatio = 1.0;

            await tester.pumpWidget(
              wrapScreen(const HomeScreen(), size: size),
            );
            await tester.pump(const Duration(milliseconds: 350));

            // Scroll through all slivers (Streak, Nubi, Water, Steps, Articles, History, Campaign)
            final scrollView = find.byType(CustomScrollView).first;
            for (var s = 0; s < 10; s++) {
              await tester.drag(scrollView, const Offset(0, -280));
              await tester.pump(const Duration(milliseconds: 60));
            }
            expect(tester.takeException(), isNull,
                reason: 'HomeScreen threw at $size');
          }

          // 2) Verify first-launch guidance modal opens cleanly at 320x568
          SharedPreferences.setMockInitialValues({});
          tester.view.physicalSize = const Size(320, 568);
          tester.view.devicePixelRatio = 1.0;
          await tester.pumpWidget(
            wrapScreen(const HomeScreen(), size: const Size(320, 568)),
          );
          await tester.pump(const Duration(milliseconds: 1200));
          await tester.pump(const Duration(milliseconds: 300));
          expect(tester.takeException(), isNull);
          expect(capturedErrors, isEmpty,
              reason: 'HomeScreen reported FlutterErrors: $capturedErrors');
        } finally {
          FlutterError.onError = prevOnError;
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        }
      },
    );

    testWidgets(
      'HomeScreen survives fasting mode, zero targets, and corrupt local JSON prefs',
      (tester) async {
        SharedPreferences.setMockInitialValues({
          'has_seen_home_guidance': true,
          'guest_fastingMode': 'ramadan',
          'guest_mbti': 'INTJ',
          'guest_waterTarget': 0,
          'guest_stepTarget': 0,
          'guest_foodLogs': '{broken-json',
          'guest_dailySummaries': jsonEncode([
            {
              'date': '2026-11-29T00:00:00Z',
              'caloriesConsumed': 1900,
              'caloriesBurned': 250,
              'steps': 8000,
              'waterGlasses': 7,
              'sleepHours': 7.5,
            }
          ]),
        });
        const size = Size(390, 844);
        tester.view.physicalSize = size;
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final captured = <String>[];
        final prevOnError = FlutterError.onError;
        FlutterError.onError = (details) {
          captured.add(details.toString());
          prevOnError?.call(details);
        };
        try {
          await tester.pumpWidget(wrapScreen(const HomeScreen(), size: size));
          await tester.pump(const Duration(milliseconds: 350));
          final scrollView = find.byType(CustomScrollView).first;
          for (var s = 0; s < 10; s++) {
            await tester.drag(scrollView, const Offset(0, -280));
            await tester.pump(const Duration(milliseconds: 50));
          }
          expect(captured, isEmpty, reason: captured.join('\n---\n'));
          expect(tester.takeException(), isNull);
        } finally {
          FlutterError.onError = prevOnError;
        }
      },
    );

    testWidgets(
      'MainScaffold (IndexedStack + BottomNav) renders cleanly across all 5 tabs',
      (tester) async {
        SharedPreferences.setMockInitialValues({'has_seen_home_guidance': true});
        const size = Size(320, 568);
        tester.view.physicalSize = size;
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        await tester.pumpWidget(wrapScreen(const MainScaffold(), size: size));
        await tester.pump(const Duration(milliseconds: 350));
        expect(tester.takeException(), isNull);

        for (final label in ['Aktivitas', 'SEHATI-AI', 'Program', 'Profil', 'Beranda']) {
          await tester.tap(find.text(label));
          await tester.pump(const Duration(milliseconds: 180));
          expect(tester.takeException(), isNull,
              reason: 'MainScaffold failed switching to $label');
        }
      },
    );

    testWidgets(
      'MainScaffold Beranda stays healthy after changing step target in Aktivitas and Profil (including streak trigger & resume)',
      (tester) async {
        SharedPreferences.setMockInitialValues({
          'has_seen_home_guidance': true,
          'guest_passiveSteps': 5000,
          'guest_calorieConsumed': 600,
          'guest_waterGlasses': 6,
        });
        const size = Size(390, 844);
        tester.view.physicalSize = size;
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final captured = <String>[];
        final prevOnError = FlutterError.onError;
        FlutterError.onError = (details) {
          captured.add(details.toString());
          prevOnError?.call(details);
        };
        try {
          await tester.pumpWidget(wrapScreen(const MainScaffold(), size: size));
          await tester.pump(const Duration(milliseconds: 400));

          // 1) Switch to Aktivitas -> Langkah -> tap preset 2K (triggers updateStepTarget & streak check)
          await tester.tap(find.text('Aktivitas'));
          await tester.pump(const Duration(milliseconds: 50));
          await tester.pump(const Duration(milliseconds: 300));
          final stepTab = find.descendant(
            of: find.byType(ActivityScreen),
            matching: find.byType(Tab),
          ).at(1);
          await tester.tap(stepTab);
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 400));
          await tester.pump(const Duration(milliseconds: 400));
          await tester.drag(
            find.descendant(
              of: find.byType(ActivityScreen),
              matching: find.byType(SingleChildScrollView),
            ).first,
            const Offset(0, -300),
          );
          await tester.pump(const Duration(milliseconds: 100));
          await tester.tap(find.text('2K'));
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 400));

          // Dismiss streak dialog if it appeared
          final continueBtn = find.text('Lanjutkan Hidup Sehat');
          if (continueBtn.evaluate().isNotEmpty) {
            await tester.tap(continueBtn);
            await tester.pump(const Duration(milliseconds: 250));
          }

          // Switch back to Beranda and wait past 1400ms AI briefing debounce
          await tester.tap(find.text('Beranda'));
          await tester.pump(const Duration(milliseconds: 1600));
          expect(find.text('Kalori Hari Ini'), findsOneWidget);

          final homeScrollable = find
              .descendant(
                of: find.byType(HomeScreen),
                matching: find.byType(Scrollable),
              )
              .first;
          await tester.scrollUntilVisible(
            find.text('Langkah Kaki'),
            250,
            scrollable: homeScrollable,
          );
          expect(find.text('Langkah Kaki'), findsOneWidget);

          // 2) Switch to Profil -> Target Langkah Harian -> change to 5000 -> Simpan -> back to Beranda
          await tester.tap(find.text('Profil'));
          await tester.pump(const Duration(milliseconds: 250));
          final profileScrollable = find
              .descendant(
                of: find.byType(ProfileScreen),
                matching: find.byType(Scrollable),
              )
              .first;
          final stepGoalFinder = find.textContaining('Target 2000 langkah');
          await tester.scrollUntilVisible(
            stepGoalFinder,
            180,
            scrollable: profileScrollable,
          );
          await Scrollable.ensureVisible(
            tester.element(stepGoalFinder.last),
            alignment: 0.5,
          );
          await tester.pump(const Duration(milliseconds: 150));
          await tester.tap(stepGoalFinder.last);
          await tester.pump(const Duration(milliseconds: 250));
          await tester.tap(find.text('5K').last);
          await tester.pump(const Duration(milliseconds: 100));
          await tester.tap(find.text('Simpan'));
          await tester.pump(const Duration(milliseconds: 400));

          await tester.tap(find.text('Beranda'));
          await tester.pump(const Duration(milliseconds: 1600));
          await tester.scrollUntilVisible(
            find.text('Langkah Kaki'),
            250,
            scrollable: homeScrollable,
          );
          expect(find.text('Langkah Kaki'), findsOneWidget);

          // 3) Simulate returning from system settings (AppLifecycleState.resumed)
          tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
          await tester.pump(const Duration(milliseconds: 50));
          tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
          await tester.pump(const Duration(milliseconds: 400));
          expect(find.text('Langkah Kaki'), findsOneWidget);

          expect(captured, isEmpty, reason: captured.join('\n---\n'));
          expect(tester.takeException(), isNull);
        } finally {
          FlutterError.onError = prevOnError;
        }
      },
    );

    testWidgets(
      'BatteryOptimizationService dialog renders cleanly at 320x568',
      (tester) async {
        const size = Size(320, 568);
        tester.view.physicalSize = size;
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final captured = <String>[];
        final prevOnError = FlutterError.onError;
        FlutterError.onError = (details) {
          captured.add(details.toString());
          prevOnError?.call(details);
        };
        try {
          await tester.pumpWidget(
            wrapScreen(
              Builder(
                builder: (context) => Scaffold(
                  body: Center(
                    child: ElevatedButton(
                      onPressed: () {
                        BatteryOptimizationService.showOptimizationDialog(
                          context,
                        );
                      },
                      child: const Text('Buka Dialog'),
                    ),
                  ),
                ),
              ),
              size: size,
            ),
          );
          await tester.tap(find.text('Buka Dialog'));
          await tester.pump(const Duration(milliseconds: 300));
          expect(find.text('Proteksi Langkah Aktif'), findsOneWidget);
          await tester.tap(find.text('Nanti Saja'));
          await tester.pump(const Duration(milliseconds: 250));
          expect(captured, isEmpty, reason: captured.join('\n---\n'));
          expect(tester.takeException(), isNull);
        } finally {
          FlutterError.onError = prevOnError;
        }
      },
    );

    testWidgets(
      'Main bottom navigation tabs render cleanly under AppTheme at 320x568',
      (tester) async {
        const size = Size(320, 568);
        tester.view.physicalSize = size;
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final tabs = <Widget>[
          const ActivityScreen(),
          const SehatiAIScreen(),
          const ProgramScreen(),
          const ProfileScreen(),
        ];
        for (final tab in tabs) {
          await tester.pumpWidget(wrapScreen(tab, size: size));
          await tester.pump(const Duration(milliseconds: 300));
          expect(tester.takeException(), isNull,
              reason: '${tab.runtimeType} failed layout');
        }
      },
    );
  });
}
