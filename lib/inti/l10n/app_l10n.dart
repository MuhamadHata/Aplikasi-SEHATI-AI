import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../penyedia/penyedia_bahasa.dart';
import 'kamus_terjemahan.dart';

/// Central localization helper for translating SEHATI-AI between Indonesian and English.
class AppL10n {
  AppL10n._();

  static String _languageCode = 'id';

  static String get languageCode => _languageCode;
  static bool get isEnglish => _languageCode == 'en';
  static bool get isIndonesian => _languageCode != 'en';

  static void setLanguageCode(String code) {
    _languageCode = code == 'en' ? 'en' : 'id';
  }

  /// Translates [idText] to English when English is active.
  /// Returns [enOverride] if provided, otherwise looks up [idText] in [appTranslationsIdToEn].
  static String tr(String idText, [String? enOverride]) {
    if (!isEnglish) return idText;
    if (enOverride != null) return enOverride;
    return appTranslationsIdToEn[idText] ?? idText;
  }

  /// Returns [enText] if English is active, otherwise [idText].
  static String pair(String idText, String enText) {
    return isEnglish ? enText : idText;
  }

  /// Translates a template with `{key}` placeholders.
  static String trf(String idTemplate, Map<String, String> params) {
    var result = tr(idTemplate);
    params.forEach((key, value) {
      result = result.replaceAll('{$key}', value);
    });
    return result;
  }

  /// Language instruction appended to AI prompts so LLM responses match the active app language.
  static String aiLanguageDirective() {
    return isEnglish
        ? 'IMPORTANT: Respond entirely in natural, clear, empathetic English.'
        : 'PENTING: Jawab sepenuhnya dalam Bahasa Indonesia yang alami, jelas, dan empatik.';
  }
}

/// Top-level convenience translator for non-widget contexts (services, models, callbacks).
String tr(String idText, [String? enOverride]) =>
    AppL10n.tr(idText, enOverride);

/// Top-level bilingual pair selector for non-widget contexts or interpolated strings in callbacks.
String trPair(String idText, String enText) => AppL10n.pair(idText, enText);

/// Reactive BuildContext extension that rebuilds widgets whenever [LanguageProvider] changes.
extension BuildContextL10n on BuildContext {
  bool get isEn {
    try {
      return watch<LanguageProvider>().isEnglish;
    } catch (_) {
      return Localizations.maybeLocaleOf(this)?.languageCode == 'en' ||
          AppL10n.isEnglish;
    }
  }

  bool get isEnRead {
    try {
      return read<LanguageProvider>().isEnglish;
    } catch (_) {
      return AppL10n.isEnglish;
    }
  }

  String tr(String idText, [String? enOverride]) {
    final en = isEn;
    if (!en) return idText;
    if (enOverride != null) return enOverride;
    return appTranslationsIdToEn[idText] ?? idText;
  }

  String trPair(String idText, String enText) {
    return isEn ? enText : idText;
  }

  String trf(String idTemplate, Map<String, String> params) {
    final _ = isEn;
    return AppL10n.trf(idTemplate, params);
  }
}

/// Const-compatible Text widget that reacts automatically to language changes.
class TrText extends StatelessWidget {
  final String text;
  final String? enText;
  final TextStyle? style;
  final TextAlign? textAlign;
  final int? maxLines;
  final TextOverflow? overflow;
  final bool? softWrap;
  final StrutStyle? strutStyle;

  const TrText(
    this.text, {
    super.key,
    this.enText,
    this.style,
    this.textAlign,
    this.maxLines,
    this.overflow,
    this.softWrap,
    this.strutStyle,
  });

  @override
  Widget build(BuildContext context) {
    final translated = context.tr(text, enText);
    return Text(
      translated,
      style: style,
      textAlign: textAlign,
      maxLines: maxLines,
      overflow: overflow,
      softWrap: softWrap,
      strutStyle: strutStyle,
    );
  }
}
