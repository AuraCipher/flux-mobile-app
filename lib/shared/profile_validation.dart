/// Shared profile-field validation rules — the mobile mirror of the
/// backend's single source (`backend/src/validators/profile-fields.ts`),
/// which backs BOTH signup (`auth.validator.ts`) and profile update
/// (`profile.validator.ts`).
///
/// Approved rules (Task 02):
///   username     3–30 chars, letters (a-z, A-Z), digits, underscores
///   displayName  1–50 chars
///   bio          ≤ 500 chars
///   avatarUrl    ≤ 500 chars, valid HTTP or HTTPS URL
///
/// Changing a rule here must be reflected in the backend mirrors (and the
/// signup provider's inline checks, which already match these values).
class ProfileValidation {
  ProfileValidation._();

  static const int usernameMin = 3;
  static const int usernameMax = 30;
  static final RegExp usernamePattern = RegExp(r'^[a-zA-Z0-9_]+$');

  static const int displayNameMin = 1;
  static const int displayNameMax = 50;

  static const int bioMax = 500;

  static const int avatarUrlMax = 500;

  /// Username rule. The field is required when editing a profile: an empty
  /// value is an error (the profile always has a username to preserve).
  static String? usernameError(String? raw) {
    final value = raw?.trim() ?? '';
    if (value.isEmpty) return 'Username is required';
    if (value.length < usernameMin) {
      return 'Username must be at least $usernameMin characters';
    }
    if (value.length > usernameMax) {
      return 'Username must be at most $usernameMax characters';
    }
    if (!usernamePattern.hasMatch(value)) {
      return 'Username can only contain letters, numbers, and underscores';
    }
    return null;
  }

  /// Display name rule. [isRequired] reflects the API contract: the update
  /// endpoint accepts 1–50 chars and cannot clear the field, so clearing a
  /// previously-set name is rejected client-side instead of sent.
  static String? displayNameError(String? raw, {required bool isRequired}) {
    final value = raw?.trim() ?? '';
    if (value.isEmpty) {
      return isRequired ? "Display name can't be empty" : null;
    }
    if (value.length > displayNameMax) {
      return 'Display name must be at most $displayNameMax characters';
    }
    return null;
  }

  /// Bio rule. Clearing the bio with an empty value is permitted by the
  /// API contract (empty string is within the length rule).
  static String? bioError(String? raw) {
    final value = raw?.trim() ?? '';
    if (value.length > bioMax) {
      return 'Bio must be at most $bioMax characters';
    }
    return null;
  }

  /// Avatar URL rule. Only well-formed absolute HTTP or HTTPS URLs are
  /// accepted — `javascript:`, `data:`, relative paths and other schemes
  /// are rejected before any request is made. An empty value is allowed
  /// (the API contract cannot clear the stored URL; an empty field is
  /// treated as "no change").
  static String? avatarUrlError(String? raw) {
    final value = raw?.trim() ?? '';
    if (value.isEmpty) return null;
    if (value.length > avatarUrlMax) {
      return 'Avatar URL must be at most $avatarUrlMax characters';
    }
    if (value.contains(RegExp(r'\s'))) {
      return 'Enter a valid HTTP or HTTPS URL';
    }
    final uri = Uri.tryParse(value);
    if (uri == null || !uri.hasScheme) {
      return 'Enter a valid HTTP or HTTPS URL';
    }
    // Scheme check before host check: `javascript:alert(1)` parses with an
    // empty host and a hostile scheme — the scheme is the actionable error.
    if (uri.scheme != 'http' && uri.scheme != 'https') {
      return 'Only HTTP and HTTPS URLs are supported';
    }
    if (uri.host.isEmpty) {
      return 'Enter a valid HTTP or HTTPS URL';
    }
    return null;
  }
}
