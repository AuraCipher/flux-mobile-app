import 'package:flutter/material.dart';
import '../../../app/colors.dart';

class SearchTab extends StatelessWidget {
  const SearchTab({super.key});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.search, size: 64, color: FluxColors.textSecondary),
          const SizedBox(height: 16),
          const Text(
            'Search',
            style: TextStyle(color: FluxColors.textPrimary, fontSize: 18, fontWeight: FontWeight.w600),
          ),
        ],
      ),
    );
  }
}
