import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../app/colors.dart';
import '../../../../app/spacing.dart';
import '../widgets/flux_button.dart';
import '../../providers/auth_provider.dart';
import '../../providers/auth_state.dart';
import '../../providers/profile_provider.dart';
import '../../services/profile_sharer.dart';
import '../widgets/auth_scaffold.dart';
import 'profile_placeholder_data.dart';
import 'widgets/profile_action_row.dart';
import 'widgets/profile_bio_section.dart';
import 'widgets/profile_content_slivers.dart';
import 'widgets/profile_content_tabs.dart';
import 'widgets/profile_header_bar.dart';
import 'widgets/profile_highlights_section.dart';
import 'widgets/profile_identity_section.dart';
import 'widgets/profile_menu_sheet.dart';
import 'widgets/profile_suggested_section.dart';

/// The complete profile landing page (Task 03).
///
/// This screen replaced the two-step intermediate experience (dock tab →
/// options screen → second intermediate page): selecting Profile in the
/// bottom dock now shows the entire profile interface immediately, with
/// its own header (§3A) while the approved dock stays in place.
///
/// Data strategy (offline-first):
///  1. `profileProvider` — authoritative, refreshed on mount (same call the
///     previous screen made, so Edit Profile still receives a loaded
///     profile).
///  2. `AuthState` fallback — the cached identity fields render instantly,
///     including offline, before/without the API response.
///  3. If neither has anything, a fallback state with Retry preserves the
///     old error/retry behaviour.
///
/// Everything below the identity data is Task-03 UI foundation: placeholder
/// stats/posts/suggestions from [ProfilePlaceholderData], visual-only
/// actions, and no new backend behaviour.
class ProfileScreen extends ConsumerStatefulWidget {
  const ProfileScreen({super.key});

  @override
  ConsumerState<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends ConsumerState<ProfileScreen> {
  int _tabIndex = 0;

  @override
  void initState() {
    super.initState();
    // Refresh the profile on mount — same mount-time load the previous
    // profile screens performed, kept so Edit Profile's baseline and the
    // bio here stay current. Failure is non-blocking: the cached identity
    // still renders (offline-first), with a small inline retry.
    Future.microtask(() => ref.read(profileProvider.notifier).loadProfile());
  }

  /// Task 05 — Share Profile. Shares the display name, @username and the
  /// backend-built public profile URL through the native share sheet. When
  /// no profile has been fetched yet (offline / cold cache) the Flux deep
  /// link is used instead, so the shared text still opens inside the app.
  Future<void> _shareProfile() async {
    final profile = ref.read(profileProvider).profile;
    final auth = ref.read(authStateProvider).valueOrNull;
    final authenticated = auth is AuthStateAuthenticated ? auth : null;
    final username = profile?.username ?? authenticated?.username ?? '';
    if (username.isEmpty) return;
    final displayName =
        profile?.displayName ?? authenticated?.displayName ?? username;
    final profileUrl = profile?.profileUrl ?? 'flux://app/profile/$username';

    try {
      await ref.read(profileSharerProvider).shareProfile(
            displayName: displayName,
            username: username,
            profileUrl: profileUrl,
          );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not open the share sheet.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final profileState = ref.watch(profileProvider);
    final auth = ref.watch(authStateProvider).valueOrNull;

    final profile = profileState.profile;
    final authenticated = auth is AuthStateAuthenticated ? auth : null;

    // Resolve identity: fresh profile first, cached auth state second.
    final username = profile?.username ?? authenticated?.username ?? '';
    final displayName =
        profile?.displayName ?? authenticated?.displayName ?? username;
    final avatarUrl = profile?.avatarUrl ?? authenticated?.avatarUrl;
    final bio = profile?.bio;

    if (username.isEmpty) {
      // Fresh session with nothing cached anywhere: while the first load
      // is in flight, show a stable loading presentation instead of
      // flashing an identity that isn't known yet (Task 04 §5).
      if (profileState.isLoading) {
        return const _ProfileLoadingView();
      }

      // Nothing cached and the load failed (e.g. standalone deep link
      // while unauthenticated) — keep the old error/retry behaviour.
      return AuthScaffold(
        title: 'Profile',
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.account_circle_outlined,
                size: 64,
                color: FluxColors.textSecondary,
              ),
              const SizedBox(height: Spacing.md),
              Text(
                profileState.error ?? 'Profile unavailable',
                textAlign: TextAlign.center,
                style: const TextStyle(color: FluxColors.textSecondary),
              ),
              const SizedBox(height: Spacing.lg),
              FluxButton(
                label: 'Retry',
                onTap: () =>
                    ref.read(profileProvider.notifier).loadProfile(),
              ),
            ],
          ),
        ),
      );
    }

    return Scaffold(
      backgroundColor: FluxColors.background,
      body: SafeArea(
        top: true,
        bottom: false,
        child: CustomScrollView(
          slivers: [
            SliverToBoxAdapter(
              child: ProfileHeaderBar(
                username: username,
                onMenuTap: () => showProfileMenuSheet(context),
                onConnectionsTap: () => context.pushNamed('friends'),
              ),
            ),
            SliverToBoxAdapter(
              child: ProfileIdentitySection(
                displayName: displayName,
                username: username,
                avatarUrl: avatarUrl,
                // Task 04: identity fields above are real. The backend's
                // authenticated profile response (inspected) exposes no
                // post or follow counts and no such tables exist yet, so 0
                // is shown instead of an invented number. Wire real counts
                // here when the backend adds them.
                postsCount: 0,
                followersCount: 0,
                followingCount: 0,
              ),
            ),
            SliverToBoxAdapter(
              child: ProfileBioSection(bio: bio),
            ),
            // Non-blocking load failure with cached identity still showing
            // (Task 04: the cached profile survives a failed refresh, so
            // the row appears alongside it too).
            if (profileState.error != null)
              SliverToBoxAdapter(
                child: _LoadErrorRow(
                  error: profileState.error!,
                  onRetry: () =>
                      ref.read(profileProvider.notifier).loadProfile(),
                ),
              ),
            const SliverToBoxAdapter(child: ProfileHighlightsSection()),
            SliverToBoxAdapter(
              child: ProfileActionRow(
                onEditProfile: () => context.pushNamed('editProfile'),
                onShareProfile: _shareProfile,
              ),
            ),
            const SliverToBoxAdapter(child: ProfileSuggestedSection()),
            SliverPersistentHeader(
              pinned: true,
              delegate: ProfileContentTabsSliver(
                currentIndex: _tabIndex,
                onChanged: (index) => setState(() => _tabIndex = index),
              ),
            ),
            ...buildProfileContentSlivers(tabIndex: _tabIndex),
            // Breathing room so content never hides behind the dock area.
            const SliverToBoxAdapter(
              child: SizedBox(height: Spacing.huge),
            ),
          ],
        ),
      ),
    );
  }
}

/// Stable loading presentation for a fresh session whose profile is not
/// cached anywhere yet (Task 04 §5): no placeholder identity flashes while
/// the first load is in flight.
class _ProfileLoadingView extends StatelessWidget {
  const _ProfileLoadingView();

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      backgroundColor: FluxColors.background,
      body: Center(
        child: CircularProgressIndicator(color: FluxColors.accent),
      ),
    );
  }
}

class _LoadErrorRow extends StatelessWidget {
  final String error;
  final VoidCallback onRetry;

  const _LoadErrorRow({required this.error, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        Spacing.screenPadding,
        Spacing.md,
        Spacing.screenPadding,
        0,
      ),
      child: Row(
        children: [
          const Icon(
            Icons.cloud_off_outlined,
            size: 16,
            color: FluxColors.textSecondary,
          ),
          const SizedBox(width: Spacing.sm),
          const Expanded(
            child: Text(
              "Couldn't load profile details.",
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: FluxColors.textSecondary,
                fontSize: 13,
              ),
            ),
          ),
          GestureDetector(
            onTap: onRetry,
            child: const Padding(
              padding: EdgeInsets.all(Spacing.sm),
              child: Text(
                'Retry',
                style: TextStyle(
                  color: FluxColors.accent,
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
