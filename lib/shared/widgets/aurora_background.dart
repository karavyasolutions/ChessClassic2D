import 'package:flutter/widgets.dart';

import '../../core/theme/app_colors.dart';

/// The app background: deep ink with large, soft glows of neon colour in
/// the corners ("aurora"). Painted once on its own layer.
///
/// [variant] shifts the glows so neighbouring screens don't look identical.
class AuroraBackground extends StatelessWidget {
  const AuroraBackground({super.key, required this.child, this.variant = 0});

  final Widget child;
  final int variant;

  @override
  Widget build(BuildContext context) {
    // No solid colour here: the Scaffold below paints the ink, and an extra
    // coloured box would hide ink ripples of list tiles and switches.
    return Stack(
      fit: StackFit.passthrough,
      children: [
        Positioned.fill(
          child: IgnorePointer(
            child: RepaintBoundary(
              child: CustomPaint(painter: _AuroraPainter(variant), isComplex: true, willChange: false),
            ),
          ),
        ),
        child,
      ],
    );
  }
}

class _AuroraPainter extends CustomPainter {
  _AuroraPainter(this.variant);

  final int variant;

  static const _glows = [
    // (x, y as fractions of the screen, radius as fraction of width, colour, alpha)
    [(-0.15, -0.05, 0.95, AppColors.violet, 0.55), (1.1, 0.30, 0.85, AppColors.pink, 0.34), (0.2, 1.05, 0.9, AppColors.cyan, 0.26)],
    [(1.1, -0.05, 0.95, AppColors.pink, 0.42), (-0.2, 0.45, 0.8, AppColors.violet, 0.45), (0.9, 1.05, 0.9, AppColors.cyan, 0.24)],
  ];

  @override
  void paint(Canvas canvas, Size size) {
    for (final (x, y, r, color, alpha) in _glows[variant % _glows.length]) {
      final center = Offset(x * size.width, y * size.height);
      final radius = r * size.width;
      final paint = Paint()
        ..shader = RadialGradient(
          colors: [color.withValues(alpha: alpha), color.withValues(alpha: 0)],
        ).createShader(Rect.fromCircle(center: center, radius: radius));
      canvas.drawCircle(center, radius, paint);
    }
  }

  @override
  bool shouldRepaint(_AuroraPainter old) => old.variant != variant;
}
