import 'dart:math';

import 'package:flutter/widgets.dart';

import '../../core/theme/app_colors.dart';

/// Small gold "star" dots over the navy Scaffold background, as in every PDF mockup.
///
/// Dots are generated from a fixed seed so they never jump between rebuilds,
/// and are positioned relative to the size so they adapt to any screen.
class StarryBackground extends StatelessWidget {
  const StarryBackground({super.key, required this.child, this.seed = 7});

  final Widget child;
  final int seed;

  @override
  Widget build(BuildContext context) {
    // No background colour here: the Scaffold below paints the navy, and an
    // extra coloured box would hide ink ripples of list tiles and switches.
    return CustomPaint(
      painter: _StarPainter(seed),
      isComplex: false,
      willChange: false,
      child: child,
    );
  }
}

class _StarPainter extends CustomPainter {
  _StarPainter(this.seed);

  final int seed;

  @override
  void paint(Canvas canvas, Size size) {
    final random = Random(seed);
    final paint = Paint();
    // Density scales with area so tablets don't look empty.
    final count = (size.width * size.height / 14000).clamp(12, 60).round();
    for (var i = 0; i < count; i++) {
      final big = random.nextDouble() < 0.25;
      paint.color = AppColors.gold.withValues(alpha: 0.35 + random.nextDouble() * 0.5);
      canvas.drawCircle(
        Offset(random.nextDouble() * size.width, random.nextDouble() * size.height),
        big ? 2.6 : 1.3,
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(_StarPainter old) => old.seed != seed;
}
