import 'package:flutter/material.dart';
import '../../../../../app/colors.dart';

class ProfileAvatar extends StatelessWidget {
  final String? avatarUrl;
  final String fallbackLetter;
  final double size;

  const ProfileAvatar({
    super.key,
    this.avatarUrl,
    required this.fallbackLetter,
    this.size = 80,
  });

  @override
  Widget build(BuildContext context) {
    if (avatarUrl != null && avatarUrl!.isNotEmpty) {
      return ClipOval(
        child: Image.network(
          avatarUrl!,
          width: size,
          height: size,
          fit: BoxFit.cover,
          errorBuilder: (_, __, ___) => _fallback(),
          loadingBuilder: (_, child, progress) {
            if (progress == null) return child;
            return _fallback();
          },
        ),
      );
    }
    return _fallback();
  }

  Widget _fallback() {
    return Container(
      width: size,
      height: size,
      decoration: const BoxDecoration(
        color: FluxColors.accent,
        shape: BoxShape.circle,
      ),
      alignment: Alignment.center,
      child: Text(
        fallbackLetter.isNotEmpty
            ? fallbackLetter[0].toUpperCase()
            : '?',
        style: TextStyle(
          color: Colors.white,
          fontSize: size * 0.4,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}
