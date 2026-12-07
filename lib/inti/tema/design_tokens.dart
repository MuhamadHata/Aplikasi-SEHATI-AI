import 'package:flutter/material.dart';

// ═══════════════════════════════════════════════════════════════════════════════
//  DESIGN TOKENS — semua nilai tanh apa perhitungan runtime.
//  Dikutip dari Spesifikasi Design System SEHATI-AI (8pt Grid)
// ═══════════════════════════════════════════════════════════════════════════════

class AppTokens {
  // ── Spacing Scale (Strict 4px / 8px System) ──────────────────────────────────
  static const double micro    = 4.0;   //  4 px
  static const double small    = 8.0;   //  8 px — gap antar label & angka terkait
  static const double rowGap   = 12.0;  // 12 px — gap antar baris data
  static const double medium   = 16.0;  // 16 px — padding kartu padat / screen margin
  static const double cardPad  = 20.0;  // 20 px — padding kartu utama / screen margin
  static const double large    = 24.0;  // 24 px — gap antar section utama
  static const double xlarge   = 32.0;  // 32 px
  static const double xxlarge  = 48.0;  // 48 px

  // ── Border Radius ───────────────────────────────────────────────────────────
  static const double radiusXs   = 4.0;
  static const double radiusSm   = 8.0;    // tombol dan input field
  static const double radiusMd   = 12.0;   // card utama
  static const double radiusLg   = 12.0;   // card utama (konsisten 12px)
  static const double radiusPill = 9999.0; // HANYA untuk badge status kecil

  // ── Touch Target Minimum ────────────────────────────────────────────────────
  static const double touchMin = 44.0; // min-height 44px untuk area sentuh

  // ── Elevation / Surface Depth (Dark Mode) ───────────────────────────────────
  static const int surfaceDepth1 = 1;
  static const int surfaceDepth2 = 2;
  static const int surfaceDepth3 = 3;

  // ── Divider ─────────────────────────────────────────────────────────────────
  static const double dividerThickness = 1.0; // 1px solid #E4E8E5
  static const double dividerInset = 0.0;

  // ── Calibrated Animation Durations ──────────────────────────────────────────
  static const Duration pressAnim      = Duration(milliseconds: 100); // tactile scale(0.97)
  static const Duration microAnim      = Duration(milliseconds: 140); // 120–180ms
  static const Duration smallAnim      = Duration(milliseconds: 220); // 200–250ms lokal/tab
  static const Duration modalAnim      = Duration(milliseconds: 300); // 280–350ms modal/sheet
  static const Duration pageAnim       = Duration(milliseconds: 300); // 280–350ms route
  static const Duration sheetAnim      = Duration(milliseconds: 300);
  static const Duration entranceAnim   = Duration(milliseconds: 320); // card/list entrance
  static const Duration dataMotionAnim = Duration(milliseconds: 600); // progress bar, ring, trend
  static const Duration staggerStep    = Duration(milliseconds: 38);  // 30–45ms, max 5 items
  static const double riseOffset       = 8.0;                         // translateY(8px -> 0)
  static const double pressScale       = 0.97;

  // ── Easing Curves ───────────────────────────────────────────────────────────
  static const Cubic easeEnter    = Cubic(0.22, 1.0, 0.36, 1.0); // entrance & data motion
  static const Cubic easeState    = Cubic(0.4, 0.0, 0.2, 1.0);  // state/toggle/tab in-place
  static const Cubic easeOut      = easeEnter;
  static const Cubic easeIn       = Cubic(0.4, 0.0, 1.0, 1.0);
  static const Cubic easeOutCubic = easeEnter;

  // ── Safe Area / Gesture Boundary ────────────────────────────────────────────
  static const double gestureBoundary = 20.0;
}

// ═══════════════════════════════════════════════════════════════════════════════
//  COLOR TOKENS — Warm Clinical Palette
// ═══════════════════════════════════════════════════════════════════════════════

class AppColors {
  // ── Brand (Fresh Vital Teal — segar, berenergi & tepercaya) ─────────────────
  static const Color primary         = Color(0xFF0D9488); // Vibrant Teal 600
  static const Color primaryVariant  = Color(0xFF0F766E); // Teal 700
  static const Color primaryTint     = Color(0xFFCCFBF1); // Soft Mint-Teal tint

  static const Color accent          = Color(0xFF14B8A6); // Teal 500
  static const Color accentVariant   = Color(0xFF0F766E);
  static const Color accentTint      = Color(0xFFE6FFFA);

  // ── Pillar Accents (Energetic & Clear per health metric) ────────────────────
  static const Color hydration       = Color(0xFF0284C7); // Fresh Sky Blue (Air)
  static const Color hydrationTint   = Color(0xFFE0F2FE);
  static const Color energy          = Color(0xFFEA580C); // Warm Active Orange (Kalori)
  static const Color energyTint      = Color(0xFFFFEDD5);
  static const Color sleep           = Color(0xFF4F46E5); // Calm Night Indigo (Tidur)
  static const Color sleepTint       = Color(0xFFE0E7FF);

  // ── Semantic Status (Indikator data/status) ─────────────────────────────────
  static const Color success         = Color(0xFF059669); // Fresh Emerald 600
  static const Color successLight    = Color(0xFFDCFCE7);
  static const Color warning         = Color(0xFFEA580C); // Energetic Orange 600
  static const Color warningLight    = Color(0xFFFFEDD5);
  static const Color info            = Color(0xFF0284C7); // Sky 600
  static const Color infoLight       = Color(0xFFE0F2FE);
  static const Color error           = Color(0xFFDC2626); // Red 600
  static const Color errorLight      = Color(0xFFFEE2E2);

  // ── Form Field Colors ───────────────────────────────────────────────────────
  static const Color inputBorderDefault = Color(0xFFE2EBE7);
  static const Color inputBorderFocused = Color(0xFF0D9488);
  static const Color inputBorderError   = Color(0xFFDC2626);
  static const Color inputBorderSuccess = Color(0xFF059669);

  // ── Background / Surface (LIGHT — Airy Clean White) ─────────────────────────
  static const Color surfaceBg        = Color(0xFFF7FAF9); // Clean bright mint-white
  static const Color surfaceContainer = Color(0xFFFFFFFF); // Pure white
  static const Color surfaceSecondary = Color(0xFFEEF5F2); // Fresh soft surface
  static const Color surfaceTertiary  = Color(0xFFE2EBE7); // Crisp 1px border/divider
  static const Color background       = surfaceBg;
  static const Color border           = surfaceTertiary;
  static const Color surface          = surfaceBg;

  static const Color primaryLight     = primaryTint;
  static const Color accentLight      = accentTint;
  static const Color surfaceLight     = surfaceSecondary;

  // ── Text (Light) ────────────────────────────────────────────────────────────
  static const Color textPrimary      = Color(0xFF0F1F1A); // Crisp dark charcoal
  static const Color textSecondary    = Color(0xFF3F544C);
  static const Color textMuted        = Color(0xFF52665E); // Muted label text

  // ── Fresh Energetic Gradients (khusus ring/aksi utama) ──────────────────────
  static const List<Color> gradientPrimary   = [Color(0xFF14B8A6), Color(0xFF0D9488)];
  static const List<Color> gradientAccent    = [Color(0xFF10B981), Color(0xFF059669)];
  static const List<Color> gradientHealth    = [Color(0xFF10B981), Color(0xFF059669)];
  static const List<Color> gradientHydration = [Color(0xFF38BDF8), Color(0xFF0284C7)];
  static const List<Color> gradientEnergy    = [Color(0xFFFB923C), Color(0xFFEA580C)];
  static const List<Color> gradientSunset    = [Color(0xFFF97316), Color(0xFFDC2626)];
  static const List<Color> gradientOcean     = [Color(0xFF2DD4BF), Color(0xFF0284C7)];
  static const List<Color> gradientCard      = [Color(0xFFFFFFFF), Color(0xFFFFFFFF)];

  // Skeleton shimmer hangat
  static const Color skeletonBase      = Color(0xFFE2EBE7);
  static const Color skeletonHighlight = Color(0xFFF1F7F4);

  // ── Dark Mode ───────────────────────────────────────────────────────────────
  static const Color darkBg            = Color(0xFF0F1715);
  static const Color darkSurface       = Color(0xFF17221F);
  static const Color darkSurfaceAlt    = Color(0xFF1E2D29);
  static const Color darkCard          = Color(0xFF17221F);
  static const Color darkBorder        = Color(0xFF283A35);
  static const Color darkTextPrimary   = Color(0xFFF3F8F6);
  static const Color darkTextSecondary = Color(0xFFC5D4CE);
  static const Color darkTextMuted     = Color(0xFF8AA198);
  static const Color darkPrimaryBright = Color(0xFF2DD4BF);
  static const List<Color> darkGradientCard = [Color(0xFF17221F), Color(0xFF17221F)];

  static const Color disabled = Color(0xFFC8D3CE);
  static const double disabledOpacity = 0.5;
  static const Color toastBackground = Color(0xFF0F1F1A);

  static Color borderColor(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark ? darkBorder : border;

  static List<BoxShadow> subtleShadow(BuildContext context) {
    if (Theme.of(context).brightness == Brightness.dark) return const [];
    return [
      BoxShadow(
        color: textPrimary.withValues(alpha: 0.04),
        blurRadius: 4,
        offset: const Offset(0, 1),
      ),
    ];
  }
}

// ═══════════════════════════════════════════════════════════════════════════════
//  TYPOGRAPHY SCALE — Dynamic Type (sp/pt, native font, line-height presisi)
//  Skala: Display > H1 > H2 > H3 > Body1 > Body2 > Caption
// ═══════════════════════════════════════════════════════════════════════════════

class AppTypography {
  // ── Display Title — Halaman Onboarding & Hero ──────────────────────────────
  static const double displayTitleSize   = 32.0; // sp/pt
  static const FontWeight displayTitleWeight = FontWeight.w700;
  static const double displayTitleLh    = 1.20;  // 120%

  // ── Heading 1 — Judul utama layar (AppBar Title) ──────────────────────────
  static const double h1Size            = 24.0;
  static const FontWeight h1Weight      = FontWeight.w700;
  static const double h1Lh             = 1.25;

  // ── Heading 2 — Judul seksi (Section Header) ───────────────────────────────
  static const double h2Size            = 20.0;
  static const FontWeight h2Weight      = FontWeight.w600;
  static const double h2Lh             = 1.30;

  // ── Heading 3 — Judul di dalam kartu / Modal ──────────────────────────────
  static const double h3Size            = 16.0;
  static const FontWeight h3Weight      = FontWeight.w600;
  static const double h3Lh             = 1.35;

  // ── Body 1 — Paragraf utama, isi teks, label tombol ───────────────────────
  static const double body1Size         = 14.0;
  static const FontWeight body1Weight   = FontWeight.w400;
  static const double body1Lh          = 1.50;

  // ── Body 2 — Deskripsi sekunder, helper text ───────────────────────────────
  static const double body2Size         = 13.0;
  static const FontWeight body2Weight   = FontWeight.w400;
  static const double body2Lh          = 1.40;

  // ── Caption & Badge — Label status, timestamp, footnote ────────────────────
  static const double captionSize       = 12.0;
  static const FontWeight captionWeight = FontWeight.w500;
  static const double captionLh        = 1.20;

  // ── Button Text ─────────────────────────────────────────────────────────────
  static const double buttonSize        = 14.0;
  static const FontWeight buttonWeight  = FontWeight.w600;
  static const double buttonLetterSpacing = 0.2;

  static TextStyle tabular(TextStyle style) =>
      style.copyWith(fontFeatures: const [FontFeature.tabularFigures()]);

  // ── AppBar Title specific ───────────────────────────────────────────────────
  static const double appBarTitleSize   = 17.0;
  static const FontWeight appBarTitleWeight = FontWeight.w700;

  // ── Bottom Nav Label ────────────────────────────────────────────────────────
  static const double bottomNavLabelSize = 12.0;
  static const FontWeight bottomNavLabelWeight = FontWeight.w500;
  static const FontWeight bottomNavActiveWeight = FontWeight.w700;

  // ── Icon Sizes ──────────────────────────────────────────────────────────────
  static const double iconDefault = 24.0;   // 24x24 dp — standar
  static const double iconMicro   = 16.0;   // 16x16 dp — mikro
  static const double iconSmall   = 20.0;   // 20x20 dp — input ikon

  // ── Logo splash ─────────────────────────────────────────────────────────────
  static const double logoSplashWidth  = 96.0;
  static const double logoSplashHeight = 96.0;
  static const double logoTextSize     = 36.0;
  static const FontWeight logoTextWeight = FontWeight.w900;
  static const double logoTextLetterSpacing = 1.5;
}

// ═══════════════════════════════════════════════════════════════════════════════
//  COMPONENT SPECS
// ═══════════════════════════════════════════════════════════════════════════════

class ComponentSpec {
  // ── Primary Button ─────────────────────────────────────────────────────────
  static const double btnHeight         = 44.0;  // min-height 44px
  static const double btnRadiusClean    = 8.0;   // 8px untuk tombol
  static const double btnRadiusPill     = 9999.0; // badge status pill
  static const double btnPaddingH       = 16.0;

  // ── Secondary / Outlined Button ────────────────────────────────────────────
  static const double btnOutlinedWidth  = 1.0;

  // ── Text Field ──────────────────────────────────────────────────────────────
  static const double inputHeight       = 44.0;  // min-height 44px
  static const double inputRadius       = 8.0;   // 8px untuk input field
  static const double inputPaddingH     = 16.0;
  static const double inputPaddingV     = 12.0;
  static const double iconSize          = 20.0;
  static const double inputFontSize     = 14.0;

  // ── Selection Controls ──────────────────────────────────────────────────────
  static const double checkboxSize      = 22.0;
  static const double checkboxLabelGap  = 12.0;

  // ── Switch ──────────────────────────────────────────────────────────────────
  static const double switchTrackW      = 48.0;
  static const double switchTrackH      = 26.0;
  static const double switchThumbSize   = 20.0;

  // ── Chip ────────────────────────────────────────────────────────────────────
  static const double chipHeight        = 32.0;
  static const double chipRadius        = 9999.0; // pill hanya untuk status kecil
  static const double chipPaddingH      = 12.0;
  static const double chipFontSize      = 12.0;

  // ── Bottom Navigation ──────────────────────────────────────────────────────
  static const double bottomNavHeight   = 64.0;

  // ── Card ────────────────────────────────────────────────────────────────────
  static const double cardRadius        = 12.0;  // 12px untuk card utama
  static const double cardPadding       = 16.0;  // 16px ringkasan padat / 20px utama
  static const double cardMargin        = 12.0;

  // ── Bottom Sheet / Modal ────────────────────────────────────────────────────
  static const double sheetTopRadius    = 20.0;  // 16–24dp
  static const double sheetMaxHeightPct = 0.80;  // 80% layar
  static const double overlayOpacity    = 0.50;  // 40–60% black

  // ── Toast / Snackbar ────────────────────────────────────────────────────────
  static const double toastMargin       = 20.0;  // 16–24dp dari bottom nav
  static const double toastHeight       = 48.0;  // min
  static const double toastRadius       = 10.0;  // 8–12dp

  // ── Badge ───────────────────────────────────────────────────────────────────
  static const double badgeDotSize      = 8.0;
  static const double badgeNumberH      = 18.0;  // 16–20dp
  static const double badgeOffset       = 4.0;   // -4dp offset

  // ── Skeleton ────────────────────────────────────────────────────────────────
  static const double skeletonRadius   = 8.0;
  static const int    skeletonShimmerMs = 1500;

  // ── Divider ─────────────────────────────────────────────────────────────────
  static const double dividerThick     = 1.0;
  static const double dividerInset     = 16.0;  // kiri sejajar teks

  // ── Ripple / Press feedback ─────────────────────────────────────────────────
  static const double pressOpacity      = 0.75;  // 70–80% opacity di iOS
}

// ═══════════════════════════════════════════════════════════════════════════════
//  Theme Extension — gradient & warna aksen tambahan
// ═══════════════════════════════════════════════════════════════════════════════

class AppThemeExtension extends ThemeExtension<AppThemeExtension> {
  final List<Color> gradientPrimary;
  final List<Color> gradientAccent;
  final List<Color> gradientCard;
  final Color success;
  final Color info;
  final Color warning;

  const AppThemeExtension({
    required this.gradientPrimary,
    required this.gradientAccent,
    required this.gradientCard,
    required this.success,
    required this.info,
    required this.warning,
  });

  @override
  AppThemeExtension copyWith({
    List<Color>? gradientPrimary,
    List<Color>? gradientAccent,
    List<Color>? gradientCard,
    Color? success,
    Color? info,
    Color? warning,
  }) {
    return AppThemeExtension(
      gradientPrimary: gradientPrimary ?? this.gradientPrimary,
      gradientAccent: gradientAccent ?? this.gradientAccent,
      gradientCard: gradientCard ?? this.gradientCard,
      success: success ?? this.success,
      info: info ?? this.info,
      warning: warning ?? this.warning,
    );
  }

  static List<Color> _lerpGradient(List<Color> a, List<Color> b, double t) {
    if (a.length != b.length) {
      return t < 0.5 ? a : b;
    }
    return List.generate(
      a.length,
      (i) => Color.lerp(a[i], b[i], t) ?? (t < 0.5 ? a[i] : b[i]),
    );
  }

  @override
  AppThemeExtension lerp(ThemeExtension<AppThemeExtension>? other, double t) {
    if (other is! AppThemeExtension) return this;
    return AppThemeExtension(
      gradientPrimary: _lerpGradient(gradientPrimary, other.gradientPrimary, t),
      gradientAccent: _lerpGradient(gradientAccent, other.gradientAccent, t),
      gradientCard: _lerpGradient(gradientCard, other.gradientCard, t),
      success: Color.lerp(success, other.success, t)!,
      info: Color.lerp(info, other.info, t)!,
      warning: Color.lerp(warning, other.warning, t)!,
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════════
//  RESPONSIVE & INSET HELPERS (Adaptive UI)
// ═══════════════════════════════════════════════════════════════════════════════

extension SehatiResponsiveX on BuildContext {
  /// Bottom system inset (misal navigation bar Android 3-button atau gesture bar)
  double get bottomInset => MediaQuery.of(this).padding.bottom;

  /// Top system inset (status bar / notch)
  double get topInset => MediaQuery.of(this).padding.top;

  /// Lebar layar perangkat
  double get screenWidth => MediaQuery.of(this).size.width;

  /// Tinggi layar perangkat
  double get screenHeight => MediaQuery.of(this).size.height;

  /// Perangkat layar sempit (< 360dp)
  bool get isCompactWidth => screenWidth < 360;

  /// Perangkat layar pendek (< 680dp)
  bool get isCompactHeight => screenHeight < 680;
}

