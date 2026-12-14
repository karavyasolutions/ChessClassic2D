import 'package:flutter/widgets.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../core/constants/app_assets.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import 'gradient_text.dart';

/// The application logo.
///
/// Until the final logo is supplied this draws the Chess Classic 2D wordmark. To switch to the final logo set [AppAssets.logo]; every screen
/// using [AppLogo] updates automatically.
class AppLogo extends StatelessWidget {
  const AppLogo({super.key, this.height = 64, this.color = AppColors.cyan, this.useAsset = true});

  final double height;

  /// Unused since the redesign (the wordmark is a gradient); kept so callers
  /// don't change when the final logo arrives.
  final Color color;
  final bool useAsset;

  @override
  Widget build(BuildContext context) {
    final asset = useAsset ? AppAssets.logo : null;
    final Widget logo;
    if (asset == null) {
      logo = FittedBox(
        fit: BoxFit.scaleDown,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            GradientText('Chess', style: AppTextStyles.wordmark.copyWith(fontSize: height * 0.82)),
            Text(
              'CLASSIC 2D',
              style: AppTextStyles.overline.copyWith(
                color: AppColors.gold,
                fontSize: height * 0.2,
                letterSpacing: height * 0.055,
                fontWeight: FontWeight.w700,
                height: 1,
              ),
            ),
          ],
        ),
      );
    } else if (asset.endsWith('.svg')) {
      logo = SvgPicture.asset(asset, height: height);
    } else {
      logo = Image.asset(asset, height: height, fit: BoxFit.contain, excludeFromSemantics: true);
    }
    return Semantics(label: 'Chess Classic 2D', image: true, excludeSemantics: true, child: logo);
  }
}
