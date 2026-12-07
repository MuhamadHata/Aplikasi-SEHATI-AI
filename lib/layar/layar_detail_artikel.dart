import 'package:flutter/material.dart';
import 'package:sehati_ai/inti/l10n/app_l10n.dart';
import '../../inti/model/model.dart';

class ArticleDetailScreen extends StatelessWidget {
  final Article article;

  const ArticleDetailScreen({super.key, required this.article});

  @override
  Widget build(BuildContext context) {
    final isEn = context.isEn;
    final color = Color(article.colorHex);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: CustomScrollView(
        physics: const BouncingScrollPhysics(
          parent: AlwaysScrollableScrollPhysics(),
        ),
        slivers: [
          // Elegant Header
          SliverAppBar(
            expandedHeight: 300,
            pinned: true,
            backgroundColor: Theme.of(context).scaffoldBackgroundColor,
            elevation: 0,
            leading: Padding(
              padding: const EdgeInsets.all(8.0),
              child: Container(
                decoration: BoxDecoration(
                  color: Theme.of(context).cardColor.withValues(alpha: 0.8),
                  shape: BoxShape.circle,
                ),
                child: IconButton(
                  icon: Icon(Icons.arrow_back_ios_new,
                      color: Theme.of(context).textTheme.bodyMedium?.color ??
                          Colors.white,
                      size: 20),
                  onPressed: () => Navigator.pop(context),
                ),
              ),
            ),
            flexibleSpace: FlexibleSpaceBar(
              background: Hero(
                tag: 'article_image_${article.id}',
                child: article.imageUrl != null && article.imageUrl!.isNotEmpty
                    ? Image.network(
                        article.imageUrl!,
                        fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) =>
                            _buildPlaceholderHeader(color),
                      )
                    : _buildPlaceholderHeader(color),
              ),
            ),
          ),

          // Article Content
          SliverToBoxAdapter(
            child: Container(
              transform: Matrix4.translationValues(0.0, -30.0, 0.0),
              decoration: BoxDecoration(
                color: Theme.of(context).scaffoldBackgroundColor,
                borderRadius:
                    const BorderRadius.vertical(top: Radius.circular(30)),
              ),
              padding:
                  const EdgeInsets.symmetric(horizontal: 24.0, vertical: 32.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Meta Info Row
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 6),
                        decoration: BoxDecoration(
                          color: color.withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          _localizedSubtitle(article.subtitle, isEn).toUpperCase(),
                          style: TextStyle(
                            color: color,
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                            letterSpacing: 1.0,
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Row(
                        children: [
                          Icon(Icons.access_time_rounded,
                              size: 16,
                              color: Theme.of(context)
                                  .textTheme
                                  .labelSmall
                                  ?.color),
                          const SizedBox(width: 4),
                          Text(
                            _localizedReadTime(article.readTime, isEn),
                            style: Theme.of(context).textTheme.labelSmall,
                          ),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),

                  // Title
                  Text(
                    _localizedTitle(article.title, isEn),
                    style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                              fontWeight: FontWeight.w800,
                              height: 1.3,
                              fontFamily: 'Poppins',
                            ) ??
                        const TextStyle(
                          fontSize: 28,
                          fontWeight: FontWeight.w800,
                          color: Colors.black,
                          height: 1.3,
                          fontFamily: 'Poppins',
                        ),
                  ),
                  const SizedBox(height: 24),

                  // Divider
                  Divider(
                      color:
                          Theme.of(context).dividerColor.withValues(alpha: 0.5),
                      thickness: 1.5),
                  const SizedBox(height: 24),

                  // Main Content (Body)
                  Text(
                    _localizedContent(article.content, isEn),
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                              height: 1.8,
                              letterSpacing: 0.2,
                            ) ??
                        const TextStyle(
                          fontSize: 16,
                          color: Colors.black54,
                          height: 1.8,
                          letterSpacing: 0.2,
                        ),
                    textAlign: TextAlign.start,
                  ),

                  const SizedBox(height: 40),

                  // Footer or author tag
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: isDark
                          ? const Color(0xFF1E293B)
                          : const Color(0xFFF8FAFC),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      children: [
                        CircleAvatar(
                          backgroundColor: color.withValues(alpha: 0.2),
                          radius: 24,
                          child: Text(
                            'N',
                            style: TextStyle(
                                color: color,
                                fontWeight: FontWeight.bold,
                                fontSize: 20),
                          ),
                        ),
                        const SizedBox(width: 16),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              context.trPair('Penulis Kesehatan SEHATI-AI', 'SEHATI-AI Health Writer'),
                              style: Theme.of(context)
                                      .textTheme
                                      .titleSmall
                                      ?.copyWith(
                                        fontWeight: FontWeight.bold,
                                      ) ??
                                  const TextStyle(
                                    fontWeight: FontWeight.bold,
                                    color: Colors.black,
                                    fontSize: 15,
                                  ),
                            ),
                            Text(
                              context.trPair('Kesehatan & Kebugaran', 'Health & Fitness'),
                              style: Theme.of(context).textTheme.labelSmall,
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  SizedBox(
                    height: 36 + MediaQuery.paddingOf(context).bottom,
                  ),
                ],
              ),
            ),
          ),
        ],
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

  String _localizedContent(String content, bool isEn) {
    if (!isEn) return content;
    if (content.startsWith('Membentuk otot perut (abs) bukan hanya')) {
      return 'Building abdominal muscles (abs) is not just about how many thousands of sit-ups you do—it depends heavily on what goes into your stomach! "Abs are made in the kitchen," as the popular fitness saying goes. Here are superfoods you should prioritize:\n\n'
          '1. Whole Eggs\n'
          'Very rich in leucine, an amino acid crucial for muscle tissue repair. Eggs are also high in choline and B vitamins.\n\n'
          '2. Chicken Breast & Turkey Breast\n'
          'The most efficient animal protein sources without extra unhealthy fats. Every 100 grams of chicken breast provides an average of 31 grams of high-quality protein.\n\n'
          '3. Greek Yogurt\n'
          'A great combination of casein (slow-digesting protein) and whey (fast-digesting protein). Ideal before bed so your body keeps repairing muscles while resting.\n\n'
          '4. Avocado & Almonds\n'
          'Do not fear fat! Monounsaturated fats are vital to keep testosterone balanced, a key hormone for building lean muscle mass.\n\n'
          'By combining a diet rich in these nutrients with adequate rest, your workout energy will stay at its peak!';
    }
    if (content.startsWith('Perdebatan abadi di dunia fitness:')) {
      return 'The timeless fitness debate: Is it better to do 15 minutes of high-intensity interval training (HIIT), or 1 hour of slow jogging (LISS)?\n\n'
          'HIIT (High-Intensity Interval Training)\n'
          'This method involves explosive movements for short durations followed by brief rests. HIIT\'s biggest advantage is the "Afterburn Effect" or EPOC—meaning your body keeps burning calories at an elevated rate for up to 24 hours AFTER you finish exercising.\n\n'
          'Slow Jogging (LISS Cardio)\n'
          'This type of cardio keeps your heart rate in the fat-burn zone (around 60-70% of max heart rate). It is gentle on joints and can be sustained longer, burning significant calories steadily during the session.\n\n'
          'Conclusion:\n'
          'If you are short on time and feeling energized, do HIIT. If you want to spare your joints from heavy impact and have more time, long-distance running is great. Combine both in a week (e.g., 2x HIIT, 1x Jogging) for ideal body composition results!';
    }
    if (content.startsWith('Pernahkah Anda sudah makan ekstra sehat')) {
      return 'Have you ever eaten super healthy and trained hard, yet your weight refuses to drop and your workout performance worsens? You might simply be lacking sleep.\n\n'
          'During deep sleep, the pituitary gland releases Human Growth Hormone (HGH)—the number-one repair hormone that restores nerve fibers and rebuilds micro-tears from strength training. Sleep deprivation drastically lowers this hormone.\n\n'
          'Worse still, chronic sleep loss elevates Cortisol! Cortisol is catabolic, instructing the body to break down protein (your muscle tissue) for emergency energy while storing fat around the midsection.\n\n'
          'Aim for 7-8 hours per night. Turn off screens 30 minutes before bed and keep your room as dark as possible so your brain produces optimal Melatonin.';
    }
    if (content.startsWith('Sering diabaikan, cairan tubuh kita')) {
      return 'Often overlooked, our body fluids (60% water) play a vital role in metabolic rate.\n\n'
          'Research in The Journal of Clinical Endocrinology & Metabolism found that drinking an extra 500 mL of plain water boosts cellular basal fat-burning metabolism by up to 30% for roughly 60-90 minutes.\n\n'
          'Even more so when drinking cold water. Why?\n'
          'Because your body expends extra calories warming the water up to match your core body temperature (around 37°C).\n\n'
          'Hydration Target\n'
          'Drink at least 1 glass right after waking up, and sip every 15 minutes during active workouts. Thirst is a sign that dehydration has ALREADY begun!';
    }
    if (content == 'Gizi seimbang penting bagi kesehatan...') {
      return 'Balanced nutrition is essential for overall health...';
    }
    if (content == 'Gizi seimbang tidak berarti diet ketat...') {
      return 'Balanced nutrition does not mean a strict diet...';
    }
    return content;
  }

  Widget _buildPlaceholderHeader(Color color) {
    return Container(
      color: color.withValues(alpha: 0.2),
      child: Center(
        child: Text(
          article.emoji,
          style: const TextStyle(fontSize: 100),
        ),
      ),
    );
  }
}
