import 'package:flutter/widgets.dart';

/// Shared espresso, wood and brass palette used throughout the app.
///
/// Every colour used in the UI comes from here, [AppGradients], or
/// [BoardTheme] for the board itself. Widgets never declare their own hex
/// values.
abstract final class AppColors {
  // Brass and caramel accents.
  static const pink = Color(0xFFD98549);
  static const violet = Color(0xFFB17B49);
  static const indigo = Color(0xFFC38A3D);
  static const sky = Color(0xFFD49B52);
  static const cyan = Color(0xFFE3B55B);
  static const lime = Color(0xFFE9BD61);
  static const orange = Color(0xFFE99A3D);

  // Semantic accents (older names kept so every screen follows the palette).
  static const green = Color(0xFF83A46A);
  static const blue = Color(0xFFD29A4E);
  static const red = Color(0xFFE27655);

  /// Warm highlight: selected squares, the "+N" material lead.
  static const gold = Color(0xFFFFD16A);

  /// Board squares of the original Classic theme.
  static const purple = Color(0xFF7550A5);
  static const cream = Color(0xFFE9D8B3);

  // Surfaces.
  /// App background: deep ink.
  static const navy = Color(0xFF241109);
  static const background = Color(0xFF2B160C);

  /// Opaque raised surface (dialogs, sheets).
  static const surfaceSolid = Color(0xFF472817);

  /// Translucent "glass" fill for cards and neutral buttons.
  static const surface = Color(0xFF3A2012);

  /// Slightly stronger glass for pressed/selected states.
  static const surfaceStrong = Color(0xFF59331D);

  /// Neutral (glass) buttons.
  static const deepPurple = Color(0xFF59331D);

  /// Hairline border of glass surfaces.
  static const outline = Color(0xFF79502F);

  static const textPrimary = Color(0xFFFFF1D6);
  static const textSecondary = Color(0xFFD3B99A);
  static const textDisabled = Color(0xFF9B8065);

  /// Dark text on bright fills (lime clock, gold chips).
  static const onBright = Color(0xFF3A1E0E);
}

/// Gradients used for buttons, titles and highlights.
abstract final class AppGradients {
  static const primary = LinearGradient(
    colors: [Color(0xFFC9853D), Color(0xFF8C4E22)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const secondary = LinearGradient(
    colors: [Color(0xFF9B642F), Color(0xFF69401F)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const destructive = LinearGradient(
    colors: [Color(0xFFFF6B6B), Color(0xFFE11D48)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const success = LinearGradient(
    colors: [AppColors.lime, AppColors.green],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  /// Screen titles and the wordmark.
  static const title = LinearGradient(colors: [Color(0xFFFFE6A4), Color(0xFFF2B84F), Color(0xFFD8873D)]);

  /// Warm accent for wins.
  static const sunset = LinearGradient(
    colors: [AppColors.orange, AppColors.pink],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );
}
