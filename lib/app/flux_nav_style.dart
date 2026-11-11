import 'package:flutter/material.dart';
import 'colors.dart';
import 'spacing.dart';

/// Shared design tokens for the navigation surfaces (V2). The top header is
/// flat Instagram-style (height token only); the bottom dock keeps the
/// floating treatment — both read from here, a single source of truth.
abstract class FluxNavStyle {
  /// Corner radius of the floating dock.
  static const double barRadius = 28;

  /// Hairline border width for the dock.
  static const double hairline = Spacing.hairline;

  /// Elevated dock surface, one step above the black canvas.
  static const Color surface = FluxColors.surface;

  /// Heights.
  static const double topBarHeight = 56;
  static const double dockHeight = 64;

  /// Horizontal margin from the screen edges for the floating dock.
  static const double barMargin = Spacing.screenPadding;

  /// Breathing room under the dock (above the system-nav inset SafeArea).
  static const double dockBottomMargin = 10;

  /// Restrained accent-tinted glow — the only shadow family that reads on
  /// the black canvas.
  static final List<BoxShadow> dockGlow = [
    BoxShadow(
      color: FluxColors.accent.withValues(alpha: 0.12),
      blurRadius: 24,
      offset: const Offset(0, 8),
    ),
  ];
}
