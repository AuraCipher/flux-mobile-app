import 'package:flutter/material.dart';

/// Single source of truth for all Flux colors.
/// Always use these — never hardcode hex values in widgets.
abstract class FluxColors {
  // Backgrounds
  static const background     = Color(0xFF000000);
  static const white          = Color(0xFFFFFFFF);
  static const surface        = Color(0xFF121212);
  static const surfaceVariant = Color(0xFF1A1A1A);
  static const card           = Color(0xFF1C1C1C);

  // Borders
  static const borderDark     = Color(0xFF262626);
  static const borderLight    = Color(0xFFDBDBDB);

  // Text
  static const textPrimary    = Color(0xFFF5F5F5);
  static const textSecondary  = Color(0xFFA8A8A8);
  static const textDisabled   = Color(0xFF5C5C5C);
  static const textLight      = Color(0xFF000000); // text on light surfaces

  // Actions
  static const accent         = Color(0xFF0095F6); // Instagram blue
  static const error          = Color(0xFFED4956); // Instagram red
  static const success        = Color(0xFF2DD4A0);
  static const warning        = Color(0xFFF0A830);

  // Chat specific
  static const myBubble       = Color(0xFF3797EF); // Instagram DM blue
  static const theirBubble    = Color(0xFF262626);
  static const aiBubble       = Color(0xFF0A1E34);
  static const aiBorder       = Color(0xFF38BDF8);

  // Online indicator
  static const online         = Color(0xFF2DD4A0);

  // Gradient
  static const List<Color> gradient = [
    Color(0xFFF58529),
    Color(0xFFDD2A7B),
    Color(0xFF8134AF),
    Color(0xFF515BD4),
  ];
}

/// Use this for gradient logo/icons
const kInstagramGradient = LinearGradient(
  begin: Alignment.bottomLeft,
  end: Alignment.topRight,
  colors: FluxColors.gradient,
);