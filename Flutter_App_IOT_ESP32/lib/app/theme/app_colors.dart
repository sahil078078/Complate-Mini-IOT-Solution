import 'package:flutter/material.dart';

/// Brand and semantic color tokens for NEXHOME.
abstract final class AppColors {
  // Dark theme palette (default)
  static const Color primaryBackground = Color(0xFF0B1220);
  static const Color cardBackground = Color(0xFF142238);
  static const Color secondaryCard = Color(0xFF1E293B);
  static const Color primaryBlue = Color(0xFF3B82F6);
  static const Color accentCyan = Color(0xFF22D3EE);
  static const Color successGreen = Color(0xFF22C55E);
  static const Color warningOrange = Color(0xFFF59E0B);
  static const Color errorRed = Color(0xFFEF4444);
  static const Color primaryText = Color(0xFFF8FAFC);
  static const Color secondaryText = Color(0xFF94A3B8);
  static const Color darkBorder = Color(0xFF26354D);

  // Light theme palette
  static const Color lightBackground = Color(0xFFF1F5F9);
  static const Color lightCard = Color(0xFFFFFFFF);
  static const Color lightSecondaryCard = Color(0xFFE2E8F0);
  static const Color lightPrimaryText = Color(0xFF0F172A);
  static const Color lightSecondaryText = Color(0xFF475569);
  static const Color lightBorder = Color(0xFFCBD5E1);
}
