import 'package:flutter/material.dart';
import '../../../app/colors.dart';

class AxTab extends StatelessWidget {
  const AxTab({super.key});

  @override
  Widget build(BuildContext context) {
    return const Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.smart_toy_outlined, size: 64, color: FluxColors.textSecondary),
          SizedBox(height: 16),
          Text(
            'Ax',
            style: TextStyle(color: FluxColors.textPrimary, fontSize: 18, fontWeight: FontWeight.w600),
          ),
        ],
      ),
    );
  }
}
