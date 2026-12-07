import 'package:flutter/material.dart';
import '../inti/tema/design_tokens.dart';

/// Overlay animasi scan bergaya Beauty Scan (corner brackets, laser line bersinar,
/// dan kapsul HUD status AI) agar seluruh fitur scan tampil konsisten dan modern.
class AiBeautyScanOverlay extends StatelessWidget {
  final bool scanning;
  final Animation<double> scanLineAnimation;
  final Color accentColor;
  final String badgeLabel;
  final String statusText;
  final bool showBrackets;
  final Color? dotColor;

  const AiBeautyScanOverlay({
    super.key,
    required this.scanning,
    required this.scanLineAnimation,
    required this.accentColor,
    required this.badgeLabel,
    required this.statusText,
    this.showBrackets = true,
    this.dotColor,
  });

  @override
  Widget build(BuildContext context) {
    final effectiveDot = dotColor ?? accentColor;

    return Stack(
      fit: StackFit.expand,
      children: [
        if (showBrackets)
          Positioned.fill(
            child: CustomPaint(
              painter: ScanBracketsPainter(
                color: scanning ? accentColor : AppColors.border,
              ),
            ),
          ),
        if (scanning)
          Positioned.fill(
            child: AnimatedBuilder(
              animation: scanLineAnimation,
              builder: (context, child) => Align(
                alignment: Alignment(0, -0.9 + 1.8 * scanLineAnimation.value),
                child: Container(
                  height: 2.5,
                  margin: const EdgeInsets.symmetric(horizontal: 16),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        Colors.transparent,
                        accentColor,
                        Colors.transparent,
                      ],
                    ),
                    borderRadius: BorderRadius.circular(2),
                    boxShadow: [
                      BoxShadow(
                        color: accentColor.withValues(alpha: 0.85),
                        blurRadius: 8,
                        spreadRadius: 2,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        if (scanning)
          Positioned(
            top: 16,
            left: 16,
            right: 16,
            child: Center(
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                decoration: BoxDecoration(
                  color: const Color(0xFF0F172A).withValues(alpha: 0.92),
                  borderRadius: BorderRadius.circular(24),
                  border:
                      Border.all(color: Colors.white.withValues(alpha: 0.12)),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.35),
                      blurRadius: 12,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 28,
                      height: 28,
                      decoration: BoxDecoration(
                        color: accentColor.withValues(alpha: 0.18),
                        shape: BoxShape.circle,
                      ),
                      child: Center(
                        child: SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(
                            color: accentColor,
                            strokeWidth: 2,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Flexible(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.circle, size: 6, color: effectiveDot),
                              const SizedBox(width: 6),
                              Flexible(
                                child: Text(
                                  badgeLabel,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    color: effectiveDot,
                                    fontSize: 10,
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: 0.8,
                                    fontFamily: 'Poppins',
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 2),
                          Text(
                            statusText,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              fontFamily: 'Poppins',
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
      ],
    );
  }
}

/// Retikel target berdenyut bergaya Beauty Scan untuk area preview kamera/foto.
class AiPulseReticle extends StatelessWidget {
  final Animation<double> pulseAnimation;
  final bool scanning;
  final Color accentColor;
  final IconData icon;
  final double width;
  final double height;
  final double borderRadius;

  const AiPulseReticle({
    super.key,
    required this.pulseAnimation,
    required this.scanning,
    required this.accentColor,
    required this.icon,
    this.width = 210,
    this.height = 210,
    this.borderRadius = 105,
  });

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: pulseAnimation,
      builder: (context, child) => Transform.scale(
        scale: pulseAnimation.value,
        child: Container(
          width: width,
          height: height,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(borderRadius),
            border: Border.all(
              color: scanning
                  ? accentColor
                  : accentColor.withValues(alpha: 0.35),
              width: 2,
            ),
            gradient: RadialGradient(
              colors: [
                accentColor.withValues(alpha: 0.14),
                Colors.transparent,
              ],
            ),
          ),
          child: Center(
            child: Icon(
              icon,
              size: 72,
              color: accentColor.withValues(alpha: scanning ? 0.85 : 0.45),
            ),
          ),
        ),
      ),
    );
  }
}

/// Painter sudut bidikan (corner brackets) konsisten dengan Beauty Scan.
class ScanBracketsPainter extends CustomPainter {
  final Color color;
  const ScanBracketsPainter({required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 3
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;
    const len = 28.0;
    const pad = 20.0;
    canvas.drawPath(
      Path()
        ..moveTo(pad, pad + len)
        ..lineTo(pad, pad)
        ..lineTo(pad + len, pad),
      paint,
    );
    canvas.drawPath(
      Path()
        ..moveTo(size.width - pad - len, pad)
        ..lineTo(size.width - pad, pad)
        ..lineTo(size.width - pad, pad + len),
      paint,
    );
    canvas.drawPath(
      Path()
        ..moveTo(pad, size.height - pad - len)
        ..lineTo(pad, size.height - pad)
        ..lineTo(pad + len, size.height - pad),
      paint,
    );
    canvas.drawPath(
      Path()
        ..moveTo(size.width - pad - len, size.height - pad)
        ..lineTo(size.width - pad, size.height - pad)
        ..lineTo(size.width - pad, size.height - pad - len),
      paint,
    );
  }

  @override
  bool shouldRepaint(ScanBracketsPainter old) => old.color != color;
}
