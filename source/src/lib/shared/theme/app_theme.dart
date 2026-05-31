import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'design_tokens.dart';
import 'till365_text_style.dart';

class AppTheme {
  /// 应用主主题（深色，对齐 docs/ds.json / FD）
  ///
  /// Web + 中文需 CJK；正文统一 [Till365TextStyle.sans]（Web 走 CSS 字体，见 web/index.html）。
  static ThemeData dark() {
    final scheme = ColorScheme.fromSeed(
      seedColor: DsColors.accentBlue,
      brightness: Brightness.dark,
    ).copyWith(
      primary: DsColors.accentBlue,
      onPrimary: Colors.white,
      primaryContainer: const Color(0xFF3D2F7A),
      onPrimaryContainer: DsColors.textPrimary,
      secondary: DsColors.accentPurple,
      onSecondary: Colors.white,
      tertiary: DsColors.accentPink,
      onTertiary: DsColors.bgPrimary,
      surface: DsColors.bgPrimary,
      onSurface: DsColors.textPrimary,
      onSurfaceVariant: DsColors.textSecondary,
      outline: DsColors.borderDefault,
      outlineVariant: DsColors.borderDefault,
      surfaceContainerHighest: DsColors.bgCard,
      surfaceContainerHigh: DsColors.bgHover,
      surfaceContainer: DsColors.bgCard,
      surfaceContainerLow: DsColors.bgHover,
      surfaceContainerLowest: DsColors.bgPrimary,
      inverseSurface: DsColors.textPrimary,
      onInverseSurface: DsColors.bgPrimary,
    );

    const divider = DsColors.borderDefault;

    TextStyle popStyle(
      double size,
      double height,
      Color color, [
      FontWeight weight = FontWeight.w400,
    ]) =>
        Till365TextStyle.sans(
          fontSize: size,
          height: height,
          color: color,
          fontWeight: weight,
        );

    final textTheme = TextTheme(
      displayLarge: popStyle(
        DsTypography.hero,
        DsTypography.lineHeightHero,
        DsColors.textPrimary,
      ),
      displayMedium: popStyle(
        DsTypography.h1,
        DsTypography.lineHeightHeading,
        DsColors.textPrimary,
      ),
      displaySmall: popStyle(
        DsTypography.h2,
        DsTypography.lineHeightHeading,
        DsColors.textPrimary,
      ),
      headlineLarge: popStyle(
        28,
        1.25,
        DsColors.textPrimary,
        FontWeight.w600,
      ),
      headlineMedium: popStyle(
        DsTypography.h3,
        DsTypography.lineHeightHeading,
        DsColors.textPrimary,
        FontWeight.w600,
      ),
      headlineSmall: popStyle(
        22,
        1.27,
        DsColors.textPrimary,
        FontWeight.w600,
      ),
      titleLarge: popStyle(
        22,
        1.27,
        DsColors.textPrimary,
        FontWeight.w600,
      ),
      titleMedium: popStyle(
        DsTypography.bodyLg,
        DsTypography.lineHeightBody,
        DsColors.textPrimary,
        FontWeight.w600,
      ),
      titleSmall: popStyle(
        DsTypography.body,
        DsTypography.lineHeightBody,
        DsColors.textPrimary,
        FontWeight.w500,
      ),
      bodyLarge: popStyle(
        DsTypography.bodyLg,
        DsTypography.lineHeightBody,
        DsColors.textPrimary,
      ),
      bodyMedium: popStyle(
        DsTypography.body,
        DsTypography.lineHeightBody,
        DsColors.textPrimary,
      ),
      bodySmall: popStyle(
        DsTypography.sm,
        DsTypography.lineHeightTight,
        DsColors.textSecondary,
      ),
      labelLarge: popStyle(
        DsTypography.sm,
        DsTypography.lineHeightTight,
        DsColors.textPrimary,
        FontWeight.w600,
      ),
      labelMedium: popStyle(
        13,
        DsTypography.lineHeightTight,
        DsColors.textSecondary,
        FontWeight.w500,
      ),
      labelSmall: popStyle(
        DsTypography.caption,
        DsTypography.lineHeightTight,
        DsColors.textMuted,
        FontWeight.w500,
      ),
    );

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      colorScheme: scheme,
      materialTapTargetSize: MaterialTapTargetSize.padded,
      visualDensity: VisualDensity.standard,
      splashFactory: InkRipple.splashFactory,
      scaffoldBackgroundColor: DsColors.bgPrimary,
      dividerColor: divider,
      dividerTheme: const DividerThemeData(color: divider, thickness: 1),
      appBarTheme: AppBarTheme(
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: true,
        backgroundColor: DsColors.bgPrimary,
        foregroundColor: DsColors.textPrimary,
        titleTextStyle: Till365TextStyle.sans(
          color: DsColors.textPrimary,
          fontSize: DsTypography.bodyLg,
          fontWeight: FontWeight.w600,
          height: DsTypography.lineHeightHeading,
        ),
        surfaceTintColor: Colors.transparent,
        systemOverlayStyle: SystemUiOverlayStyle.light.copyWith(
          statusBarColor: Colors.transparent,
          statusBarIconBrightness: Brightness.light,
          systemNavigationBarColor: DsColors.bgPrimary,
          systemNavigationBarIconBrightness: Brightness.light,
        ),
      ),
      cardTheme: CardThemeData(
        elevation: 0,
        color: DsColors.bgCard,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(DsRadius.xl),
          side: const BorderSide(color: DsColors.borderDefault),
        ),
      ),
      bottomNavigationBarTheme: BottomNavigationBarThemeData(
        backgroundColor: DsColors.bgPrimary,
        selectedItemColor: DsColors.accentBlue,
        unselectedItemColor: DsColors.textMuted,
        type: BottomNavigationBarType.fixed,
        elevation: 0,
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: DsColors.bgPrimary,
        indicatorColor: DsColors.bgHover,
        surfaceTintColor: Colors.transparent,
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return Till365TextStyle.sans(
              fontSize: DsTypography.sm,
              fontWeight: FontWeight.w600,
              color: DsColors.accentBlue,
            );
          }
          return Till365TextStyle.sans(
            fontSize: DsTypography.sm,
            color: DsColors.textMuted,
          );
        }),
        iconTheme: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return const IconThemeData(color: DsColors.accentBlue);
          }
          return const IconThemeData(color: DsColors.textMuted);
        }),
      ),
      listTileTheme: ListTileThemeData(
        iconColor: DsColors.textSecondary,
        textColor: DsColors.textPrimary,
        titleTextStyle: Till365TextStyle.sans(
          color: DsColors.textPrimary,
          fontSize: DsTypography.body,
          height: DsTypography.lineHeightBody,
          fontWeight: FontWeight.w500,
        ),
        subtitleTextStyle: Till365TextStyle.sans(
          color: DsColors.textSecondary,
          fontSize: DsTypography.sm,
          height: DsTypography.lineHeightTight,
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: DsColors.bgCard,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(DsRadius.md),
          borderSide: const BorderSide(color: DsColors.borderDefault),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(DsRadius.md),
          borderSide: const BorderSide(color: DsColors.borderDefault),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(DsRadius.md),
          borderSide: const BorderSide(color: DsColors.accentBlue, width: 2),
        ),
        labelStyle: Till365TextStyle.sans(
          color: DsColors.textSecondary,
          fontSize: DsTypography.sm,
          height: DsTypography.lineHeightTight,
        ),
        hintStyle: Till365TextStyle.sans(
          color: DsColors.textMuted,
          fontSize: DsTypography.sm,
          height: DsTypography.lineHeightTight,
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          foregroundColor: Colors.white,
          backgroundColor: DsColors.accentBlue,
          textStyle: Till365TextStyle.sans(
            fontSize: DsTypography.body,
            fontWeight: FontWeight.w600,
            height: DsTypography.lineHeightTight,
          ),
          padding: const EdgeInsets.symmetric(
            horizontal: DsSpacing.lg,
            vertical: DsSpacing.sm,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(DsRadius.md),
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(foregroundColor: DsColors.accentBlue),
      ),
      tooltipTheme: TooltipThemeData(
        decoration: BoxDecoration(
          color: DsColors.bgHover,
          borderRadius: BorderRadius.circular(DsRadius.md),
          border: Border.all(color: DsColors.borderDefault),
        ),
        textStyle: Till365TextStyle.sans(
          color: DsColors.textPrimary,
          fontSize: DsTypography.sm,
          height: DsTypography.lineHeightTight,
        ),
        padding: const EdgeInsets.symmetric(
          horizontal: DsSpacing.md,
          vertical: DsSpacing.sm,
        ),
        waitDuration: const Duration(milliseconds: 500),
        showDuration: const Duration(seconds: 2),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: DsColors.bgHover,
        contentTextStyle: Till365TextStyle.sans(
          color: DsColors.textPrimary,
          fontSize: DsTypography.body,
          height: DsTypography.lineHeightBody,
        ),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(DsRadius.md),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: DsColors.bgCard,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(DsRadius.lg),
        ),
      ),
      textTheme: textTheme,
    );
  }

  /// 兼容旧调用，与 [dark] 相同。
  static ThemeData light() => dark();
}
