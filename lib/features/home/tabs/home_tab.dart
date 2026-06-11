import 'package:flutter/material.dart';
import '../../../app/colors.dart';

class HomeTab extends StatelessWidget {
  const HomeTab({super.key});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.chat_bubble_outline, size: 64, color: FluxColors.textSecondary),
          const SizedBox(height: 16),
          const Text(
            'No conversations yet',
            style: TextStyle(color: FluxColors.textPrimary, fontSize: 18, fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 8),
          const Text(
            'Start a new chat to begin messaging',
            style: TextStyle(color: FluxColors.textSecondary, fontSize: 14),
          ),
        ],
      ),
    );
  }
}
