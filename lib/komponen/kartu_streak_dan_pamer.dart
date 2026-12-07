// ==========================================
// BAGIAN: KOMPONEN STREAK & KARTU PAMER SKOR KESEHATAN
// - Animasi api streak saat target harian tercapai & menyala (7, 30, 60+ hari)
// - Kartu pamer lengkap (Streak + Health Score + Rincian Isi Target)
//   siap ekspor PNG dan teks via SharePlus
// ==========================================

import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:intl/intl.dart';
import 'package:path_provider/path_provider.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';

import '../inti/l10n/app_l10n.dart';
import '../inti/model/streak_kesehatan.dart';
import '../inti/tema/design_tokens.dart';
import '../inti/tema/ui_komponen.dart';
import '../komponen/progres_lingkaran.dart';
import '../penyedia/penyedia_aktivitas.dart';

/// Emblem maskot Nubi & api streak beranimasi:
/// - `streakDays <= 0` (padam): api berwarna hitam tenang di samping maskot Nubi
/// - `streakDays > 0` (menyala): api berwarna merah-oranye menari dinamis dengan bara naik, proporsional lebih kecil dari maskot Nubi
class StreakFlameEmblem extends StatefulWidget {
  final int streakDays;
  final double size;
  final bool animate;

  const StreakFlameEmblem({
    super.key,
    required this.streakDays,
    this.size = 64,
    this.animate = true,
  });

  @override
  State<StreakFlameEmblem> createState() => _StreakFlameEmblemState();
}

class _StreakFlameEmblemState extends State<StreakFlameEmblem>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1100),
    );
    _syncAnimation(shouldRun: widget.animate);
  }

  void _syncAnimation({required bool shouldRun}) {
    if (shouldRun) {
      if (!_controller.isAnimating) {
        _controller.repeat();
      }
    } else {
      if (_controller.isAnimating) {
        _controller.stop();
      }
    }
  }

  @override
  void didUpdateWidget(covariant StreakFlameEmblem oldWidget) {
    super.didUpdateWidget(oldWidget);
    final disableMotion = MediaQuery.disableAnimationsOf(context);
    _syncAnimation(shouldRun: widget.animate && !disableMotion);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final disableMotion = MediaQuery.disableAnimationsOf(context);
    _syncAnimation(shouldRun: widget.animate && !disableMotion);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final active = widget.streakDays > 0;
    final disableMotion = MediaQuery.disableAnimationsOf(context);
    final shouldAnimate = widget.animate && !disableMotion;

    // Gunakan asset animasi maskot khusus streak:
    // - Menyala (>0): Nubi membara bersemangat
    // - Padam (<=0): Nubi lesu & kelelahan
    final mascotAsset = active
        ? (shouldAnimate
            ? 'assets/images/maskot_nubi_streak_lit_anim.webp'
            : 'assets/images/maskot_nubi_streak_lit.webp')
        : (shouldAnimate
            ? 'assets/images/maskot_nubi_streak_lesu_anim.webp'
            : 'assets/images/maskot_nubi_streak_lesu.webp');

    final flamePalette = _StreakFlamePalette.forStreak(widget.streakDays);

    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        final t = shouldAnimate ? _controller.value : 0.35;

        // Komposisi seimbang: Nubi besar & jernih (0.92x), api menyelimuti lembut di belakangnya (1.00x x 1.08x)
        final mascotSize = widget.size * 0.92;
        final auraW = widget.size * 1.00;
        final auraH = widget.size * 1.08;

        return SizedBox(
          width: widget.size,
          height: widget.size,
          child: Stack(
            clipBehavior: Clip.none,
            alignment: Alignment.center,
            children: [
              // 1. Api organik berlapis di belakang Nubi (hitam tenang saat padam, merah-oranye mengalir saat menyala)
              Positioned.fill(
                child: OverflowBox(
                  maxWidth: auraW,
                  maxHeight: auraH,
                  child: CustomPaint(
                    size: Size(auraW, auraH),
                    painter: _BlazingFlameAuraPainter(
                      progress: t,
                      streakDays: widget.streakDays,
                      palette: flamePalette,
                    ),
                  ),
                ),
              ),
              // 2. Maskot Nubi (animasi artikulasi alami membara / lesu dari WebP)
              Align(
                alignment: const Alignment(0, -0.06),
                child: SizedBox(
                  width: mascotSize,
                  height: mascotSize,
                  child: Image.asset(
                    mascotAsset,
                    fit: BoxFit.contain,
                    alignment: Alignment.bottomCenter,
                    errorBuilder: (_, __, ___) => Image.asset(
                      'assets/images/maskot_nubi_success.webp',
                      fit: BoxFit.contain,
                    ),
                  ),
                ),
              ),
              // 3. Cahaya pendar hangat tipis di pangkal & bara naik halus (tanpa menutupi sepatu Nubi)
              if (active)
                Positioned.fill(
                  child: IgnorePointer(
                    child: OverflowBox(
                      maxWidth: auraW,
                      maxHeight: auraH,
                      child: CustomPaint(
                        size: Size(auraW, auraH),
                        painter: _ForegroundFlameWrapPainter(
                          progress: t,
                          palette: flamePalette,
                        ),
                      ),
                    ),
                  ),
                ),
              // Lencana angka hari beruntun di bawah kaki Nubi
              Positioned(
                bottom: -widget.size * 0.09,
                child: Container(
                  padding: EdgeInsets.symmetric(
                    horizontal: math.max(6.5, widget.size * 0.10),
                    vertical: 2.0,
                  ),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [flamePalette.outerTop, flamePalette.outerBottom],
                    ),
                    borderRadius: BorderRadius.circular(AppTokens.radiusPill),
                    border: Border.all(color: Colors.white, width: 1.5),
                    boxShadow: [
                      BoxShadow(
                        color: flamePalette.outerMid.withValues(alpha: 0.34),
                        blurRadius: 6,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.local_fire_department_rounded,
                        size: math.max(10.5, widget.size * 0.16),
                        color: active
                            ? const Color(0xFFFEF08A)
                            : Colors.white70,
                      ),
                      const SizedBox(width: 2.5),
                      Text(
                        '${widget.streakDays}',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: math.max(10.5, widget.size * 0.175),
                          fontWeight: FontWeight.w900,
                          fontFamily: 'Poppins',
                          height: 1.0,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _StreakFlamePalette {
  final Color outerTop;
  final Color outerMid;
  final Color outerBottom;
  final Color innerTop;
  final Color innerBottom;
  final bool isExtinguished;

  const _StreakFlamePalette({
    required this.outerTop,
    required this.outerMid,
    required this.outerBottom,
    required this.innerTop,
    required this.innerBottom,
    this.isExtinguished = false,
  });

  static _StreakFlamePalette forStreak(int streakDays) {
    if (streakDays <= 0) {
      // Api padam berwarna hitam
      return const _StreakFlamePalette(
        outerTop: Color(0xFF0A0A0A),
        outerMid: Color(0xFF1F2937),
        outerBottom: Color(0xFF374151),
        innerTop: Color(0xFF4B5563),
        innerBottom: Color(0xFF6B7280),
        isExtinguished: true,
      );
    }
    // Api menyala berwarna merah-oranye
    return const _StreakFlamePalette(
      outerTop: Color(0xFFDC2626),
      outerMid: Color(0xFFEF4444),
      outerBottom: Color(0xFFF97316),
      innerTop: Color(0xFFFBBF24),
      innerBottom: Color(0xFFFEF08A),
    );
  }

  @override
  bool operator ==(Object other) =>
      other is _StreakFlamePalette &&
      other.outerTop == outerTop &&
      other.outerMid == outerMid &&
      other.isExtinguished == isExtinguished;

  @override
  int get hashCode => Object.hash(outerTop, outerMid, isExtinguished);
}

class _BlazingFlameAuraPainter extends CustomPainter {
  final double progress;
  final int streakDays;
  final _StreakFlamePalette palette;

  const _BlazingFlameAuraPainter({
    required this.progress,
    required this.streakDays,
    required this.palette,
  });

  /// Menggambar lidah api teardrop organik mulus dengan gelombang merambat dari pangkal ke puncak.
  Path _buildSmoothTeardropFlame(
    Size s,
    double phase,
    bool active, {
    double widthScale = 1.0,
    double heightScale = 1.0,
    double bottomY = 0.94,
    double swayAmp = 0.08,
  }) {
    final w = s.width;
    final h = s.height;
    final cx = w * 0.50;
    final halfW = w * 0.44 * widthScale;
    final topY = h * (bottomY - 0.88 * heightScale);
    final midY = h * (bottomY - 0.44 * heightScale);
    final neckY = h * (bottomY - 0.68 * heightScale);
    final baseCurveY = h * (bottomY - 0.18 * heightScale);

    // Gelombang merambat dari pangkal -> tengah -> leher -> puncak (gerakan api alami)
    final midSway = active ? w * swayAmp * 0.35 * math.sin(phase - 0.8) : 0.0;
    final neckSway = active ? w * swayAmp * 0.70 * math.sin(phase - 1.6) : 0.0;
    final tipSway = active
        ? w * swayAmp * (0.85 * math.sin(phase - 2.4) + 0.25 * math.cos(phase * 2 - 1.0))
        : 0.0;
    final tipLift = active ? h * 0.055 * math.sin(phase * 2 - 0.9) : 0.0;
    final breathe = active ? halfW * 0.045 * math.sin(phase * 2) : 0.0;

    return Path()
      ..moveTo(cx, h * bottomY)
      // Sisi kiri: pangkal bundar mulus naik ke perut kiri & mengecil anggun ke puncak
      ..cubicTo(
        cx - halfW * 0.72,
        h * bottomY,
        cx - halfW - breathe,
        baseCurveY,
        cx - halfW * 0.86 + midSway,
        midY,
      )
      ..cubicTo(
        cx - halfW * 0.74 + midSway,
        neckY,
        cx - halfW * 0.28 + neckSway,
        topY + h * 0.14,
        cx + tipSway,
        (topY - tipLift).clamp(0.0, h * 0.35),
      )
      // Sisi kanan: turun mulus berombak lembut kembali ke pangkal kanan
      ..cubicTo(
        cx + halfW * 0.28 + neckSway,
        topY + h * 0.14,
        cx + halfW * 0.74 + midSway,
        neckY,
        cx + halfW * 0.86 + midSway,
        midY,
      )
      ..cubicTo(
        cx + halfW + breathe,
        baseCurveY,
        cx + halfW * 0.72,
        h * bottomY,
        cx,
        h * bottomY,
      )
      ..close();
  }

  /// Lidah api pendamping kecil yang bergoyang halus di sisi kiri/kanan.
  Path _buildSideLick(
    Size s,
    double phase, {
    required bool isLeft,
    required double xAnchor,
    required double tipHeight,
  }) {
    final w = s.width;
    final h = s.height;
    final dir = isLeft ? -1.0 : 1.0;
    final sway = w * 0.035 * math.sin(phase + (isLeft ? 0.5 : 2.1));
    final lift = h * 0.03 * math.cos(phase * 2 + (isLeft ? 0.0 : 1.2));

    final bx = w * xAnchor;
    final by = h * 0.78;
    final tx = bx + dir * w * 0.11 + sway;
    final ty = h * tipHeight - lift;

    return Path()
      ..moveTo(bx, by)
      ..cubicTo(
        bx + dir * w * 0.12,
        h * 0.68,
        bx + dir * w * 0.16,
        h * 0.52,
        tx,
        ty,
      )
      ..cubicTo(
        bx + dir * w * 0.04,
        h * 0.48,
        bx - dir * w * 0.03,
        h * 0.64,
        bx,
        by,
      )
      ..close();
  }

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height * 0.54);
    final phase = progress * 2 * math.pi;
    final active = streakDays > 0;

    // 1. Pendar cahaya hangat di belakang (fade ke alpha 0 warna hangat agar bebas bayangan abu-abu)
    if (active) {
      final glowPulse = 0.90 + 0.10 * math.sin(phase * 2);
      final haloRadius = size.width * 0.56 * glowPulse;
      canvas.drawCircle(
        center,
        haloRadius,
        Paint()
          ..shader = ui.Gradient.radial(
            center,
            haloRadius,
            [
              palette.outerBottom.withValues(alpha: 0.30),
              palette.outerMid.withValues(alpha: 0.12),
              palette.outerBottom.withValues(alpha: 0.0),
            ],
            const [0.0, 0.56, 1.0],
          ),
      );
    }

    // 2. Lapisan Luar Api (Siluet Teardrop Organik + 2 Lidah Api Samping digambar terpisah agar tanpa lubang winding)
    final outerPaint = Paint()
      ..shader = ui.Gradient.linear(
        Offset(size.width * 0.50, size.height * 0.04),
        Offset(size.width * 0.50, size.height * 0.94),
        [
          palette.outerTop,
          palette.outerMid,
          palette.outerBottom,
        ],
        const [0.0, 0.52, 1.0],
      );

    final outerFlame = _buildSmoothTeardropFlame(
      size,
      phase,
      active,
      widthScale: 0.96,
      heightScale: 1.0,
      bottomY: 0.94,
      swayAmp: 0.075,
    );
    if (active) {
      final leftLick = _buildSideLick(size, phase, isLeft: true, xAnchor: 0.24, tipHeight: 0.38);
      final rightLick = _buildSideLick(size, phase, isLeft: false, xAnchor: 0.76, tipHeight: 0.36);
      canvas.drawPath(leftLick, outerPaint);
      canvas.drawPath(rightLick, outerPaint);
    }

    canvas.drawPath(outerFlame, outerPaint);

    if (!active) {
      canvas.drawPath(
        outerFlame,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.0
          ..color = Colors.white.withValues(alpha: 0.22),
      );
    }

    // 3. Lapisan Tengah Api (Oranye terang mengalir sedikit berbeda fase)
    final midFlame = _buildSmoothTeardropFlame(
      size,
      phase + 0.85,
      active,
      widthScale: 0.74,
      heightScale: 0.80,
      bottomY: 0.92,
      swayAmp: 0.06,
    );
    canvas.drawPath(
      midFlame,
      Paint()
        ..shader = ui.Gradient.linear(
          Offset(size.width * 0.50, size.height * 0.20),
          Offset(size.width * 0.50, size.height * 0.92),
          [
            active ? palette.outerBottom : palette.innerTop.withValues(alpha: 0.4),
            active ? palette.innerTop : palette.innerBottom.withValues(alpha: 0.45),
          ],
        ),
    );

    // 4. Inti Hangat Tengah Bawah (lembut, tanpa sudut tajam)
    final coreFlame = _buildSmoothTeardropFlame(
      size,
      phase + 1.5,
      active,
      widthScale: 0.48,
      heightScale: 0.52,
      bottomY: 0.91,
      swayAmp: 0.04,
    );
    canvas.drawPath(
      coreFlame,
      Paint()
        ..shader = ui.Gradient.linear(
          Offset(size.width * 0.50, size.height * 0.44),
          Offset(size.width * 0.50, size.height * 0.91),
          [
            palette.innerTop.withValues(alpha: active ? 0.88 : 0.25),
            palette.innerBottom.withValues(alpha: active ? 0.94 : 0.32),
          ],
        ),
    );
  }

  @override
  bool shouldRepaint(covariant _BlazingFlameAuraPainter oldDelegate) =>
      oldDelegate.progress != progress ||
      oldDelegate.streakDays != streakDays ||
      oldDelegate.palette != palette;
}

class _ForegroundFlameWrapPainter extends CustomPainter {
  final double progress;
  final _StreakFlamePalette palette;

  const _ForegroundFlameWrapPainter({
    required this.progress,
    required this.palette,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final phase = progress * 2 * math.pi;

    // Cahaya lembut hangat di pangkal kaki agar Nubi menyatu alami tanpa menutupi sepatu
    final baseCenter = Offset(w * 0.50, h * 0.86);
    final baseR = w * (0.34 + 0.03 * math.sin(phase * 2));
    canvas.drawCircle(
      baseCenter,
      baseR,
      Paint()
        ..shader = ui.Gradient.radial(
          baseCenter,
          baseR,
          [
            palette.innerTop.withValues(alpha: 0.24),
            palette.outerBottom.withValues(alpha: 0.12),
            palette.outerBottom.withValues(alpha: 0.0),
          ],
          const [0.0, 0.55, 1.0],
        ),
    );

    // Percikan bara halus naik berirama di sekitar siluet Nubi
    const count = 5;
    for (var i = 0; i < count; i++) {
      final life = (progress + i / count) % 1.0;
      final sideFactor = (i / (count - 1)) * 2.0 - 1.0; // -1..+1
      final baseX = w * (0.50 + sideFactor * 0.34);
      final driftX = math.sin(life * 2 * math.pi + i * 1.4) * w * 0.05;
      final y = h * 0.78 - life * h * 0.70;
      final alpha = math.sin(life * math.pi).clamp(0.0, 1.0) * 0.85;
      final r = (1.0 - life * 0.45) * (w * 0.022);
      canvas.drawCircle(
        Offset(baseX + driftX, y),
        r,
        Paint()
          ..color = (i.isEven ? palette.innerBottom : palette.outerBottom)
              .withValues(alpha: alpha),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _ForegroundFlameWrapPainter oldDelegate) =>
      oldDelegate.progress != progress || oldDelegate.palette != palette;
}

/// Kartu ringkasan Streak & tombol Pamerkan untuk Beranda & Profil.
class StreakOverviewCard extends StatelessWidget {
  final HealthStreakState streak;
  final VoidCallback onShowcasePressed;
  final VoidCallback? onChecklistTap;
  final PillarStreakHighlights? highlights;

  const StreakOverviewCard({
    super.key,
    required this.streak,
    required this.onShowcasePressed,
    this.onChecklistTap,
    this.highlights,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isEn = AppL10n.isEnglish;
    final c1 = Color(streak.currentTier.primaryHex);
    PillarStreakHighlights effectiveHighlights =
        highlights ?? const PillarStreakHighlights();
    if (highlights == null) {
      try {
        effectiveHighlights = context.watch<ActivityProvider>().pillarHighlights;
      } catch (_) {}
    }

    final headline = streak.currentStreak > 0
        ? context.trPair(
            '🔥 ${streak.currentStreak} Hari Beruntun!',
            '🔥 ${streak.currentStreak}-Day Streak!',
          )
        : context.trPair(
            '🔥 Nyalakan Streak Sehatmu',
            '🔥 Ignite Your Healthy Streak',
          );

    final subheadline = streak.isTodayQualified
        ? context.trPair(
            'Bagian harian hari ini sudah terisi (${streak.metPillarsCount}/5)! Lanjut menuju ${streak.nextMilestone.days} hari.',
            'Today\'s sections are filled (${streak.metPillarsCount}/5)! Onward to ${streak.nextMilestone.days} days.',
          )
        : context.trPair(
            'Isi ${streak.requiredPillarsCount - streak.metPillarsCount > 0 ? streak.requiredPillarsCount - streak.metPillarsCount : 1} bagian lagi hari ini (${streak.metPillarsCount}/${streak.requiredPillarsCount}) untuk menyalakan streak!',
            'Fill ${streak.requiredPillarsCount - streak.metPillarsCount > 0 ? streak.requiredPillarsCount - streak.metPillarsCount : 1} more section today (${streak.metPillarsCount}/${streak.requiredPillarsCount}) to light today\'s streak!',
          );

    return Container(
      padding: const EdgeInsets.all(AppTokens.cardPad),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: streak.currentStreak > 0
              ? (isDark
                  ? [
                      c1.withValues(alpha: 0.22),
                      AppColors.darkSurface,
                    ]
                  : const [
                      Color(0xFFFFF7ED),
                      Color(0xFFFFFFFF),
                    ])
              : [
                  Theme.of(context).colorScheme.surface,
                  Theme.of(context).colorScheme.surface,
                ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(AppTokens.radiusMd),
        border: Border.all(
          color: streak.currentStreak > 0
              ? c1.withValues(alpha: 0.40)
              : AppColors.borderColor(context),
          width: 1,
        ),
        boxShadow: [
          BoxShadow(
            color: (streak.currentStreak > 0 ? c1 : const Color(0xFF0F1F1A))
                .withValues(alpha: isDark ? 0.14 : 0.05),
            blurRadius: 12,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Padding(
                padding: const EdgeInsets.all(4),
                child: StreakFlameEmblem(
                  streakDays: streak.currentStreak,
                  size: 62,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      spacing: 6,
                      runSpacing: 4,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text(
                          headline,
                          style: TextStyle(
                            fontFamily: 'Poppins',
                            fontWeight: FontWeight.w800,
                            fontSize: 15,
                            color: isDark ? Colors.white : AppColors.textPrimary,
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(
                            color: c1.withValues(alpha: 0.14),
                            borderRadius: BorderRadius.circular(AppTokens.radiusPill),
                          ),
                          child: Text(
                            streak.currentTier.badge(isEn),
                            style: TextStyle(
                              fontSize: 10.5,
                              fontWeight: FontWeight.w800,
                              color: c1,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      subheadline,
                      style: TextStyle(
                        fontSize: 12,
                        height: 1.4,
                        color: isDark ? Colors.white70 : AppColors.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),

          // Progress menuju milestone berikutnya (7 -> 14 -> 30 -> 60 -> 90 -> 180 -> 365)
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Flexible(
                child: Text(
                  context.trPair(
                    'Menuju ${streak.nextMilestone.emoji} ${streak.nextMilestone.days} Hari',
                    'Next: ${streak.nextMilestone.emoji} ${streak.nextMilestone.days} Days',
                  ),
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                    color: isDark ? Colors.white70 : AppColors.textSecondary,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                '${streak.currentStreak}/${streak.nextMilestone.days} ${context.trPair('hari', 'days')}',
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w800,
                  color: c1,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          WarmClinicalProgressBar(
            value: streak.progressToNextMilestone.clamp(0.04, 1.0),
            color: c1,
            height: 7,
          ),
          const SizedBox(height: 10),

          // Indikator Mingguan Mini (7 Titik: S S R K J S M)
          _WeeklyStreakDotsRow(
            qualifiedDates: streak.qualifiedDates,
            isEn: isEn,
          ),
          if (effectiveHighlights.hasAny) ...[
            const SizedBox(height: 10),
            _PillarStreakHighlightsRow(
              highlights: effectiveHighlights,
              isEn: isEn,
            ),
          ],
          const SizedBox(height: 10),

          // Jalur Milestone (7, 14, 30, 60, 90, 180, 365)
          SizedBox(
            height: 28,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: streak.allMilestones.length,
              separatorBuilder: (_, __) => const SizedBox(width: 6),
              itemBuilder: (context, i) {
                final m = streak.allMilestones[i];
                final reached = streak.currentStreak >= m.days ||
                    streak.longestStreak >= m.days;
                final mColor = Color(m.primaryHex);
                return Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: reached
                        ? mColor.withValues(alpha: 0.16)
                        : (isDark
                            ? const Color(0xFF1E293B)
                            : const Color(0xFFF1F5F9)),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: reached
                          ? mColor
                          : Theme.of(context).dividerColor.withValues(alpha: 0.2),
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        reached ? m.emoji : '🔒',
                        style: const TextStyle(fontSize: 11),
                      ),
                      const SizedBox(width: 4),
                      Text(
                        '${m.days}${isEn ? 'd' : 'H'}',
                        style: TextStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w800,
                          color: reached
                              ? mColor
                              : (isDark ? Colors.white54 : Colors.black54),
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 10),

          // Status 5 pilar harian hari ini
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: streak.pillars.map((p) {
              final ok = p.achievedForStreak;
              return Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: ok
                      ? const Color(0xFF10B981).withValues(alpha: 0.12)
                      : (isDark
                          ? const Color(0xFF1E293B)
                          : const Color(0xFFF8FAFC)),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: ok
                        ? const Color(0xFF10B981).withValues(alpha: 0.4)
                        : Theme.of(context).dividerColor.withValues(alpha: 0.2),
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(p.emoji, style: const TextStyle(fontSize: 11)),
                    const SizedBox(width: 4),
                    Flexible(
                      child: Text(
                        p.title(isEn),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 10.5,
                          fontWeight: ok ? FontWeight.w700 : FontWeight.w500,
                          color: ok
                              ? const Color(0xFF059669)
                              : (isDark ? Colors.white70 : const Color(0xFF64748B)),
                        ),
                      ),
                    ),
                    const SizedBox(width: 3),
                    Icon(
                      ok ? Icons.check_circle_rounded : Icons.schedule_rounded,
                      size: 12,
                      color: ok
                          ? const Color(0xFF10B981)
                          : const Color(0xFF94A3B8),
                    ),
                  ],
                ),
              );
            }).toList(),
          ),
          const SizedBox(height: 12),

          // Tombol Pamerkan Skor & Rincian (Wrap agar responsif di layar sempit)
          Wrap(
            spacing: 8,
            runSpacing: 8,
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              WarmClinicalTapScale(
                onTap: onShowcasePressed,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: streak.currentStreak > 0
                          ? const [Color(0xFFEA580C), Color(0xFFF59E0B)]
                          : const [AppColors.primary, AppColors.primaryVariant],
                    ),
                    borderRadius: BorderRadius.circular(AppTokens.radiusSm),
                    boxShadow: [
                      BoxShadow(
                        color: (streak.currentStreak > 0
                                ? const Color(0xFFEA580C)
                                : AppColors.primary)
                            .withValues(alpha: 0.25),
                        blurRadius: 8,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.share_rounded, size: 16, color: Colors.white),
                      const SizedBox(width: 6),
                      Flexible(
                        child: Text(
                          context.trPair(
                              'Pamerkan Skor & Isi', 'Showcase Score & Details'),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 12,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              if (onChecklistTap != null)
                OutlinedButton.icon(
                  onPressed: onChecklistTap,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.primary,
                    side: BorderSide(color: AppColors.borderColor(context)),
                    padding: const EdgeInsets.symmetric(
                        horizontal: 12, vertical: 9),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(AppTokens.radiusSm)),
                  ),
                  icon: const Icon(Icons.emoji_events_outlined, size: 16),
                  label: Text(
                    context.trPair('Skor ${streak.healthScore}/100',
                        'Score ${streak.healthScore}/100'),
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 12,
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Dialog selebrasi beranimasi saat user menyelesaikan target harian atau menyalakan milestone streak (7, 30, ...).
class StreakCelebrationDialog extends StatelessWidget {
  final StreakCelebrationEvent event;
  final HealthStreakState streak;
  final ActivityProvider activity;

  const StreakCelebrationDialog({
    super.key,
    required this.event,
    required this.streak,
    required this.activity,
  });

  static Future<void> show(
    BuildContext context, {
    required StreakCelebrationEvent event,
    required HealthStreakState streak,
    required ActivityProvider activity,
  }) async {
    await showDialog(
      context: context,
      barrierDismissible: true,
      builder: (_) => StreakCelebrationDialog(
        event: event,
        streak: streak,
        activity: activity,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isEn = AppL10n.isEnglish;
    final c1 = Color(event.milestone.primaryHex);
    final c2 = Color(event.milestone.secondaryHex);

    final String titleText;
    final String bodyText;
    if (event.ignitedSevenDayFlame) {
      titleText = context.trPair(
        '🔥 STREAK 7 HARI MENYALA!',
        '🔥 7-DAY STREAK IGNITED!',
      );
      bodyText = context.trPair(
        'Hebat! Kamu konsisten 7 hari penuh menjaga target sehat. Api streak kini resmi menyala — lanjutkan ke target 30 hari!',
        'Awesome! You stayed consistent for 7 straight days. Your streak flame is now lit — keep pushing toward 30 days!',
      );
    } else if (event.hitMilestoneDays != null) {
      titleText = context.trPair(
        '${event.milestone.emoji} MILESTONE ${event.hitMilestoneDays} HARI!',
        '${event.milestone.emoji} ${event.hitMilestoneDays}-DAY MILESTONE!',
      );
      bodyText = event.milestone.subtitle(isEn);
    } else {
      titleText = context.trPair(
        '🔥 Streak Hari Ini Menyala!',
        '🔥 Today\'s Streak Lit!',
      );
      bodyText = event.newStreak < 7
          ? context.trPair(
              'Streak bertambah menjadi ${event.newStreak} hari! ${7 - event.newStreak} hari lagi untuk menyalakan Api Streak 7 Hari.',
              'Your streak is now ${event.newStreak} days! Just ${7 - event.newStreak} more day(s) to ignite the 7-Day Flame.',
            )
          : context.trPair(
              'Streak menyala kini ${event.newStreak} hari berturut-turut! Skor kesehatanmu ${streak.healthScore}/100.',
              'Your lit streak is now ${event.newStreak} days in a row! Health Score: ${streak.healthScore}/100.',
            );
    }

    return Dialog(
      backgroundColor: isDark ? AppColors.darkSurface : Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(22),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 112,
              height: 112,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: [
                    c1.withValues(alpha: 0.25),
                    c2.withValues(alpha: 0.03),
                  ],
                ),
              ),
              child: Center(
                child: StreakFlameEmblem(
                  streakDays: event.newStreak,
                  size: 86,
                ),
              ),
            )
                .animate()
                .scale(
                  begin: const Offset(0.75, 0.75),
                  end: const Offset(1.0, 1.0),
                  duration: AppTokens.pageAnim,
                  curve: AppTokens.easeEnter,
                )
                .fadeIn(duration: 240.ms),
            const SizedBox(height: 14),
            Text(
              titleText,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontFamily: 'Poppins',
                fontSize: 20,
                fontWeight: FontWeight.w900,
                color: isDark ? Colors.white : const Color(0xFF0F172A),
              ),
            ).animate().fadeIn(delay: 120.ms).slideY(begin: 0.2, end: 0),
            const SizedBox(height: 8),
            Text(
              bodyText,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 13,
                height: 1.45,
                color: isDark ? Colors.white70 : const Color(0xFF475569),
              ),
            ),
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: c1.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: c1.withValues(alpha: 0.35)),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    context.trPair(
                      'Skor Kesehatan: ${streak.healthScore}/100',
                      'Health Score: ${streak.healthScore}/100',
                    ),
                    style: TextStyle(
                      fontWeight: FontWeight.w800,
                      color: c1,
                      fontSize: 13,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: () {
                  Navigator.pop(context);
                  HealthShowcaseShareModal.show(context, activity);
                },
                style: FilledButton.styleFrom(
                  backgroundColor: c1,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 13),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14)),
                ),
                icon: const Icon(Icons.share_rounded, size: 18),
                label: Text(
                  context.trPair(
                      'Pamerkan Skor & Rincian 🚀',
                      'Showcase Score & Breakdown 🚀'),
                  style: const TextStyle(fontWeight: FontWeight.w800),
                ),
              ),
            ),
            const SizedBox(height: 8),
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text(
                context.trPair('Lanjutkan Hidup Sehat', 'Continue'),
                style: TextStyle(
                  color: isDark ? Colors.white70 : const Color(0xFF64748B),
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Modal preview & bagikan kartu Skor Kesehatan + Streak + Seluruh Rincian Isi Target.
class HealthShowcaseShareModal extends StatefulWidget {
  final ActivityProvider activity;

  const HealthShowcaseShareModal({
    super.key,
    required this.activity,
  });

  static Future<void> show(BuildContext context, ActivityProvider activity) {
    return showModalBottomSheet(
      context: context,
      useSafeArea: true,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => ChangeNotifierProvider.value(
        value: activity,
        child: HealthShowcaseShareModal(activity: activity),
      ),
    );
  }

  @override
  State<HealthShowcaseShareModal> createState() =>
      _HealthShowcaseShareModalState();
}

class _HealthShowcaseShareModalState extends State<HealthShowcaseShareModal> {
  final GlobalKey _captureKey = GlobalKey();
  bool _isSharing = false;

  Future<void> _shareAsImage(HealthStreakState streak) async {
    if (_isSharing) return;
    setState(() => _isSharing = true);
    final isEn = AppL10n.isEnglish;
    final ap = widget.activity;
    final shareText = streak.buildShareSummary(
      userName: ap.userName,
      isEn: isEn,
      smokingStatusLabel: ap.smokingStatusLabel,
      smokingPoints: ap.smokingHealthPoints,
    );

    try {
      await Future.delayed(const Duration(milliseconds: 60));
      final boundary = _captureKey.currentContext?.findRenderObject()
          as RenderRepaintBoundary?;
      if (boundary != null) {
        final ui.Image image = await boundary.toImage(pixelRatio: 3.0);
        final byteData =
            await image.toByteData(format: ui.ImageByteFormat.png);
        if (byteData != null) {
          final pngBytes = byteData.buffer.asUint8List();
          final dir = await getTemporaryDirectory();
          final file = File(
              '${dir.path}/sehati_streak_${DateTime.now().millisecondsSinceEpoch}.png');
          await file.writeAsBytes(pngBytes);
          await SharePlus.instance.share(
            ShareParams(
              files: [XFile(file.path)],
              text: shareText,
            ),
          );
          if (mounted) setState(() => _isSharing = false);
          return;
        }
      }
      await SharePlus.instance.share(ShareParams(text: shareText));
    } catch (_) {
      try {
        await SharePlus.instance.share(ShareParams(text: shareText));
      } catch (_) {}
    } finally {
      if (mounted) setState(() => _isSharing = false);
    }
  }

  Future<void> _shareTextOnly(HealthStreakState streak) async {
    final ap = widget.activity;
    final text = streak.buildShareSummary(
      userName: ap.userName,
      isEn: AppL10n.isEnglish,
      smokingStatusLabel: ap.smokingStatusLabel,
      smokingPoints: ap.smokingHealthPoints,
    );
    await SharePlus.instance.share(ShareParams(text: text));
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isEn = AppL10n.isEnglish;
    final ap = context.watch<ActivityProvider>();
    final streak = ap.healthStreak;

    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.sizeOf(context).height * 0.92,
      ),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF0F172A) : Colors.white,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
      ),
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(
            18,
            12,
            18,
            MediaQuery.viewInsetsOf(context).bottom +
                MediaQuery.paddingOf(context).bottom +
                22,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 44,
                height: 5,
                decoration: BoxDecoration(
                  color: Theme.of(context).dividerColor.withValues(alpha: 0.4),
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      context.trPair(
                          'Kartu Pamer Kesehatan & Streak',
                          'Health & Streak Showcase Card'),
                      style: TextStyle(
                        fontFamily: 'Poppins',
                        fontSize: 16.5,
                        fontWeight: FontWeight.w800,
                        color: isDark ? Colors.white : const Color(0xFF0F172A),
                      ),
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.close_rounded),
                  ),
                ],
              ),
              const SizedBox(height: 8),

              // Kartu yang direkam sebagai PNG untuk dipamerkan
              RepaintBoundary(
                key: _captureKey,
                child: _ShowcasePosterCard(
                  activity: ap,
                  streak: streak,
                  isEn: isEn,
                ),
              ),

              const SizedBox(height: 16),
              LayoutBuilder(
                builder: (context, constraints) {
                  final stackVertical = constraints.maxWidth < 290;
                  final shareImageBtn = FilledButton.icon(
                    onPressed:
                        _isSharing ? null : () => _shareAsImage(streak),
                    style: FilledButton.styleFrom(
                      backgroundColor: Color(streak.currentTier.primaryHex),
                      foregroundColor: Colors.white,
                      minimumSize: const Size(0, 44),
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 12),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14)),
                    ),
                    icon: _isSharing
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Icon(Icons.image_outlined, size: 18),
                    label: Text(
                      context.trPair(
                          'Bagikan Kartu Gambar', 'Share Card Image'),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                          fontWeight: FontWeight.w800, fontSize: 12.5),
                    ),
                  );
                  final shareTextBtn = OutlinedButton.icon(
                    onPressed: () => _shareTextOnly(streak),
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(0, 44),
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 12),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14)),
                    ),
                    icon: const Icon(Icons.text_snippet_outlined, size: 17),
                    label: Text(
                      context.trPair('Teks', 'Text'),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                          fontWeight: FontWeight.w700, fontSize: 12.5),
                    ),
                  );

                  if (stackVertical) {
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        shareImageBtn,
                        const SizedBox(height: 8),
                        shareTextBtn,
                      ],
                    );
                  }
                  return Row(
                    children: [
                      Expanded(flex: 3, child: shareImageBtn),
                      const SizedBox(width: 8),
                      Expanded(flex: 2, child: shareTextBtn),
                    ],
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ShowcasePosterCard extends StatelessWidget {
  final ActivityProvider activity;
  final HealthStreakState streak;
  final bool isEn;

  const _ShowcasePosterCard({
    required this.activity,
    required this.streak,
    required this.isEn,
  });

  @override
  Widget build(BuildContext context) {
    final c1 = Color(streak.currentTier.primaryHex);
    final safeName = activity.userName.trim().isEmpty ||
            activity.userName.toLowerCase() == 'user'
        ? (isEn ? 'Healthy Champion' : 'Juara Sehat')
        : activity.userName.trim();
    final dateLabel = DateFormat('d MMM yyyy').format(DateTime.now());
    final highlights = activity.pillarHighlights;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [
            Color(0xFFFFFFFF),
            Color(0xFFF0FDFA),
            Color(0xFFFFF7ED),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: c1.withValues(alpha: 0.42),
          width: 1.5,
        ),
        boxShadow: [
          BoxShadow(
            color: c1.withValues(alpha: 0.10),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header poster bersih (tanpa piala Best: XH)
          Row(
            children: [
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [AppColors.primary, AppColors.accent],
                  ),
                  borderRadius: BorderRadius.circular(AppTokens.radiusSm),
                ),
                child: const Text(
                  'SEHATI-AI',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 11,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 0.8,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  '$safeName • $dateLabel',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),

          // Streak Hero (Maskot Membara + X Hari Beruntun + Health Score Ring)
          LayoutBuilder(
            builder: (context, constraints) {
              final compact = constraints.maxWidth < 290;
              final heroTitle = streak.currentStreak > 0
                  ? (isEn
                      ? '${streak.currentStreak}-Day Streak!'
                      : '${streak.currentStreak} Hari Beruntun!')
                  : (isEn ? 'Start Today!' : 'Mulai Hari Ini!');
              return Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Padding(
                    padding: const EdgeInsets.all(4),
                    child: StreakFlameEmblem(
                      streakDays: streak.currentStreak,
                      size: compact ? 64 : 80,
                      animate: true,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          heroTitle,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontFamily: 'Poppins',
                            fontSize: compact ? 15.5 : 19,
                            fontWeight: FontWeight.w900,
                            color: AppColors.textPrimary,
                            height: 1.15,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          isEn
                              ? 'Next Target: ${streak.nextMilestone.days} days'
                              : 'Target Lanjut: ${streak.nextMilestone.days} hari',
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: AppColors.textMuted,
                            fontSize: 11.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  RingProgress(
                    size: compact ? 54 : 72,
                    strokeWidth: compact ? 5.5 : 7,
                    progress: (streak.healthScore / 100).clamp(0.0, 1.0),
                    color: AppColors.primary,
                    backgroundColor: AppColors.border,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          '${streak.healthScore}',
                          style: TextStyle(
                            color: AppColors.textPrimary,
                            fontSize: compact ? 15 : 20,
                            fontWeight: FontWeight.w900,
                            fontFamily: 'Poppins',
                            height: 1.0,
                          ),
                        ),
                        const Text(
                          '/100',
                          style: TextStyle(
                            color: AppColors.textMuted,
                            fontSize: 9.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              );
            },
          ),
          const SizedBox(height: 12),
          // Indikator Mingguan Mini (7 Titik: S S R K J S M)
          _WeeklyStreakDotsRow(
            qualifiedDates: streak.qualifiedDates,
            isEn: isEn,
          ),
          if (highlights.hasAny) ...[
            const SizedBox(height: 12),
            _PillarStreakHighlightsRow(
              highlights: highlights,
              isEn: isEn,
            ),
          ],
          const SizedBox(height: 14),

          // Rincian Isi Skor & Target Harian (Permukaan Putih Cerah & Bersih)
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AppColors.border),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  isEn
                      ? 'SCORE & ACHIEVEMENT BREAKDOWN (${streak.healthScoreLabel})'
                      : 'RINCIAN ISI SKOR & TARGET (${streak.healthScoreLabel})',
                  style: const TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 10.5,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.5,
                  ),
                ),
                const SizedBox(height: 10),
                for (final p in streak.pillars)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 9),
                    child: Row(
                      children: [
                        Text(p.emoji, style: const TextStyle(fontSize: 15)),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Flexible(
                                    child: Text(
                                      p.title(isEn),
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        color: AppColors.textPrimary,
                                        fontSize: 11.5,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 6),
                                  Flexible(
                                    child: Text(
                                      p.maxScorePoints > 0
                                          ? '${p.currentLabel(isEn)} (+${p.scorePoints}/${p.maxScorePoints})'
                                          : '${p.currentLabel(isEn)} / ${p.targetLabel(isEn)}',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      textAlign: TextAlign.end,
                                      style: TextStyle(
                                        color: p.achievedForStreak
                                            ? AppColors.success
                                            : AppColors.textMuted,
                                        fontSize: 11,
                                        fontWeight: FontWeight.w700,
                                        fontFeatures: const [
                                          FontFeature.tabularFigures(),
                                        ],
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 4),
                              ClipRRect(
                                borderRadius: BorderRadius.circular(4),
                                child: LinearProgressIndicator(
                                  value: p.progress.clamp(0.0, 1.0),
                                  minHeight: 5,
                                  backgroundColor: AppColors.surfaceSecondary,
                                  valueColor: AlwaysStoppedAnimation<Color>(
                                    p.achievedFull
                                        ? AppColors.success
                                        : (p.achievedForStreak
                                            ? c1
                                            : AppColors.energy),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  // Penutup tanpa baris rokok
                  if (streak.pillars.isNotEmpty) const SizedBox(height: 2),
                ],
              ),
            ),
          const SizedBox(height: 12),
          Center(
            child: Text(
              isEn
                  ? 'Consistent daily choices build a healthier life with SEHATI-AI ✨'
                  : 'Konsistensi kecil setiap hari membentuk hidup jauh lebih sehat ✨',
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: AppColors.textMuted,
                fontSize: 10.5,
                fontStyle: FontStyle.italic,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Indikator mingguan mini 7 titik (S S R K J S M) dengan centang hijau di hari tuntas.
class _WeeklyStreakDotsRow extends StatelessWidget {
  final Set<String> qualifiedDates;
  final bool isEn;

  const _WeeklyStreakDotsRow({
    required this.qualifiedDates,
    required this.isEn,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final days = HealthStreakCalculator.buildWeeklyDots(
      now: DateTime.now(),
      qualifiedDates: qualifiedDates,
    );

    return LayoutBuilder(
      builder: (context, constraints) {
        final tight = constraints.maxWidth < 210;
        final dotSize = tight ? 16.0 : 24.0;
        final iconSize = tight ? 10.5 : 14.0;
        final fontSize = tight ? 9.0 : 10.5;

        return Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: days.map((d) {
            final Color bg;
            final Color border;
            final Color letterColor;
            if (d.isCompleted) {
              bg = AppColors.success;
              border = AppColors.success;
              letterColor = isDark ? const Color(0xFF34D399) : AppColors.success;
            } else if (d.isToday) {
              bg = const Color(0xFFFFF7ED);
              border = AppColors.energy;
              letterColor = AppColors.energy;
            } else {
              bg = isDark ? AppColors.darkSurfaceAlt : AppColors.surfaceBg;
              border = isDark ? AppColors.darkBorder : AppColors.border;
              letterColor = isDark ? AppColors.darkTextMuted : AppColors.textMuted;
            }

            return Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                AnimatedContainer(
                  duration: AppTokens.smallAnim,
                  curve: AppTokens.easeState,
                  width: dotSize,
                  height: dotSize,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: bg,
                    border: Border.all(
                      color: border,
                      width: d.isToday && !d.isCompleted ? 1.5 : 1.0,
                    ),
                  ),
                  child: Center(
                    child: d.isCompleted
                        ? Icon(
                            Icons.check_rounded,
                            size: iconSize,
                            color: Colors.white,
                          )
                        : (d.isToday
                            ? Container(
                                width: dotSize * 0.34,
                                height: dotSize * 0.34,
                                decoration: const BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: AppColors.energy,
                                ),
                              )
                            : null),
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  d.label(isEn),
                  style: TextStyle(
                    fontSize: fontSize,
                    fontWeight:
                        d.isCompleted || d.isToday ? FontWeight.w800 : FontWeight.w600,
                    color: letterColor,
                    height: 1.0,
                  ),
                ),
              ],
            );
          }).toList(),
        );
      },
    );
  }
}

/// Highlight pencapaian terbaik per pilar (Hidrasi, Bebas Asap, Tidur Ideal).
class _PillarStreakHighlightsRow extends StatelessWidget {
  final PillarStreakHighlights highlights;
  final bool isEn;

  const _PillarStreakHighlightsRow({
    required this.highlights,
    required this.isEn,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final items = <_HighlightBadgeData>[];

    if (highlights.hydrationStreakDays > 0) {
      items.add(
        _HighlightBadgeData(
          emoji: '💧',
          label: isEn
              ? '${highlights.hydrationStreakDays} Days Well Hydrated'
              : '${highlights.hydrationStreakDays} Hari Cukup Air',
          fg: AppColors.hydration,
          bg: isDark
              ? AppColors.hydration.withValues(alpha: 0.16)
              : AppColors.hydrationTint,
        ),
      );
    }
    if (highlights.idealSleepStreakDays > 0) {
      items.add(
        _HighlightBadgeData(
          emoji: '😴',
          label: isEn
              ? '${highlights.idealSleepStreakDays} Days Ideal Sleep'
              : '${highlights.idealSleepStreakDays} Hari Tidur Cukup',
          fg: AppColors.sleep,
          bg: isDark
              ? AppColors.sleep.withValues(alpha: 0.18)
              : AppColors.sleepTint,
        ),
      );
    }

    if (items.isEmpty) return const SizedBox.shrink();

    return Wrap(
      spacing: 6,
      runSpacing: 6,
      children: items.map((item) {
        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
          decoration: BoxDecoration(
            color: item.bg,
            borderRadius: BorderRadius.circular(AppTokens.radiusPill),
            border: Border.all(
              color: item.fg.withValues(alpha: isDark ? 0.35 : 0.25),
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(item.emoji, style: const TextStyle(fontSize: 11.5)),
              const SizedBox(width: 4),
              Flexible(
                child: Text(
                  item.label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w700,
                    color: isDark ? Colors.white : item.fg,
                  ),
                ),
              ),
            ],
          ),
        );
      }).toList(),
    );
  }
}

class _HighlightBadgeData {
  final String emoji;
  final String label;
  final Color fg;
  final Color bg;

  const _HighlightBadgeData({
    required this.emoji,
    required this.label,
    required this.fg,
    required this.bg,
  });
}
