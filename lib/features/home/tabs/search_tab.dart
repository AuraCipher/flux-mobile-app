import 'package:flutter/material.dart';
import '../../friends/presentation/search_users_screen.dart';

class SearchTab extends StatelessWidget {
  const SearchTab({super.key});

  @override
  Widget build(BuildContext context) {
    return const SearchUsersScreen(embeddedInTab: true);
  }
}
