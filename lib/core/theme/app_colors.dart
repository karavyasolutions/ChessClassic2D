import 'package:flutter/widgets.dart';

/// The app palette, taken from the design mockups in Chess_Game_Plan.pdf.
///
/// Every colour used in the UI comes from here (or from [BoardTheme] for the
/// board itself). Widgets never declare their own hex values.
abstract final class AppColors {
  // Brand palette.
  static const navy = Color(0xFF151137);
  static const purple = Color(0xFF7550A5);
  static const cream = Color(0xFFE9D8B3);
  static const green = Color(0xFF27BB79);
  static const blue = Color(0xFF2695F0);
  static const red = Color(0xFFEF4059);
  static const gold = Color(0xFFFFD34E);

  /// Cyan "CHESS" wordmark on the splash screen.
  static const cyan = Color(0xFF2BD9E6);

  // Derived surfaces.
  static const background = navy;

  /// Darker purple used for neutral buttons (Saved Games, Back, Undo…).
  static const deepPurple = Color(0xFF4A2F8C);

  /// Card / list-tile surface on the navy background.
  static const surface = Color(0xFF2A2463);

  /// Outline of cards and the phone-frame accent in the mockups.
  static const outline = Color(0xFF8A7FC6);

  static const textPrimary = Color(0xFFFFFFFF);
  static const textSecondary = Color(0xFFB9B3DE);
  static const textDisabled = Color(0xFF6F6A99);
}
