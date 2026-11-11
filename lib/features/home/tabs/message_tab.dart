import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../chat/presentation/conversations_list_screen.dart';

/// Centre Message tab — the existing conversations experience (list + new
/// group FAB) moved out of the old "Home" slot so Home can become its own
/// destination. Content unchanged; only its tab position changed.
class MessageTab extends ConsumerWidget {
  const MessageTab({super.key});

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
