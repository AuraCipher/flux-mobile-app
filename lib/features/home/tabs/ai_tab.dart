import 'package:flutter/material.dart';
import '../../../app/colors.dart';

class AiTab extends StatelessWidget {
  const AiTab({super.key});

  @override
  Widget build(BuildContext context) {
    return const Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.auto_awesome, size: 64, color: FluxColors.textSecondary),
          SizedBox(height: 16),
          Text(
            'AI',
            style: TextStyle(color: FluxColors.textPrimary, fontSize: 18, fontWeight: FontWeight.w600),
          ),
        ],
      ),
    );
  }
}
