import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../app/colors.dart';
import '../../../../app/spacing.dart';
import '../../../../shared/profile_validation.dart';
import '../../providers/profile_provider.dart';
import '../../services/auth_api_service.dart';
import '../widgets/auth_scaffold.dart';
import '../widgets/flux_button.dart';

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

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(profileProvider);
    final baseline = _baseline;

    if (baseline == null) {
      return const AuthScaffold(
        title: 'Edit Profile',
        child: Center(child: Text('No profile data')),
      );
    }

    final inputBorder = OutlineInputBorder(borderRadius: BorderRadius.circular(6));

    InputDecoration decoration(String hintText, String? error) {
      return InputDecoration(
        hintText: hintText,
        filled: true,
        fillColor: FluxColors.card,
        border: inputBorder,
        enabledBorder: inputBorder.copyWith(
          borderSide: const BorderSide(color: FluxColors.borderDark),
        ),
        errorBorder: inputBorder.copyWith(
          borderSide: const BorderSide(color: FluxColors.error),
        ),
        focusedErrorBorder: inputBorder.copyWith(
          borderSide: const BorderSide(color: FluxColors.error, width: 1.5),
        ),
        errorText: error,
        errorStyle: const TextStyle(color: FluxColors.error, fontSize: 12),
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

    return AuthScaffold(
      title: 'Edit Profile',
      subtitle: 'Update your profile information',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextField(
            controller: _displayNameCtrl,
            decoration: decoration(
              ' Display name',
              _fieldErrors['displayName'],
            ),
            textInputAction: TextInputAction.next,
            onChanged: (_) => _onChanged('displayName'),
          ),
          const SizedBox(height: Spacing.lg),
          TextField(
            controller: _usernameCtrl,
            decoration: decoration(
              ' Username',
              _fieldErrors['username'] ?? serverUsernameError,
            ),
            textInputAction: TextInputAction.next,
            onChanged: (_) => _onChanged('username'),
          ),
          const SizedBox(height: Spacing.lg),
          TextField(
            controller: _bioCtrl,
            decoration: decoration(' Bio', _fieldErrors['bio']),
            textInputAction: TextInputAction.next,
            maxLines: 3,
            onChanged: (_) => _onChanged('bio'),
          ),
          const SizedBox(height: Spacing.lg),
          TextField(
            controller: _avatarCtrl,
            decoration: decoration(' Avatar URL', _fieldErrors['avatarUrl']),
            keyboardType: TextInputType.url,
            textInputAction: TextInputAction.done,
            onChanged: (_) => _onChanged('avatarUrl'),
          ),
          const SizedBox(height: Spacing.xl),

          if (generalError != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 16),
              child: Text(generalError,
                  style: const TextStyle(color: FluxColors.error, fontSize: 13),
                  textAlign: TextAlign.center),
            ),

          FluxButton(
            label: 'Save Changes',
            isLoading: state.isUpdating,
            onTap: _submit,
          ),
        ],
      ),
    );
  }
}
