import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_theme.dart';
import 'aurora_background.dart';
import 'gradient_text.dart';

/// Standard page frame: starry background, safe area, centred column with a
/// maximum width (so tablets keep phone-like proportions), optional gradient title.
///
/// When [scrollable] is true the content scrolls on very small screens instead
/// of overflowing.
class AppScreen extends StatelessWidget {
  const AppScreen({
    super.key,
    required this.child,
    this.title,
    this.scrollable = true,
    this.centerVertically = false,
    this.padding = const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
  });

  final String? title;
  final Widget child;
  final bool scrollable;

  /// Centre the content in the available height (Home on tall screens)
  /// instead of starting at the top.
  final bool centerVertically;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) {
    final content = Column(
      mainAxisAlignment: centerVertically ? MainAxisAlignment.center : MainAxisAlignment.start,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (title != null)
          Padding(
            padding: const EdgeInsets.only(top: AppSpacing.lg, bottom: AppSpacing.md),
            child: Semantics(
              header: true,
              child: GradientText(title!, style: AppTextStyles.screenTitle),
            ),
          ),
        if (scrollable) child else Expanded(child: child),
      ],
    );

    return Scaffold(
      body: AuroraBackground(
        child: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: AppSpacing.maxContentWidth),
              child: Padding(
                padding: padding,
                child: scrollable
                    ? LayoutBuilder(
                        builder: (context, constraints) => SingleChildScrollView(
                          child: ConstrainedBox(
                            constraints: BoxConstraints(minHeight: constraints.maxHeight),
                            child: content,
                          ),
                        ),
                      )
                    : content,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
