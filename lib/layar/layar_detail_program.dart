import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:sehati_ai/inti/l10n/app_l10n.dart';
import '../../penyedia/penyedia_aktivitas.dart';
import '../../inti/tema/design_tokens.dart';
import 'layar_referensi.dart';

class ProgramDetailScreen extends StatelessWidget {
  final Map<String, dynamic> data;
  final String type; // 'diet'

  const ProgramDetailScreen(
      {super.key, required this.data, required this.type});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final ext = theme.extension<AppThemeExtension>();

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      body: CustomScrollView(
        slivers: [
          // Header Cover
          SliverAppBar(
            backgroundColor: theme.scaffoldBackgroundColor,
            expandedHeight: 250,
            pinned: true,
            leading: IconButton(
              icon: Icon(Icons.arrow_back_ios,
                  color: theme.colorScheme.onSurface),
              onPressed: () => Navigator.pop(context),
            ),
            flexibleSpace: FlexibleSpaceBar(
              background: Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      (ext?.success ?? Colors.green).withValues(alpha: 0.2),
                      theme.scaffoldBackgroundColor
                    ],
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                  ),
                ),
                child: Center(
                  child: Text(
                    data['emoji'] ?? '✨',
                    style: const TextStyle(fontSize: 103),
                  ),
                ),
              ),
            ),
          ),

          // Content
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.all(24.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Badges (if any)
                  if (data['badge'] != null &&
                      data['badge'].toString().isNotEmpty)
                    Container(
                      margin: const EdgeInsets.only(bottom: 12),
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color:
                            (data['badgeColor'] as Color? ?? AppColors.primary)
                                .withValues(alpha: 0.2),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        data['badge'],
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w800,
                          color: (data['badgeColor'] as Color? ??
                              theme.colorScheme.primary),
                        ),
                      ),
                    ),

                  // Title
                  Text(
                    data['name'] ?? data['title'] ?? 'Program',
                    style: TextStyle(
                      fontSize: 31,
                      fontWeight: FontWeight.w900,
                      color: theme.colorScheme.onSurface,
                      fontFamily: 'Poppins',
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Key Stats Box
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: theme.cardColor,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                          color: theme.dividerColor.withValues(alpha: 0.1)),
                    ),
                    child: Row(
                      children: [
                        _buildStatItem(
                            Icons.local_fire_department,
                            context.trPair('Target', 'Target'),
                            '${data['cal']} ${context.trPair('kkal/hari', 'kcal/day')}',
                            ext?.warning ?? Colors.orange,
                            theme),
                        const SizedBox(width: 24),
                        _buildStatItem(
                            Icons.restaurant,
                            context.trPair('Tipe', 'Type'),
                            context.trPair('Pola Makan', 'Diet Plan'),
                            theme.colorScheme.primary,
                            theme),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),

                  // Description
                  Text(
                    context.trPair('Tentang Program', 'About Program'),
                    style: TextStyle(
                      fontSize: 21,
                      fontWeight: FontWeight.w700,
                      color: theme.colorScheme.onSurface,
                      fontFamily: 'Poppins',
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    data['longDesc'] ??
                        data['desc'] ??
                        context.trPair('Deskripsi tidak tersedia.',
                            'Description not available.'),
                    textAlign: TextAlign.start,
                    style: TextStyle(
                      fontSize: 16,
                      color: theme.textTheme.bodyMedium?.color
                          ?.withValues(alpha: 0.8),
                      height: 1.6,
                    ),
                  ),
                  Builder(builder: (context) {
                    final tags = ((data['referencesTags'] as List?) ?? const [])
                        .map((e) => e.toString())
                        .toList();
                    if (tags.isEmpty) return const SizedBox.shrink();
                    return Align(
                      alignment: Alignment.centerRight,
                      child: TextButton.icon(
                        onPressed: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => ReferencesScreen(
                              tags: tags,
                              title:
                                  '${trPair('Sumber', 'Sources')}: ${data['name'] ?? data['title'] ?? 'Program'}',
                            ),
                          ),
                        ),
                        icon: const Icon(Icons.menu_book_rounded, size: 18),
                        label: Text(context.trPair(
                            'Sumber & Kutipan', 'Sources & Citations')),
                      ),
                    );
                  }),

                  // Diet guidance
                  const SizedBox(height: 24),
                  Text(
                      context.trPair(
                          'Sangat Disarankan ✅', 'Highly Recommended ✅'),
                      style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          color: Colors.green,
                          fontSize: 19)),
                  const SizedBox(height: 8),
                  Text(
                      data['allowed'] ??
                          context.trPair('Ikuti panduan utama.',
                              'Follow the main guidelines.'),
                      textAlign: TextAlign.start,
                      style:
                          TextStyle(color: theme.textTheme.bodySmall?.color)),
                  const SizedBox(height: 16),
                  Text(context.trPair('Dihindari ❌', 'Avoid ❌'),
                      style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          color: Colors.red,
                          fontSize: 19)),
                  const SizedBox(height: 8),
                  Text(
                      data['avoid'] ??
                          context.trPair('Makanan olahan dan tinggi gula.',
                              'Processed and high-sugar foods.'),
                      textAlign: TextAlign.start,
                      style:
                          TextStyle(color: theme.textTheme.bodySmall?.color)),

                  const SizedBox(height: 40),
                ],
              ),
            ),
          ),
        ],
      ),
      bottomNavigationBar: Consumer<ActivityProvider>(
        builder: (context, ap, _) {
          final programName = data['name'] ??
              data['title'] ??
              trPair('Program Diet', 'Diet Program');
          final isCurrentActive = ap.activeDietProgram == programName;

          return Container(
            padding: EdgeInsets.only(
              left: 24,
              right: 24,
              top: 16,
              bottom: MediaQuery.of(context).padding.bottom + 16,
            ),
            decoration: BoxDecoration(
              color: theme.scaffoldBackgroundColor,
              border: Border(
                top: BorderSide(
                    color: theme.dividerColor.withValues(alpha: 0.1)),
              ),
            ),
            child: isCurrentActive
                ? OutlinedButton.icon(
                    onPressed: () {
                      ap.cancelDietProgram();
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(trPair(
                            'Program diet "$programName" dibatalkan.',
                            'Diet program "$programName" cancelled.',
                          )),
                        ),
                      );
                      Navigator.pop(context, false);
                    },
                    icon: const Icon(Icons.close_rounded, color: Colors.redAccent),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.redAccent,
                      side: const BorderSide(color: Colors.redAccent, width: 1.6),
                      padding: const EdgeInsets.symmetric(vertical: 15),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(30),
                      ),
                    ),
                    label: Text(
                      context.trPair('Batalkan Diet Ini', 'Cancel This Diet'),
                      style: const TextStyle(
                        fontFamily: 'Poppins',
                        fontWeight: FontWeight.bold,
                        fontSize: 17,
                      ),
                    ),
                  )
                : FilledButton(
                    onPressed: () {
                      final calorieString = data['cal']?.toString() ?? '1500';
                      int targetCal = int.tryParse(calorieString) ?? 1500;

                      ap.setActiveDietProgram(programName, targetCal);
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(trPair(
                            'Diet aktif diperbarui! Saran makanan & aktivitas telah disesuaikan.',
                            'Active diet updated! Food & activity tips are now tailored.',
                          )),
                        ),
                      );
                      Navigator.pop(context, true);
                    },
                    style: FilledButton.styleFrom(
                      backgroundColor: theme.colorScheme.primary,
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(30),
                      ),
                    ),
                    child: Text(
                      context.trPair('Mulai Diet Ini', 'Start This Diet'),
                      style: const TextStyle(
                        fontFamily: 'Poppins',
                        fontWeight: FontWeight.bold,
                        fontSize: 19,
                      ),
                    ),
                  ),
          );
        },
      ),
    );
  }

  Widget _buildStatItem(
      IconData icon, String label, String value, Color color, ThemeData theme) {
    return Expanded(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
                color: color.withValues(alpha: 0.15), shape: BoxShape.circle),
            child: Icon(icon, color: color, size: 20),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label,
                    style: TextStyle(fontSize: 14, color: theme.hintColor)),
                const SizedBox(height: 2),
                Text(value,
                    style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: theme.colorScheme.onSurface)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
