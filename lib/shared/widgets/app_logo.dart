import 'package:flutter/widgets.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../core/constants/app_assets.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import 'gradient_text.dart';

/// The application logo.
///
/// Until the final logo is supplied this draws a gradient "Chess" wordmark. To switch to the final logo set [AppAssets.logo]; every screen
/// using [AppLogo] updates automatically.
class AppLogo extends StatelessWidget {
  const AppLogo({super.key, this.height = 64, this.color = AppColors.cyan});

  final double height;

  /// Unused since the redesign (the wordmark is a gradient); kept so callers
  /// don't change when the final logo arrives.
  final Color color;

  @override
  Widget build(BuildContext context) {
    final asset = AppAssets.logo;
    final Widget logo;
    if (asset == null) {
      logo = FittedBox(
        fit: BoxFit.scaleDown,
        child: GradientText('Chess', style: AppTextStyles.wordmark.copyWith(fontSize: height)),
      );
    } else if (asset.endsWith('.svg')) {
      logo = SvgPicture.asset(asset, height: height);
    } else {
      logo = Image.asset(asset, height: height);
    }
    return Semantics(label: 'Chess', image: true, excludeSemantics: true, child: logo);
  }
}
