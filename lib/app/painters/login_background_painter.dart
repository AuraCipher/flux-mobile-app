import 'package:flutter/material.dart';

/// Cool indigo + teal glow background for login and signup screens.
/// Two overlapping radial gradients on pure black:
///   1. Large indigo glow from top-center
///   2. Smaller teal glow from bottom-right
/// Subtle and premium — does not compete with the logo or form.
class LoginBackgroundPainter extends CustomPainter {
  const LoginBackgroundPainter();

  @override
  void paint(Canvas canvas, Size size) {
    // Base — pure black
    canvas.drawRect(
      Rect.fromLTWH(0, 0, size.width, size.height),
      Paint()..color = const Color(0xFF000000),
    );

    // Glow 1 — large indigo from top center
    final indigo = Paint()
      ..shader = RadialGradient(
        center: const Alignment(0.0, -1.2),
        radius: 1.0,
        colors: [
          const Color(0xFF5B6AF7).withValues(alpha: 0.45),
          const Color(0xFF5B6AF7).withValues(alpha: 0.15),
          Colors.transparent,
        ],
        stops: const [0.0, 0.4, 1.0],
      ).createShader(
        Rect.fromLTWH(0, 0, size.width, size.height * 1.4),
      );
    canvas.drawRect(
      Rect.fromLTWH(0, 0, size.width, size.height),
      indigo,
    );

    // Glow 2 — teal accent from top-right corner
    final teal = Paint()
      ..shader = RadialGradient(
        center: const Alignment(1.3, -0.8),
        radius: 0.7,
        colors: [
          const Color(0xFF38BDF8).withValues(alpha: 0.25),
          const Color(0xFF38BDF8).withValues(alpha: 0.08),
          Colors.transparent,
        ],
        stops: const [0.0, 0.45, 1.0],
      ).createShader(
        Rect.fromLTWH(0, 0, size.width, size.height),
      );
    canvas.drawRect(
      Rect.fromLTWH(0, 0, size.width, size.height),
      teal,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
