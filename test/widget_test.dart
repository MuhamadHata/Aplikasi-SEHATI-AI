// Basic unit and smoke test for SehatiAI
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sehati_ai/penyedia/penyedia_tema.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('ThemeProvider initial state and toggle', () async {
    SharedPreferences.setMockInitialValues({});
    final provider = ThemeProvider(initialDark: false);
    expect(provider.isDarkMode, false);
    await provider.toggleTheme(true);
    expect(provider.isDarkMode, true);
  });
}
