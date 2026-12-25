import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:share_plus/share_plus.dart';

/// Abstraction over the platform share sheet so widget tests can inject a
/// fake instead of invoking the native dialog.
abstract class ProfileSharer {
  Future<void> shareProfile({
    required String displayName,
    required String username,
    required String profileUrl,
  });
}

/// Native implementation backed by `share_plus` (Android ACTION_SEND /
/// iOS UIActivityViewController). The shared text always carries the
/// display name, the @username and the backend-built profile link.
class NativeProfileSharer implements ProfileSharer {
  @override
  Future<void> shareProfile({
    required String displayName,
    required String username,
    required String profileUrl,
  }) async {
    final text = 'Connect with $displayName (@$username) on Flux:\n'
        '$profileUrl';
    await SharePlus.instance.share(
      ShareParams(text: text, subject: '$displayName on Flux'),
    );
  }
}

final profileSharerProvider = Provider<ProfileSharer>(
  (ref) => NativeProfileSharer(),
);
