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
  static const cardRadius = 22.0;

  /// Buttons are rounded rectangles rather than full pills.
  static const buttonRadius = 18.0;

  /// Content never grows wider than this (keeps tablets looking like the
  /// phone mockups instead of stretching buttons edge to edge).
  static const maxContentWidth = 520.0;

  /// Minimum touch target (Material guideline).
  static const minTouchTarget = 48.0;
}

/// Text styles used by the app. Poppins (bundled, SIL Open Font Licence).
abstract final class AppTextStyles {
  static const fontFamily = 'Poppins';

  /// Large screen titles; [GradientText] paints them in [AppGradients.title].
  static const screenTitle = TextStyle(
    fontFamily: fontFamily,
    fontSize: 30,
    fontWeight: FontWeight.w800,
    color: AppColors.textPrimary,
    letterSpacing: -0.6,
    height: 1.15,
  );

  static const wordmark = TextStyle(
    fontFamily: fontFamily,
    fontSize: 64,
    fontWeight: FontWeight.w800,
    color: AppColors.textPrimary,
    letterSpacing: -1.5,
    height: 1,
  );

  static const sectionLabel = TextStyle(
    fontFamily: fontFamily,
    fontSize: 15,
    fontWeight: FontWeight.w600,
    color: AppColors.textPrimary,
  );

  static const button = TextStyle(
    fontFamily: fontFamily,
    fontSize: 16,
    fontWeight: FontWeight.w600,
    letterSpacing: 0.1,
    color: AppColors.textPrimary,
  );

  static const body = TextStyle(fontFamily: fontFamily, fontSize: 14.5, color: AppColors.textPrimary, height: 1.45);

  static const caption = TextStyle(fontFamily: fontFamily, fontSize: 12.5, color: AppColors.textSecondary, height: 1.4);

  /// Small uppercase label above groups ("SPECIAL RULES").
  static const overline = TextStyle(
    fontFamily: fontFamily,
    fontSize: 11.5,
    fontWeight: FontWeight.w600,
    letterSpacing: 1.6,
    color: AppColors.textSecondary,
  );

  static const status = TextStyle(
    fontFamily: fontFamily,
    fontSize: 14,
    fontWeight: FontWeight.w600,
    color: AppColors.textPrimary,
  );

  static const clock = TextStyle(
    fontFamily: fontFamily,
    fontSize: 19,
    fontWeight: FontWeight.w700,
    fontFeatures: [FontFeature.tabularFigures()],
    color: AppColors.textPrimary,
  );
}

abstract final class AppTheme {
  static ThemeData get dark {
    const scheme = ColorScheme.dark(
      primary: AppColors.pink,
      onPrimary: AppColors.onBright,
      secondary: AppColors.cyan,
      onSecondary: AppColors.onBright,
      tertiary: AppColors.lime,
      error: AppColors.red,
      onError: AppColors.onBright,
      surface: AppColors.surfaceSolid,
      onSurface: AppColors.textPrimary,
      outline: AppColors.outline,
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      fontFamily: AppTextStyles.fontFamily,
      scaffoldBackgroundColor: AppColors.background,
      textTheme: const TextTheme(
        headlineMedium: AppTextStyles.screenTitle,
        titleMedium: AppTextStyles.sectionLabel,
        bodyMedium: AppTextStyles.body,
        bodySmall: AppTextStyles.caption,
        labelLarge: AppTextStyles.button,
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: AppColors.surfaceSolid,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: const BorderSide(color: AppColors.outline),
        ),
        titleTextStyle: AppTextStyles.screenTitle.copyWith(fontSize: 21),
        contentTextStyle: AppTextStyles.body.copyWith(color: AppColors.textSecondary),
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: AppColors.surfaceSolid,
        modalBackgroundColor: AppColors.surfaceSolid,
        showDragHandle: true,
        dragHandleColor: AppColors.outline,
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: AppColors.surfaceSolid,
        contentTextStyle: AppTextStyles.body,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected) ? AppColors.onBright : AppColors.textSecondary,
        ),
        trackColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected) ? AppColors.lime : AppColors.surfaceStrong,
        ),
        trackOutlineColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected) ? AppColors.lime : AppColors.outline,
        ),
      ),
      tooltipTheme: TooltipThemeData(
        decoration: BoxDecoration(color: AppColors.surfaceSolid, borderRadius: BorderRadius.circular(10)),
        textStyle: AppTextStyles.caption.copyWith(color: AppColors.textPrimary),
      ),
      progressIndicatorTheme: const ProgressIndicatorThemeData(color: AppColors.pink),
      pageTransitionsTheme: const PageTransitionsTheme(
        builders: {TargetPlatform.android: FadeForwardsPageTransitionsBuilder()},
      ),
    );
  }

  /// Kept as an alias for callers that still use the light theme name.
  static ThemeData get light => dark;
}
