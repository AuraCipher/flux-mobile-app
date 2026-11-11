import 'package:flutter/material.dart';
import '../../../app/colors.dart';
import '../../../app/spacing.dart';

/// Home tab — Coming Soon placeholder for the upcoming Home experience.
/// No functionality yet by design: this introduces the destination so the
/// navigation order, default tab and emphasis work before the feature ships.
class HomeTab extends StatelessWidget {
  const HomeTab({super.key});

  @override
  Widget build(BuildContext context) {
    return const Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          // Decorative home visual in a soft surface ring
          _HomeMark(),
          SizedBox(height: Spacing.md),
          Text(
            'Home',
            style: TextStyle(
              color: FluxColors.textPrimary,
              fontSize: 20,
              fontWeight: FontWeight.w600,
            ),
          ),
          SizedBox(height: Spacing.sm),
          Text(
            'Something new is coming to Flux.',
            style: TextStyle(
              color: FluxColors.textSecondary,
              fontSize: 14,
            ),
          ),
          SizedBox(height: Spacing.md),
          _ComingSoonBadge(),
        ],
      ),
    );
  }
}

class _HomeMark extends StatelessWidget {
  const _HomeMark();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 72,
      height: 72,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: FluxColors.surface,
        border: Border.all(color: FluxColors.borderDark),
      ),
      child: const Icon(
        Icons.home_outlined,
        size: 32,
        color: FluxColors.textSecondary,
      ),
    );
  }
}

class _ComingSoonBadge extends StatelessWidget {
  const _ComingSoonBadge();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: Spacing.base, vertical: 6),
      decoration: BoxDecoration(
        color: FluxColors.surface,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: FluxColors.borderDark),
      ),
      child: const Text(
        'COMING SOON',
        style: TextStyle(
          color: FluxColors.accent,
          fontSize: 10,
          fontWeight: FontWeight.w700,
          letterSpacing: 1.2,
        ),
      ),
    );
  }
}
