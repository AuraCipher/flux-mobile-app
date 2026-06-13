import 'package:flutter/material.dart';
import '../../friends/presentation/friends_list_screen.dart';

class HomeTab extends StatelessWidget {
  const HomeTab({super.key});

  @override
  Widget build(BuildContext context) {
    return const FriendsListScreen(
      embeddedInTab: true,
    );
  }
}
