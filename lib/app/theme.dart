import 'package:flutter/material.dart';
import 'colors.dart';

class AppTypography {
  AppTypography._();

  static const String fontHeading = 'Plus Jakarta Sans';
  static const String fontBody = 'Nunito';

  static TextStyle screenTitle(Color color) => TextStyle(
        fontFamily: fontHeading,
        fontSize: 18,
        fontWeight: FontWeight.w700,
        color: color,
      );

  static TextStyle rowName(Color color) => TextStyle(
        fontFamily: fontHeading,
        fontSize: 15,
        fontWeight: FontWeight.w600,
        color: color,
      );

  static TextStyle tabLabel(Color color) => TextStyle(
        fontFamily: fontHeading,
        fontSize: 11,
        fontWeight: FontWeight.w600,
        color: color,
      );

  static TextStyle pinCode(Color color) => TextStyle(
        fontFamily: fontHeading,
        fontSize: 36,
        fontWeight: FontWeight.w800,
        letterSpacing: 8,
        color: color,
      );

  static TextStyle messageText(Color color) => TextStyle(
        fontFamily: fontBody,
        fontSize: 15,
        fontWeight: FontWeight.w400,
        height: 1.35,
        color: color,
      );

  static TextStyle rowPreview(Color color) => TextStyle(
        fontFamily: fontBody,
        fontSize: 14,
        fontWeight: FontWeight.w400,
        color: color,
      );

  static TextStyle timestamp(Color color) => TextStyle(
        fontFamily: fontBody,
        fontSize: 12,
        fontWeight: FontWeight.w400,
        color: color,
      );
}

class AppTheme {
  AppTheme._();

  static ThemeData light() {
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      scaffoldBackgroundColor: AppColors.lightBackground,
      colorScheme: const ColorScheme.light(
        primary: AppColors.lightAccent,
        surface: AppColors.lightSurface,
        onSurface: AppColors.lightTextPrimary,
        error: AppColors.lightDanger,
      ),
      dividerColor: AppColors.lightDivider,
      fontFamily: AppTypography.fontBody,
      appBarTheme: const AppBarTheme(
        backgroundColor: AppColors.lightBackground,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        centerTitle: false,
        iconTheme: IconThemeData(color: AppColors.lightTextPrimary),
        titleTextStyle: TextStyle(
          fontFamily: AppTypography.fontHeading,
          fontSize: 18,
          fontWeight: FontWeight.w700,
          color: AppColors.lightTextPrimary,
        ),
      ),
    );
  }

  static ThemeData dark() {
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      scaffoldBackgroundColor: AppColors.darkBackground,
      colorScheme: const ColorScheme.dark(
        primary: AppColors.darkAccent,
        surface: AppColors.darkSurface,
        onSurface: AppColors.darkTextPrimary,
        error: AppColors.darkDanger,
      ),
      dividerColor: AppColors.darkDivider,
      fontFamily: AppTypography.fontBody,
      appBarTheme: const AppBarTheme(
        backgroundColor: AppColors.darkBackground,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        centerTitle: false,
        iconTheme: IconThemeData(color: AppColors.darkTextPrimary),
        titleTextStyle: TextStyle(
          fontFamily: AppTypography.fontHeading,
          fontSize: 18,
          fontWeight: FontWeight.w700,
          color: AppColors.darkTextPrimary,
        ),
      ),
    );
  }
}
