import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../app/colors.dart';
import '../../../../app/spacing.dart';
import '../../../../core/network/api_exception.dart';
import '../../../../shared/widgets/flux_avatar.dart';
import '../../providers/profile_provider.dart';
import '../../services/auth_api_service.dart';
import '../widgets/flux_button.dart';
import 'widgets/edit_profile_field_frame.dart';

/// Task 05 — public profile viewer reached through the shareable link
/// (`flux://app/profile/<username>`, and the web URL's app hand-off).
///
/// Deliberately unauthenticated: the screen renders only the public fields
/// the backend exposes (display name, username, avatar, bio, verified flag,
/// curated links and banners). No email, ids, gender, AI label or account
/// actions are shown.
class PublicProfileScreen extends ConsumerWidget {
  final String username;

  const PublicProfileScreen({super.key, required this.username});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profileAsync = ref.watch(publicProfileProvider(username));

    return Scaffold(
      backgroundColor: FluxColors.background,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            _PublicProfileHeader(onBack: () => context.pop()),
            Expanded(
              child: profileAsync.when(
                loading: () => const Center(
                  child: CircularProgressIndicator(color: FluxColors.accent),
                ),
                error: (error, _) => _PublicProfileError(
                  message: _errorMessage(error),
                  onRetry: () =>
                      ref.invalidate(publicProfileProvider(username)),
                ),
                data: (profile) => SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(
                    Spacing.screenPadding,
                    Spacing.md,
                    Spacing.screenPadding,
                    Spacing.huge,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const SizedBox(height: Spacing.md),
                      Center(
                        child: FluxAvatar(
                          imageUrl: profile.avatarUrl,
                          fallbackLetter: profile.username,
                          size: Spacing.avatarXl,
                          isGradient: true,
                          showRing: true,
                        ),
                      ),
                      const SizedBox(height: Spacing.md),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Flexible(
                            child: Text(
                              profile.displayName ?? profile.username,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: FluxColors.textPrimary,
                                fontSize: 20,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          if (profile.isVerified) ...[
                            const SizedBox(width: Spacing.xs),
                            const Icon(
                              Icons.verified,
                              size: 18,
                              color: FluxColors.accent,
                            ),
                          ],
                        ],
                      ),
                      const SizedBox(height: Spacing.xs),
                      Text(
                        '@${profile.username}',
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: FluxColors.textSecondary,
                          fontSize: 14,
                        ),
                      ),
                      if (profile.bio != null && profile.bio!.isNotEmpty) ...[
                        const SizedBox(height: Spacing.md),
                        Text(
                          profile.bio!,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            color: FluxColors.textPrimary,
                            fontSize: 14,
                            height: 1.4,
                          ),
                        ),
                      ],
                      if (profile.links.isNotEmpty) ...[
                        const SizedBox(height: Spacing.xl),
                        const Text(
                          'Links',
                          style: TextStyle(
                            color: FluxColors.textPrimary,
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: Spacing.sm),
                        for (final link in profile.links)
                          _PublicLinkRow(link: link),
                      ],
                      if (profile.banners.isNotEmpty) ...[
                        const SizedBox(height: Spacing.xl),
                        const Text(
                          'Banners',
                          style: TextStyle(
                            color: FluxColors.textPrimary,
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: Spacing.sm),
                        for (final banner in profile.banners)
                          _PublicBannerRow(banner: banner),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

String _errorMessage(Object error) {
  if (error is ApiException) {
    if (error.statusCode == 404 || error.code == 'PROFILE_NOT_FOUND') {
      return 'This profile could not be found.';
    }
    return error.message;
  }
  return 'Could not load this profile. Please try again.';
}

class _PublicProfileHeader extends StatelessWidget {
  final VoidCallback onBack;

  const _PublicProfileHeader({required this.onBack});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 52,
      child: Row(
        children: [
          IconButton(
            icon: const Icon(
              Icons.arrow_back,
              color: FluxColors.textPrimary,
              size: 24,
            ),
            onPressed: onBack,
          ),
          const SizedBox(width: Spacing.sm),
          const Expanded(
            child: Text(
              'Profile',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: FluxColors.textPrimary,
                fontSize: 18,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          const SizedBox(width: Spacing.screenPadding),
        ],
      ),
    );
  }
}

class _PublicProfileError extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;

  const _PublicProfileError({required this.message, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: Spacing.xl),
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
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(color: FluxColors.textSecondary),
            ),
            const SizedBox(height: Spacing.lg),
            FluxButton(label: 'Retry', onTap: onRetry),
          ],
        ),
      ),
    );
  }
}

class _PublicLinkRow extends StatelessWidget {
  final ProfileLink link;

  const _PublicLinkRow({required this.link});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: Spacing.sm),
      padding: const EdgeInsets.all(Spacing.base),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(Radius.card),
        border: Border.all(color: FluxColors.borderDark),
      ),
      child: Row(
        children: [
          const Icon(Icons.link, size: 18, color: FluxColors.textSecondary),
          const SizedBox(width: Spacing.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  link.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: FluxColors.textPrimary,
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                Text(
                  link.url,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: FluxColors.textSecondary,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _PublicBannerRow extends StatelessWidget {
  final ProfileBanner banner;

  const _PublicBannerRow({required this.banner});

  @override
  Widget build(BuildContext context) {
    return EditProfileFieldFrame(
      label: banner.kind.toUpperCase(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            banner.title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: FluxColors.textPrimary,
              fontSize: 14,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: Spacing.xs),
          Text(
            banner.url,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: FluxColors.textSecondary,
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }
}
