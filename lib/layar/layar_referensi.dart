import 'package:flutter/material.dart';
import 'package:sehati_ai/inti/l10n/app_l10n.dart';
import 'package:url_launcher/url_launcher.dart';
import '../inti/layanan/layanan_referensi.dart';
import '../inti/model/referensi.dart';
import '../inti/tema/design_tokens.dart';

class ReferencesScreen extends StatelessWidget {
  final String title;
  final List<String> tags;
  final List<String> codes;

  const ReferencesScreen({
    super.key,
    this.title = 'Sumber & Kutipan',
    this.tags = const [],
    this.codes = const [],
  });

  String? _yearOf(String? published) {
    if (published == null || published.trim().isEmpty) return null;
    final dt = DateTime.tryParse(published.trim());
    if (dt != null) return dt.year.toString();
    final m = RegExp(r'\b(19\d{2}|20\d{2})\b').firstMatch(published);
    return m?.group(0);
  }

  String _localizedTitle(BuildContext context, String rawTitle) {
    final isEn = context.isEn;
    if (!isEn) return rawTitle;
    const exactMap = <String, String>{
      'Sumber & Kutipan': 'Sources & Citations',
      'Sumber Saran AI': 'AI Advice Sources',
      'Sumber: Aging Score': 'Sources: Aging Score',
      'Referensi: Analisis Gait': 'References: Gait Analysis',
      'Referensi: Glukosa & Metabolisme': 'References: Glucose & Metabolism',
      'Sumber: Aktivitas Fisik': 'Sources: Physical Activity',
      'Sumber: Pedigree Function': 'Sources: Pedigree Function',
      'Sumber: Gizi & Gula': 'Sources: Nutrition & Sugar',
      'Referensi: Tren Kesehatan': 'References: Health Trends',
    };
    if (exactMap.containsKey(rawTitle)) return exactMap[rawTitle]!;
    if (rawTitle.startsWith('Sumber: ')) {
      return 'Sources: ${rawTitle.substring(8)}';
    }
    if (rawTitle.startsWith('Referensi: ')) {
      return 'References: ${rawTitle.substring(11)}';
    }
    return context.tr(rawTitle);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        backgroundColor: theme.scaffoldBackgroundColor,
        title: Text(
          _localizedTitle(context, title),
          style: TextStyle(
            fontFamily: 'Poppins',
            fontWeight: FontWeight.w800,
            color: theme.textTheme.titleLarge?.color,
          ),
        ),
      ),
      body: FutureBuilder<List<ReferenceItem>>(
        future: codes.isNotEmpty
            ? ReferenceService.instance.getByCodes(codes)
            : ReferenceService.instance.getByTags(tags),
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const Center(
              child: CircularProgressIndicator(color: AppColors.primary),
            );
          }
          final items = snapshot.data ?? const [];
          if (items.isEmpty) {
            return Center(
              child: Text(
                context.trPair('Tidak ada sumber untuk kategori ini.',
                    'No sources found for this category.'),
                style: TextStyle(color: theme.hintColor),
              ),
            );
          }

          return ListView.builder(
            physics: const BouncingScrollPhysics(
              parent: AlwaysScrollableScrollPhysics(),
            ),
            padding: EdgeInsets.fromLTRB(
              16,
              16,
              16,
              28 + MediaQuery.paddingOf(context).bottom,
            ),
            itemCount: items.length,
            itemBuilder: (context, i) {
              final it = items[i];
              final y = _yearOf(it.published);

              return Container(
                margin: const EdgeInsets.only(bottom: 12),
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: theme.cardColor,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: theme.dividerColor.withValues(alpha: 0.12),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      it.title,
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        color: theme.colorScheme.onSurface,
                        fontFamily: 'Poppins',
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${it.publisher}${y != null ? ' ($y)' : ''}',
                      style: TextStyle(
                        fontSize: 12,
                        color: theme.colorScheme.onSurface.withValues(alpha: 0.65),
                      ),
                    ),
                    const SizedBox(height: 10),
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: theme.colorScheme.surfaceContainerHighest
                            .withValues(alpha: 0.35),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: theme.dividerColor.withValues(alpha: 0.10),
                        ),
                      ),
                      child: Text(
                        '"${it.quote}"',
                        style: TextStyle(
                          height: 1.4,
                          fontSize: 13,
                          color: theme.colorScheme.onSurface.withValues(alpha: 0.85),
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 10, vertical: 6),
                            decoration: BoxDecoration(
                              color: AppColors.primary.withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Text(
                              it.code,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w800,
                                color: AppColors.primary,
                              ),
                            ),
                          ),
                        ),
                        const Spacer(),
                        TextButton.icon(
                          onPressed: () async {
                            final uri = Uri.tryParse(it.url);
                            if (uri == null) return;
                            await launchUrl(uri,
                                mode: LaunchMode.externalApplication);
                          },
                          icon: const Icon(Icons.open_in_new_rounded, size: 18),
                          label: Text(
                              context.trPair('Buka sumber', 'Open source')),
                        ),
                      ],
                    )
                  ],
                ),
              );
            },
          );
        },
      ),
    );
  }
}
