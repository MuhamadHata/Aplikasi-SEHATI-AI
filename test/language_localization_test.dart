import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sehati_ai/inti/l10n/app_l10n.dart';
import 'package:sehati_ai/komponen/pemilih_bahasa_radio.dart';
import 'package:sehati_ai/main.dart';
import 'package:sehati_ai/penyedia/penyedia_bahasa.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    AppL10n.setLanguageCode(LanguageProvider.indonesian);
  });

  test('Main app widget type is compilable and available', () {
    expect(const SehatiAIApp(), isA<SehatiAIApp>());
  });

  test('LanguageProvider switches between id and en and persists preference',
      () async {
    final provider = LanguageProvider(initialCode: LanguageProvider.indonesian);
    expect(provider.isIndonesian, true);
    expect(provider.isEnglish, false);
    expect(tr('Pengaturan'), 'Pengaturan');
    expect(trPair('Beranda', 'Home'), 'Beranda');

    await provider.setLanguage(LanguageProvider.english);
    expect(provider.isEnglish, true);
    expect(provider.locale, const Locale('en'));
    expect(tr('Pengaturan'), 'Settings');
    expect(trPair('Beranda', 'Home'), 'Home');
    expect(AppL10n.aiLanguageDirective(), contains('English'));

    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString(LanguageProvider.prefKey), LanguageProvider.english);

    await provider.setLanguage(LanguageProvider.indonesian);
    expect(provider.isIndonesian, true);
    expect(tr('Pengaturan'), 'Pengaturan');
    expect(prefs.getString(LanguageProvider.prefKey), LanguageProvider.indonesian);
  });

  testWidgets(
      'LanguageRadioCard radio buttons translate reactive widgets immediately',
      (tester) async {
    final provider = LanguageProvider(initialCode: LanguageProvider.indonesian);

    await tester.pumpWidget(
      ChangeNotifierProvider<LanguageProvider>.value(
        value: provider,
        child: MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: Column(
                children: [
                  const LanguageRadioCard(),
                  const TrText('Mode Gelap'),
                  Builder(
                    builder: (context) => Text(
                      context.trPair('Simpan Perubahan', 'Save Changes'),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );

    expect(find.text('Bahasa Aplikasi'), findsOneWidget);
    expect(find.text('Mode Gelap'), findsOneWidget);
    expect(find.text('Simpan Perubahan'), findsOneWidget);

    await tester.tap(find.text('English'));
    await tester.pumpAndSettle();

    expect(provider.isEnglish, true);
    expect(find.text('App Language'), findsOneWidget);
    expect(find.text('Dark Mode'), findsOneWidget);
    expect(find.text('Save Changes'), findsOneWidget);

    await tester.tap(find.text('Bahasa Indonesia'));
    await tester.pumpAndSettle();

    expect(provider.isIndonesian, true);
    expect(find.text('Bahasa Aplikasi'), findsOneWidget);
    expect(find.text('Mode Gelap'), findsOneWidget);
    expect(find.text('Simpan Perubahan'), findsOneWidget);
  });
}
