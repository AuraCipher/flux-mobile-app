import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../app/colors.dart';
import '../../../../app/spacing.dart';
import '../../../../shared/profile_validation.dart';
import '../../providers/profile_provider.dart';
import '../../services/auth_api_service.dart';
import '../widgets/flux_button.dart';
import 'widgets/edit_profile_avatar_section.dart';
import 'widgets/edit_profile_field_frame.dart';
import 'widgets/edit_profile_header.dart';
import 'widgets/edit_profile_static_sections.dart';

/// The Edit Profile screen (Task 03A restructure).
///
/// Functionality is unchanged from Task 02: controllers and lifecycle,
/// initial-value seeding, baseline comparison, changed-fields-only
/// submission, empty-bio clearing, username validation, server-side error
/// placement, duplicate-submit protection and cached-profile propagation.
///
/// The presentation now follows the reference structure: a back-arrow
/// header, the identity-editing section, rounded outlined field containers
/// (Name, Username, Pronouns*, Bio, Avatar URL) and the visual-only extras
/// (Links, Banners, Gender*, Reorder grid, AI-generated profile*).
///
/// * Pronouns, Gender and the AI label are presentational placeholders —
/// they never enter validation, the update payload or the profile model.
class EditProfileScreen extends ConsumerStatefulWidget {
  const EditProfileScreen({super.key});

  @override
  ConsumerState<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends ConsumerState<EditProfileScreen> {
  /// The profile this editing session started from — captured once so the
  /// "send only changed fields" diff and the display-name clearing rule
  /// compare against a stable baseline.
  UserProfile? _baseline;

  late final TextEditingController _displayNameCtrl;
  late final TextEditingController _usernameCtrl;
  late final TextEditingController _bioCtrl;
  late final TextEditingController _avatarCtrl;

  /// Local client-side validation errors by field. Server errors are NOT
  /// stored here — they live in [ProfileState] and are placed by code.
  Map<String, String> _fieldErrors = const {};

  @override
  void initState() {
    super.initState();
    // Controllers live for the screen's lifetime (created in initState,
    // disposed in dispose) — never inside build(), where the previous
    // implementation recreated them on every Riverpod state change and
    // lost text/cursor position.
    _displayNameCtrl = TextEditingController();
    _usernameCtrl = TextEditingController();
    _bioCtrl = TextEditingController();
    _avatarCtrl = TextEditingController();

    // Seed from the already-loaded profile. The normal path pushes this
    // screen from ProfileScreen after loadProfile() has completed.
    final profile = ref.read(profileProvider).profile;
    if (profile != null) _seed(profile);
  }

  @override
  void dispose() {
    _displayNameCtrl.dispose();
    _usernameCtrl.dispose();
    _bioCtrl.dispose();
    _avatarCtrl.dispose();
    super.dispose();
  }

  void _seed(UserProfile profile) {
    _baseline = profile;
    _displayNameCtrl.text = profile.displayName ?? '';
    _usernameCtrl.text = profile.username;
    _bioCtrl.text = profile.bio ?? '';
    _avatarCtrl.text = profile.avatarUrl ?? '';
  }

  void _onChanged(String field) {
    // Drop this field's local validation error as the user edits it.
    if (_fieldErrors.containsKey(field)) {
      setState(() {
        _fieldErrors = {..._fieldErrors}..remove(field);
      });
    }
    // Clear a server error only when one exists — calling clearError() on
    // every keystroke produced a new provider state per keypress. With
    // controllers owned by this State the rebuild is harmless anyway, but
    // the guard avoids needless state churn.
    final state = ref.read(profileProvider);
    if (state.error != null) {
      ref.read(profileProvider.notifier).clearError();
    }
  }

  Map<String, String> _collectFieldErrors() {
    final baseline = _baseline!;
    final errors = <String, String>{};
    final nameError = ProfileValidation.displayNameError(
      _displayNameCtrl.text,
      isRequired: baseline.displayName != null,
    );
    if (nameError != null) errors['displayName'] = nameError;
    final usernameError = ProfileValidation.usernameError(_usernameCtrl.text);
    if (usernameError != null) errors['username'] = usernameError;
    final bioError = ProfileValidation.bioError(_bioCtrl.text);
    if (bioError != null) errors['bio'] = bioError;
    final avatarError = ProfileValidation.avatarUrlError(_avatarCtrl.text);
    if (avatarError != null) errors['avatarUrl'] = avatarError;
    return errors;
  }

  Future<void> _submit() async {
    final notifier = ref.read(profileProvider.notifier);
    if (ref.read(profileProvider).isUpdating) return;

    final errors = _collectFieldErrors();
    setState(() => _fieldErrors = errors);
    if (errors.isNotEmpty) return;

    final baseline = _baseline!;
    final name = _displayNameCtrl.text.trim();
    final username = _usernameCtrl.text.trim();
    final bio = _bioCtrl.text.trim();
    final avatar = _avatarCtrl.text.trim();

    // Send only fields that actually changed (null = don't send — the
    // backend treats undefined fields as "no change").
    // - bio: an empty value IS sent — the API contract permits clearing it.
    // - avatarUrl: an empty value is NOT sent — the current API contract
    //   has no way to clear the stored URL, so an emptied field preserves
    //   the existing value.
    // - displayName: cleared-with-existing-value is rejected by validation
    //   above (the API cannot clear it either).
    final changedDisplayName = name != (baseline.displayName ?? '') ? name : null;
    final changedUsername = username != baseline.username ? username : null;
    final changedBio = bio != (baseline.bio ?? '') ? bio : null;
    final changedAvatarUrl =
        avatar.isNotEmpty && avatar != (baseline.avatarUrl ?? '')
            ? avatar
            : null;

    if (changedDisplayName == null &&
        changedUsername == null &&
        changedBio == null &&
        changedAvatarUrl == null) {
      // Nothing changed — no request is needed; return to the profile.
      if (mounted) context.pop();
      return;
    }

    final ok = await notifier.updateProfile(
      displayName: changedDisplayName,
      username: changedUsername,
      bio: changedBio,
      avatarUrl: changedAvatarUrl,
    );
    if (ok && mounted) context.pop();
  }

  /// Borderless input style — the rounded outline comes from the shared
  /// [EditProfileFieldFrame], so every field family renders identically.
  /// [filled] is pinned to false because the global theme fills inputs with
  /// a grey surface, which would paint a second box inside the frame.
  InputDecoration _inputDecoration({
    String? hint,
    String? error,
  }) {
    return InputDecoration(
      // The global theme defines its own outlined enabled/focused/error
      // borders, which would paint a box inside the frame in every state —
      // pin every border state to none so the outline comes only from the
      // shared [EditProfileFieldFrame].
      border: InputBorder.none,
      enabledBorder: InputBorder.none,
      focusedBorder: InputBorder.none,
      errorBorder: InputBorder.none,
      focusedErrorBorder: InputBorder.none,
      disabledBorder: InputBorder.none,
      filled: false,
      isDense: true,
      contentPadding: EdgeInsets.zero,
      hintText: hint,
      hintStyle: const TextStyle(
        color: FluxColors.textSecondary,
        fontSize: 15,
      ),
      errorText: error,
      errorStyle: const TextStyle(color: FluxColors.error, fontSize: 12),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(profileProvider);
    final baseline = _baseline;

    if (baseline == null) {
      return Scaffold(
        backgroundColor: FluxColors.background,
        body: SafeArea(
          bottom: false,
          child: Column(
            children: [
              EditProfileHeader(onBack: () => context.pop()),
              const Expanded(
                child: Center(
                  child: Text(
                    'No profile data',
                    style: TextStyle(color: FluxColors.textSecondary),
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    }

    // Server-side username conflict lands on the username field; every
    // other server error (cooldown with remaining time, validation,
    // network, unexpected) renders in the shared error area below.
    final serverUsernameError =
        state.error != null && state.errorCode == 'USERNAME_TAKEN'
            ? state.error
            : null;
    final generalError =
        state.error != null && state.errorCode != 'USERNAME_TAKEN'
            ? state.error
            : null;

    return Scaffold(
      backgroundColor: FluxColors.background,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            EditProfileHeader(onBack: () => context.pop()),
            Expanded(
              child: SingleChildScrollView(
                keyboardDismissBehavior:
                    ScrollViewKeyboardDismissBehavior.onDrag,
                padding: const EdgeInsets.fromLTRB(
                  Spacing.screenPadding,
                  0,
                  Spacing.screenPadding,
                  Spacing.huge,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    EditProfileAvatarSection(
                      avatarUrl: baseline.avatarUrl,
                      username: baseline.username,
                    ),
                    const SizedBox(height: Spacing.xl),

                    // §5 main fields — Task-02 functional order preserved
                    // for the editable inputs (displayName, username, bio,
                    // avatarUrl); Pronouns is a static row in the reference
                    // order between Username and Bio.
                    EditProfileFieldFrame(
                      label: 'Name',
                      child: TextField(
                        controller: _displayNameCtrl,
                        style: const TextStyle(
                          color: FluxColors.textPrimary,
                          fontSize: 15,
                        ),
                        decoration: _inputDecoration(
                          hint: 'Your name',
                          error: _fieldErrors['displayName'],
                        ),
                        textInputAction: TextInputAction.next,
                        onChanged: (_) => _onChanged('displayName'),
                      ),
                    ),
                    const SizedBox(height: Spacing.lg),
                    EditProfileFieldFrame(
                      label: 'Username',
                      child: TextField(
                        controller: _usernameCtrl,
                        style: const TextStyle(
                          color: FluxColors.textPrimary,
                          fontSize: 15,
                        ),
                        decoration: _inputDecoration(
                          hint: 'your_username',
                          error: _fieldErrors['username'] ??
                              serverUsernameError,
                        ),
                        textInputAction: TextInputAction.next,
                        onChanged: (_) => _onChanged('username'),
                      ),
                    ),
                    const SizedBox(height: Spacing.lg),

                    // §5 visual-only field: shown in the form order but
                    // never editable, validated, submitted or persisted.
                    const EditProfileFieldFrame(
                      label: 'Pronouns',
                      child: Text(
                        'Add your pronouns',
                        style: TextStyle(
                          color: FluxColors.textSecondary,
                          fontSize: 15,
                        ),
                      ),
                    ),
                    const SizedBox(height: Spacing.lg),
                    EditProfileFieldFrame(
                      label: 'Bio',
                      child: TextField(
                        controller: _bioCtrl,
                        style: const TextStyle(
                          color: FluxColors.textPrimary,
                          fontSize: 15,
                        ),
                        decoration: _inputDecoration(
                          hint: 'Add a short bio',
                          error: _fieldErrors['bio'],
                        ),
                        textInputAction: TextInputAction.next,
                        maxLines: 3,
                        onChanged: (_) => _onChanged('bio'),
                      ),
                    ),
                    const SizedBox(height: Spacing.lg),
                    EditProfileFieldFrame(
                      label: 'Avatar URL',
                      child: TextField(
                        controller: _avatarCtrl,
                        style: const TextStyle(
                          color: FluxColors.textPrimary,
                          fontSize: 15,
                        ),
                        decoration: _inputDecoration(
                          hint: 'https://example.com/avatar.png',
                          error: _fieldErrors['avatarUrl'],
                        ),
                        keyboardType: TextInputType.url,
                        textInputAction: TextInputAction.done,
                        onChanged: (_) => _onChanged('avatarUrl'),
                      ),
                    ),
                    const SizedBox(height: Spacing.xl),

                    // §6–§10 visual-only sections.
                    const EditProfileLinksRow(),
                    const SizedBox(height: Spacing.xl),
                    const EditProfileBannersSection(),
                    const SizedBox(height: Spacing.xl),
                    const EditProfileGenderField(),
                    const SizedBox(height: Spacing.xl),
                    const EditProfileReorderGridRow(),
                    const SizedBox(height: Spacing.xl),
                    const EditProfileAiSection(),
                    const SizedBox(height: Spacing.xl),

                    if (generalError != null)
                      Padding(
                        padding: const EdgeInsets.only(bottom: Spacing.md),
                        child: Text(
                          generalError,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            color: FluxColors.error,
                            fontSize: 13,
                          ),
                        ),
                      ),

                    FluxButton(
                      label: 'Save Changes',
                      isLoading: state.isUpdating,
                      onTap: _submit,
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
