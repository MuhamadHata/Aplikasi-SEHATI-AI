import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../inti/l10n/app_l10n.dart';

/// Manages the active application language (`id` for Indonesian, `en` for English).
class LanguageProvider extends ChangeNotifier {
  static const String prefKey = 'app_language';
  static const String indonesian = 'id';
  static const String english = 'en';

  String _languageCode;

  String get languageCode => _languageCode;
  bool get isEnglish => _languageCode == english;
  bool get isIndonesian => _languageCode == indonesian;
  Locale get locale => Locale(_languageCode);

  /// `initialCode` is pre-loaded from SharedPreferences in `main()` before `runApp()`
  /// to prevent a flash of the wrong language on startup.
  LanguageProvider({String initialCode = indonesian})
      : _languageCode = initialCode == english ? english : indonesian {
    AppL10n.setLanguageCode(_languageCode);
    Intl.defaultLocale = _languageCode == english ? 'en_US' : 'id_ID';
  }

  Future<void> setLanguage(String code) async {
    final normalized = code == english ? english : indonesian;
    if (_languageCode == normalized) return;

    _languageCode = normalized;
    AppL10n.setLanguageCode(normalized);
    Intl.defaultLocale = normalized == english ? 'en_US' : 'id_ID';

    notifyListeners();

    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(prefKey, normalized);
  }
}
