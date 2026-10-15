import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Provider for FlutterSecureStorage instance.
final secureStorageProvider = Provider<FlutterSecureStorage>((ref) {
  return const FlutterSecureStorage(
    aOptions: AndroidOptions(encryptedSharedPreferences: false),
  );
});

/// Typed wrapper around FlutterSecureStorage.
///
/// The [storage] parameter allows injection of a custom storage backend
/// (e.g. in-memory map for testing).
class SecureStorage {
  final FlutterSecureStorage _storage;

  SecureStorage(this._storage);

  Future<String?> read(String key) => _storage.read(key: key);
  Future<void> write(String key, String value) =>
      _storage.write(key: key, value: value);
  Future<void> delete(String key) => _storage.delete(key: key);
  Future<void> clear() => _storage.deleteAll();
}
