import 'package:flutter/widgets.dart';

import '../../core/theme/app_colors.dart';

/// Text filled with a gradient (screen titles, the wordmark).
class GradientText extends StatelessWidget {
  const GradientText(
    this.text, {
    super.key,
    required this.style,
    this.gradient = AppGradients.title,
    this.textAlign = TextAlign.center,
  });

  final String text;
  final TextStyle style;
  final Gradient gradient;
  final TextAlign textAlign;

  @override
  Widget build(BuildContext context) {
    return ShaderMask(
      blendMode: BlendMode.srcIn,
      shaderCallback: (bounds) => gradient.createShader(Offset.zero & bounds.size),
      child: Text(text, textAlign: textAlign, style: style.copyWith(color: const Color(0xFFFFFFFF))),
    );
  }
}
