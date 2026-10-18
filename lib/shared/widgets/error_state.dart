import 'package:flutter/material.dart';
import '../../app/colors.dart';

/// Centered failure placeholder with a single consistent retry action.
class ErrorState extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;
  final bool isRetrying;
  final IconData icon;
  final Color iconColor;
  final String retryLabel;

  const ErrorState({
    super.key,
    required this.message,
    required this.onRetry,
    this.isRetrying = false,
    this.icon = Icons.error_outline,
    this.iconColor = FluxColors.textDisabled,
    this.retryLabel = 'Retry',
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: iconColor, size: 48),
            const SizedBox(height: 16),
            Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(color: FluxColors.textSecondary),
            ),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: isRetrying ? null : onRetry,
              style: FilledButton.styleFrom(
                backgroundColor: FluxColors.accent,
              ),
              child: isRetrying
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : Text(retryLabel),
            ),
          ],
        ),
      ),
    );
  }
}
