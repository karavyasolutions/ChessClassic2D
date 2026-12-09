import 'package:flutter/widgets.dart';

/// The app palette: "Neon Pop" (2026-12-09 redesign, replacing the retro
/// navy/gold look of the original mockups at the owner's request).
///
/// Every colour used in the UI comes from here, [AppGradients], or
/// [BoardTheme] for the board itself. Widgets never declare their own hex
/// values.
abstract final class AppColors {
  // Neon accents.
  static const pink = Color(0xFFFF4FA3);
  static const violet = Color(0xFF8B5CF6);
  static const indigo = Color(0xFF6366F1);
  static const sky = Color(0xFF0EA5E9);
  static const cyan = Color(0xFF22D3EE);
  static const lime = Color(0xFFB5F23D);
  static const orange = Color(0xFFFF9F43);

  // Semantic accents (older names kept so every screen follows the palette).
  static const green = Color(0xFF2EE59D);
  static const blue = Color(0xFF4F7CFF);
  static const red = Color(0xFFFF4D6D);

  /// Warm highlight: selected squares, the "+N" material lead.
  static const gold = Color(0xFFFFCF4D);

  /// Board squares of the original Classic theme.
  static const purple = Color(0xFF7550A5);
  static const cream = Color(0xFFE9D8B3);

  // Surfaces.
  /// App background: deep ink.
  static const navy = Color(0xFF0C0A1D);
  static const background = navy;

  /// Opaque raised surface (dialogs, sheets).
  static const surfaceSolid = Color(0xFF1A1633);

  /// Translucent "glass" fill for cards and neutral buttons.
  static const surface = Color(0x1AFFFFFF);

  /// Slightly stronger glass for pressed/selected states.
  static const surfaceStrong = Color(0x2EFFFFFF);

  /// Neutral (glass) buttons.
  static const deepPurple = Color(0x24FFFFFF);

  /// Hairline border of glass surfaces.
  static const outline = Color(0x29FFFFFF);

  static const textPrimary = Color(0xFFFFFFFF);
  static const textSecondary = Color(0xFFB4AED6);
  static const textDisabled = Color(0xFF6B6690);

  /// Dark text on bright fills (lime clock, gold chips).
  static const onBright = Color(0xFF14102B);
}

/// Gradients used for buttons, titles and highlights.
abstract final class AppGradients {
  static const primary = LinearGradient(
    colors: [AppColors.pink, AppColors.violet],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const secondary = LinearGradient(
    colors: [AppColors.sky, AppColors.indigo],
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
  static const title = LinearGradient(colors: [AppColors.pink, AppColors.violet, AppColors.cyan]);

  /// Warm accent for wins.
  static const sunset = LinearGradient(
    colors: [AppColors.orange, AppColors.pink],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );
}
