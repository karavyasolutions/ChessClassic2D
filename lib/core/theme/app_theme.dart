import 'package:material_ui/material_ui.dart';

import 'app_colors.dart';

/// Spacing and radius scale shared by all screens.
abstract final class AppSpacing {
  static const xs = 4.0;
  static const sm = 8.0;
  static const md = 16.0;
  static const lg = 24.0;
  static const xl = 32.0;

  static const pillRadius = 999.0;
  static const cardRadius = 16.0;

  /// Content never grows wider than this (keeps tablets looking like the
  /// phone mockups instead of stretching buttons edge to edge).
  static const maxContentWidth = 520.0;

  /// Minimum touch target (Material guideline).
  static const minTouchTarget = 48.0;
}

/// Text styles used by the app. Kept small on purpose.
abstract final class AppTextStyles {
  static const screenTitle = TextStyle(
    fontSize: 28,
    fontWeight: FontWeight.w800,
    color: AppColors.gold,
    letterSpacing: 0.5,
  );

  static const wordmark = TextStyle(
    fontSize: 64,
    fontWeight: FontWeight.w800,
    color: AppColors.cyan,
    letterSpacing: 1.5,
    height: 1,
  );

  static const sectionLabel = TextStyle(
    fontSize: 16,
    fontWeight: FontWeight.w700,
    color: AppColors.textPrimary,
  );

  static const button = TextStyle(
    fontSize: 15,
    fontWeight: FontWeight.w800,
    letterSpacing: 0.8,
    color: AppColors.textPrimary,
  );

  static const body = TextStyle(fontSize: 15, color: AppColors.textPrimary, height: 1.35);

  static const caption = TextStyle(fontSize: 13, color: AppColors.textSecondary);

  static const status = TextStyle(
    fontSize: 15,
    fontWeight: FontWeight.w800,
    color: AppColors.gold,
  );

  static const clock = TextStyle(
    fontSize: 20,
    fontWeight: FontWeight.w800,
    fontFeatures: [FontFeature.tabularFigures()],
    color: AppColors.textPrimary,
  );
}

abstract final class AppTheme {
  static ThemeData get dark {
    const scheme = ColorScheme.dark(
      primary: AppColors.green,
      onPrimary: AppColors.textPrimary,
      secondary: AppColors.blue,
      onSecondary: AppColors.textPrimary,
      tertiary: AppColors.gold,
      error: AppColors.red,
      onError: AppColors.textPrimary,
      surface: AppColors.surface,
      onSurface: AppColors.textPrimary,
      outline: AppColors.outline,
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: AppColors.background,
      textTheme: const TextTheme(
        headlineMedium: AppTextStyles.screenTitle,
        titleMedium: AppTextStyles.sectionLabel,
        bodyMedium: AppTextStyles.body,
        bodySmall: AppTextStyles.caption,
        labelLarge: AppTextStyles.button,
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: AppColors.navy,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppSpacing.cardRadius),
          side: const BorderSide(color: AppColors.outline, width: 2),
        ),
        titleTextStyle: AppTextStyles.screenTitle.copyWith(fontSize: 22),
        contentTextStyle: AppTextStyles.body,
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: AppColors.navy,
        modalBackgroundColor: AppColors.navy,
        showDragHandle: true,
        dragHandleColor: AppColors.outline,
      ),
      snackBarTheme: const SnackBarThemeData(
        backgroundColor: AppColors.surface,
        contentTextStyle: AppTextStyles.body,
        behavior: SnackBarBehavior.floating,
      ),
      switchTheme: SwitchThemeData(
        thumbColor: const WidgetStatePropertyAll(AppColors.textPrimary),
        trackColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected) ? AppColors.green : AppColors.surface,
        ),
        trackOutlineColor: const WidgetStatePropertyAll(AppColors.outline),
      ),
      progressIndicatorTheme: const ProgressIndicatorThemeData(color: AppColors.gold),
      pageTransitionsTheme: const PageTransitionsTheme(
        builders: {TargetPlatform.android: FadeForwardsPageTransitionsBuilder()},
      ),
    );
  }
}
