import 'package:flutter/material.dart';
import '../../../app/colors.dart';

class AxTab extends StatelessWidget {
  const AxTab({super.key});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.smart_toy_outlined, size: 64, color: FluxColors.textSecondary),
          const SizedBox(height: 16),
          const Text(
            'Ax',
            style: TextStyle(color: FluxColors.textPrimary, fontSize: 18, fontWeight: FontWeight.w600),
          ),
        ],
      ),
    );
  }
}
