import 'package:flutter/material.dart';
import '../../auth/presentation/profile/profile_screen.dart';

/// Profile destination of the bottom dock.
///
/// Task 03 removed the intermediate profile-picture/options experience:
/// the tab now renders the complete profile landing page directly, while
/// the approved dock and tab order stay untouched. The thin wrapper keeps
/// the shell's tab list (and its tests) stable.
class ProfileTab extends StatelessWidget {
  const ProfileTab({super.key});

  @override
  Widget build(BuildContext context) => const ProfileScreen();
}
