import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../inti/l10n/app_l10n.dart';
import '../penyedia/penyedia_bahasa.dart';

/// Card containing radio buttons to switch the entire app between Bahasa Indonesia and English.
class LanguageRadioCard extends StatelessWidget {
  const LanguageRadioCard({super.key});

  @override
  Widget build(BuildContext context) {
    final langProvider = context.watch<LanguageProvider>();
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final current = langProvider.languageCode;

    return Container(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 10),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: theme.dividerColor.withValues(alpha: isDark ? 0.15 : 0.08),
        ),
        boxShadow: isDark
            ? []
            : const [
                BoxShadow(
                  color: Color(0x08000000),
                  blurRadius: 8,
                  offset: Offset(0, 2),
                ),
              ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: theme.colorScheme.primary.withValues(alpha: 0.10),
                  borderRadius: BorderRadius.circular(9),
                ),
                child: const Center(
                  child: Text('🌐', style: TextStyle(fontSize: 17)),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      context.tr('Bahasa Aplikasi'),
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: theme.textTheme.bodyLarge?.color,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      context.tr('Pilih bahasa tampilan aplikasi'),
                      style: TextStyle(
                        fontSize: 12,
                        color: theme.hintColor,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          RadioGroup<String>(
            groupValue: current,
            onChanged: (value) async {
              if (value == null || value == current) return;
              await langProvider.setLanguage(value);
              if (context.mounted) {
                ScaffoldMessenger.of(context)
                  ..hideCurrentSnackBar()
                  ..showSnackBar(
                    SnackBar(
                      content: Text(
                        value == LanguageProvider.english
                            ? 'Language switched to English'
                            : 'Bahasa berhasil diubah ke Bahasa Indonesia',
                      ),
                      duration: const Duration(seconds: 2),
                    ),
                  );
              }
            },
            child: Column(
              children: [
                _LanguageRadioOption(
                  value: LanguageProvider.indonesian,
                  selected: current == LanguageProvider.indonesian,
                  flag: '🇮🇩',
                  title: 'Bahasa Indonesia',
                  subtitle: 'Indonesia',
                  onTap: () => langProvider.setLanguage(LanguageProvider.indonesian),
                ),
                const SizedBox(height: 6),
                _LanguageRadioOption(
                  value: LanguageProvider.english,
                  selected: current == LanguageProvider.english,
                  flag: '🇺🇸',
                  title: 'English',
                  subtitle: 'Inggris',
                  onTap: () => langProvider.setLanguage(LanguageProvider.english),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _LanguageRadioOption extends StatelessWidget {
  final String value;
  final bool selected;
  final String flag;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const _LanguageRadioOption({
    required this.value,
    required this.selected,
    required this.flag,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final primary = theme.colorScheme.primary;
    final isDark = theme.brightness == Brightness.dark;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: selected
              ? primary.withValues(alpha: isDark ? 0.16 : 0.08)
              : Colors.transparent,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: selected
                ? primary.withValues(alpha: 0.45)
                : theme.dividerColor.withValues(alpha: isDark ? 0.14 : 0.08),
          ),
        ),
        child: Row(
          children: [
            Radio<String>(
              value: value,
              activeColor: primary,
              materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
            const SizedBox(width: 4),
            Text(flag, style: const TextStyle(fontSize: 18)),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                title,
                style: TextStyle(
                  fontSize: 13.5,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                  color: selected ? primary : theme.textTheme.bodyLarge?.color,
                ),
              ),
            ),
            Text(
              subtitle,
              style: TextStyle(
                fontSize: 11.5,
                color: theme.hintColor,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
