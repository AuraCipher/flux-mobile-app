import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../chat/presentation/conversations_list_screen.dart';

class HomeTab extends ConsumerWidget {
  const HomeTab({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Stack(
      children: [
        const ConversationsListScreen(),
        // FAB for creating a new group
        Positioned(
          bottom: 20,
          right: 16,
          child: FloatingActionButton.extended(
            heroTag: 'createGroupFab',
            onPressed: () => context.pushNamed('createGroup'),
            backgroundColor: const Color(0xFF1A1A1A),
            icon: const Icon(Icons.group_add_outlined, color: Color(0xFF0095F6), size: 20),
            label: const Text(
              'New Group',
              style: TextStyle(color: Color(0xFF0095F6), fontSize: 13, fontWeight: FontWeight.w600),
            ),
          ),
        ),
      ],
    );
  }
}
