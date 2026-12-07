import 'package:flutter/material.dart';
import 'package:sehati_ai/inti/l10n/app_l10n.dart';
import '../inti/tema/design_tokens.dart';
import '../inti/tema/ui_komponen.dart';

/// Statistik card — Warm Clinical:
/// - Corner radius 12px, border 1px solid #E4E8E5, subtle elevation, internal padding 16px
/// - No fixed height; wraps naturally & scales numeric values dynamically (e.g. 1000+ langkah)
class StatCard extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final String unit;
  final List<Color> gradientColors;
  final VoidCallback? onTap;
  final bool wrapExpanded;

  const StatCard({
    super.key,
    required this.icon,
    required this.label,
    required this.value,
    required this.unit,
    required this.gradientColors,
    this.onTap,
    this.wrapExpanded = true,
  });

  @override
  Widget build(BuildContext context) {
    final accentColor = gradientColors.first;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final effectiveAccent = isDark
        ? Color.lerp(accentColor, Colors.white, 0.25)!
        : accentColor;

    final card = WarmClinicalTapScale(
      onTap: onTap,
      minHeight: AppTokens.touchMin,
      child: Container(
        margin: EdgeInsets.zero,
        decoration: BoxDecoration(
          color: isDark ? AppColors.darkSurface : AppColors.surfaceContainer,
          borderRadius: BorderRadius.circular(AppTokens.radiusMd),
          border: Border.all(
            color: AppColors.borderColor(context),
            width: 1,
          ),
          boxShadow: AppColors.subtleShadow(context),
        ),
        child: Padding(
          padding: const EdgeInsets.all(AppTokens.medium),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.center,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: accentColor.withValues(alpha: isDark ? 0.20 : 0.12),
                  borderRadius: BorderRadius.circular(AppTokens.radiusSm),
                ),
                child: Center(
                  child: Icon(
                    icon,
                    size: 20,
                    color: effectiveAccent,
                  ),
                ),
              ),
              const SizedBox(height: AppTokens.small),
              ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 26),
                child: SizedBox(
                  width: double.infinity,
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.center,
                    child: RichText(
                      textAlign: TextAlign.center,
                      maxLines: 1,
                      text: TextSpan(
                        children: [
                          TextSpan(
                            text: value,
                            style: Theme.of(context)
                                .textTheme
                                .headlineMedium
                                ?.copyWith(
                                  fontWeight: FontWeight.w700,
                                  fontSize: 19,
                                  height: 1.15,
                                  fontFamily: 'Poppins',
                                  fontFeatures: const [
                                    FontFeature.tabularFigures(),
                                  ],
                                  color: Theme.of(context)
                                      .textTheme
                                      .titleLarge
                                      ?.color,
                                ),
                          ),
                          TextSpan(
                            text: ' ${context.tr(unit)}',
                            style: Theme.of(context)
                                .textTheme
                                .labelSmall
                                ?.copyWith(
                                  fontWeight: FontWeight.w500,
                                  color: Theme.of(context)
                                      .textTheme
                                      .bodySmall
                                      ?.color,
                                ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: AppTokens.micro),
              Text(
                context.tr(label),
                textAlign: TextAlign.center,
                softWrap: true,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      fontWeight: FontWeight.w500,
                      fontSize: 12,
                      color: Theme.of(context).textTheme.bodySmall?.color,
                    ),
              ),
            ],
          ),
        ),
      ),
    );

    if (wrapExpanded) {
      return Expanded(child: card);
    }
    return card;
  }
}
