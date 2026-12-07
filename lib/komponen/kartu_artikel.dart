import 'package:flutter/material.dart';
import 'package:sehati_ai/inti/l10n/app_l10n.dart';
import '../inti/tema/design_tokens.dart';
import '../inti/tema/ui_komponen.dart';
import '../layar/layar_detail_artikel.dart';

import '../../inti/model/model.dart';

class ArticleCard extends StatelessWidget {
  final Article article;
  final bool inGrid;

  const ArticleCard({super.key, required this.article, this.inGrid = false});

  @override
  Widget build(BuildContext context) {
    final isEn = context.isEn;
    final color = Color(article.colorHex);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return WarmClinicalTapScale(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => ArticleDetailScreen(article: article),
          ),
        );
      },
      child: Container(
        width: inGrid ? double.infinity : 195,
        margin: inGrid ? EdgeInsets.zero : const EdgeInsets.only(right: 12),
        decoration: BoxDecoration(
          color: isDark ? AppColors.darkSurface : AppColors.surfaceContainer,
          borderRadius: BorderRadius.circular(AppTokens.radiusMd),
          border: Border.all(color: AppColors.borderColor(context)),
          boxShadow: AppColors.subtleShadow(context),
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // ── Image / Emoji area ───────────────────────────────────────
              SizedBox(
                height: 88,
                width: double.infinity,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    // Background tint
                    Container(
                      color: color.withValues(alpha: isDark ? 0.18 : 0.10),
                    ),

                    // Network image (if available)
                    if (article.imageUrl != null &&
                        article.imageUrl!.isNotEmpty)
                      Image.network(
                        article.imageUrl!,
                        fit: BoxFit.cover,
                        errorBuilder: (context, error, stackTrace) =>
                            _buildEmojiCover(color),
                      )
                    else
                      _buildEmojiCover(color),

                    // Category chip overlay (bottom-left)
                    Positioned(
                      left: 8,
                      bottom: 8,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: AppColors.primary.withValues(alpha: 0.90),
                          borderRadius: BorderRadius.circular(AppTokens.radiusPill),
                        ),
                        child: Text(
                          _localizedSubtitle(article.subtitle, isEn),
                          style: const TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w600,
                            color: Colors.white,
                          ),
                          maxLines: 1,
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              // ── Text area ────────────────────────────────────────────────
              Expanded(
                child: Padding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 11, vertical: 9),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Title
                      Text(
                        _localizedTitle(article.title, isEn),
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: Theme.of(context).textTheme.titleLarge?.color,
                          height: 1.35,
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),

                      const Spacer(),

                      // Read time row
                      Row(
                        children: [
                          Container(
                            width: 5,
                            height: 5,
                            decoration: BoxDecoration(
                              color: color,
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: 5),
                          Text(
                            _localizedReadTime(article.readTime, isEn),
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w500,
                              color:
                                  Theme.of(context).textTheme.labelSmall?.color,
                            ),
                          ),
                          const Spacer(),
                          Icon(
                            Icons.arrow_forward_rounded,
                            size: 13,
                            color: color.withValues(alpha: 0.8),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _localizedSubtitle(String subtitle, bool isEn) {
    if (!isEn) return subtitle;
    switch (subtitle.trim()) {
      case 'Nutrisi & Gizi':
        return 'Nutrition';
      case 'Kebugaran':
        return 'Fitness';
      case 'Pemulihan Otot':
        return 'Muscle Recovery';
      case 'Hidrasi':
        return 'Hydration';
      case 'Kesehatan':
        return 'Health';
      default:
        return subtitle;
    }
  }

  String _localizedTitle(String title, bool isEn) {
    if (!isEn) return title;
    switch (title.trim()) {
      case 'Nutrisi Penting: Superfood Pembentuk Otot dan Energi':
        return 'Essential Nutrition: Muscle & Energy Superfoods';
      case 'HIIT vs Lari Jarak Jauh: Mana yang Lebih Baik Bakar Lemak?':
        return 'HIIT vs Long-Distance Running: Which Burns More Fat?';
      case 'Pentingnya Tidur Malam Untuk Pemulihan Tubuh':
        return 'The Importance of Night Sleep for Body Recovery';
      case 'Rahasia Air Putih Sebagai Pembakar Lemak Alami':
        return 'The Secret of Plain Water as a Natural Fat Burner';
      case 'Mengenal Gizi Seimbang':
        return 'Understanding Balanced Nutrition';
      default:
        return title;
    }
  }

  String _localizedReadTime(String readTime, bool isEn) {
    if (isEn) {
      return readTime
          .replaceAll(RegExp(r'\bmenit baca\b', caseSensitive: false), 'min read')
          .replaceAll(RegExp(r'\bmenit\b', caseSensitive: false), 'min');
    }
    return readTime
        .replaceAll(RegExp(r'\bmin read\b', caseSensitive: false), 'menit baca')
        .replaceAll(RegExp(r'\bmin\b', caseSensitive: false), 'menit');
  }

  Widget _buildEmojiCover(Color color) {
    return Center(
      child: Text(
        article.emoji,
        style: const TextStyle(fontSize: 34),
      ),
    );
  }
}
