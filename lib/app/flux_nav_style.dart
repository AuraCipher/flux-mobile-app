import 'package:flutter/material.dart';
import 'colors.dart';
import 'spacing.dart';

/// Shared design tokens for the floating navigation surfaces (V2): the top
/// bar and the bottom dock. Both read from here so surface, border, radius,
/// shadow softness and screen margins stay consistent across the two bars —
/// a single source of truth, no duplicated styling.
abstract class FluxNavStyle {
  /// Shared corner radius. The 56px top bar becomes a full pill; the 64px
  /// dock becomes a soft rounded rectangle — same radius philosophy.
  static const double barRadius = 28;

  /// Hairline border width for both bars.
  static const double hairline = Spacing.hairline;

  /// Elevated surface, one step above the black canvas.
  static const Color surface = FluxColors.surface;

  /// Heights.
  static const double topBarHeight = 56;
  static const double dockHeight = 64;

  /// Horizontal margin from the screen edges, shared by both bars.
  static const double barMargin = Spacing.screenPadding;

  /// Margin above the floating top bar (below the status-bar safe area).
  static const double topBarTopMargin = 8;

  /// Gap between the floating top bar and page content.
  static const double topContentGap = 12;

  /// Breathing room under the dock (above the system-nav inset SafeArea).
  static const double dockBottomMargin = 10;

  /// Restrained accent-tinted glow — the only shadow family that reads on
  /// the black canvas. Quieter for the top bar, slightly stronger for the
  /// dock so the dock carries a touch more visual weight.
  static final List<BoxShadow> topBarGlow = [
    BoxShadow(
      color: FluxColors.accent.withValues(alpha: 0.07),
      blurRadius: 20,
      offset: const Offset(0, 6),
    ),
  ];

  static final List<BoxShadow> dockGlow = [
    BoxShadow(
      color: FluxColors.accent.withValues(alpha: 0.12),
      blurRadius: 24,
      offset: const Offset(0, 8),
    ),
  ];
}
