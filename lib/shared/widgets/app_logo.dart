import 'package:flutter/widgets.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../core/constants/app_assets.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';

/// The application logo.
///
/// Until the final logo is supplied this draws the "CHESS" wordmark from the
/// mockups. To switch to the final logo set [AppAssets.logo]; every screen
/// using [AppLogo] updates automatically.
class AppLogo extends StatelessWidget {
  const AppLogo({super.key, this.height = 64, this.color = AppColors.cyan});

  final double height;

  /// Wordmark colour (cyan on Splash, gold on Home). Ignored for image logos.
  final Color color;

  @override
  Widget build(BuildContext context) {
    final asset = AppAssets.logo;
    final Widget logo;
    if (asset == null) {
      logo = FittedBox(
        fit: BoxFit.scaleDown,
        child: Text(
          'CHESS',
          style: AppTextStyles.wordmark.copyWith(fontSize: height, color: color),
        ),
      );
    } else if (asset.endsWith('.svg')) {
      logo = SvgPicture.asset(asset, height: height);
    } else {
      logo = Image.asset(asset, height: height);
    }
    return Semantics(label: 'Chess', image: true, excludeSemantics: true, child: logo);
  }
}
