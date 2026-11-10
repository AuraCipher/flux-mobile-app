/// Single source of truth for the NEW-password policy, shared by the
/// signup, password-reset and change-password validators and by the
/// FluxPasswordRequirements checklist widget.
///
/// Fields that confirm an EXISTING password (login, verify-email,
/// delete-account, recover) deliberately don't use this class — the policy
/// only applies where a new password is created.
///
/// Keep in sync with backend/src/validators/password.validator.ts and
/// web/lib/password-policy.ts.
class PasswordPolicy {
  PasswordPolicy._();

  static final _upper = RegExp(r'[A-Z]');
  static final _lower = RegExp(r'[a-z]');
  static final _digit = RegExp(r'[0-9]');
  static final _special = RegExp(r'[^a-zA-Z0-9]');

  /// The first unmet requirement as a validator message, or null when the
  /// password satisfies the whole policy.
  static String? firstError(String password) {
    if (password.length < 8) return 'Password must be at least 8 characters';
    if (!_upper.hasMatch(password)) return 'Must contain an uppercase letter';
    if (!_lower.hasMatch(password)) return 'Must contain a lowercase letter';
    if (!_digit.hasMatch(password)) return 'Must contain a digit';
    if (!_special.hasMatch(password)) {
      return 'Must contain a special character';
    }
    return null;
  }

  /// True when [password] meets every requirement.
  static bool isSatisfied(String password) => firstError(password) == null;

  /// One (label, met) row per requirement, in policy order — the exact
  /// shape FluxPasswordRequirements renders.
  static List<(String, bool)> requirements(String password) => [
        ('8+ characters', password.length >= 8),
        ('Uppercase letter', _upper.hasMatch(password)),
        ('Lowercase letter', _lower.hasMatch(password)),
        ('Number', _digit.hasMatch(password)),
        ('Special character', _special.hasMatch(password)),
      ];
}
