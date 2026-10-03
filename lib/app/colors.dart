import 'package:flutter/material.dart';

/// Design tokens from design.md Section 2
class AppColors {
  AppColors._();

  // Light Palette
  static const Color lightBackground = Color(0xFFFFFFFF);
  static const Color lightSurface = Color(0xFFF3F4F6);
  static const Color lightReceivedBubble = Color(0xFFF0F1F4);
  static const Color lightSentBubble = Color(0xFF4F6EF0);
  static const Color lightSentBubbleText = Color(0xFFFFFFFF);
  static const Color lightTextPrimary = Color(0xFF111318);
  static const Color lightTextSecondary = Color(0xFF8A8F9A);
  static const Color lightDivider = Color(0xFFECEDF0);
  static const Color lightAccent = Color(0xFF4F6EF0);
  static const Color lightDanger = Color(0xFFE5484D);

  // Dark Palette
  static const Color darkBackground = Color(0xFF0F1115);
  static const Color darkSurface = Color(0xFF1A1D24);
  static const Color darkReceivedBubble = Color(0xFF232730);
  static const Color darkSentBubble = Color(0xFF5B78F5);
  static const Color darkSentBubbleText = Color(0xFFFFFFFF);
  static const Color darkTextPrimary = Color(0xFFF2F3F5);
  static const Color darkTextSecondary = Color(0xFF9AA0AB);
  static const Color darkDivider = Color(0xFF262A33);
  static const Color darkAccent = Color(0xFF5B78F5);
  static const Color darkDanger = Color(0xFFF0666B);

  // Shared
  static const Color onlineDot = Color(0xFF4CD964);
  static const Color danger = Color(0xFFE5484D);
}
