import 'package:flutter/material.dart';
import '../../../../../app/colors.dart';
import '../../../../../app/spacing.dart';

/// Highlights rail (Task 03 §3D) — horizontal section with an Add action
/// and the empty-state presentation. Flux keeps Instagram's structure but
/// neutral, unbranded labels: a dashed "Add" circle plus a hint explaining
/// what will live here. Banner/highlight content arrives in a later task.
class ProfileHighlightsSection extends StatelessWidget {
  const ProfileHighlightsSection({super.key});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        Spacing.screenPadding,
        Spacing.lg,
        Spacing.screenPadding,
        0,
      ),
      child: SizedBox(
        height: 84,
        child: Row(
          children: [
            Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Dashed-border add circle — visual placeholder.
                Container(
                  width: 60,
                  height: 60,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: FluxColors.borderDark,
                      width: 1,
                    ),
                    color: FluxColors.surface,
                  ),
                  child: const Icon(
                    Icons.add,
                    color: FluxColors.textPrimary,
                    size: 24,
                  ),
                ),
                const SizedBox(height: Spacing.xs),
                const Text(
                  'Add',
                  style: TextStyle(
                    color: FluxColors.textPrimary,
                    fontSize: 12,
                    height: 1.2,
                  ),
                ),
              ],
            ),
            const SizedBox(width: Spacing.lg),
            // Empty-state presentation for the (currently empty) rail.
            const Expanded(
              child: Text(
                'Your highlights will appear here — pin moments to your profile.',
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: FluxColors.textSecondary,
                  fontSize: 13,
                  height: 1.4,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
