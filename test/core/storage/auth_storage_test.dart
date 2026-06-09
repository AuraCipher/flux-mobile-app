import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:mocktail/mocktail.dart';
import 'package:flux/core/storage/auth_storage.dart';
import 'package:flux/core/storage/secure_storage.dart';

class MockFlutterSecureStorage extends Mock implements FlutterSecureStorage {}

void main() {
  late MockFlutterSecureStorage mockStorage;
  late SecureStorage secureStorage;
  late AuthStorage authStorage;

  setUp(() {
    mockStorage = MockFlutterSecureStorage();
    secureStorage = SecureStorage(mockStorage);
    authStorage = AuthStorage(secureStorage);
  });

  group('AuthStorage', () {
    test('saveTokens stores access and refresh tokens', () async {
      when(() => mockStorage.write(
            key: any(named: 'key'),
            value: any(named: 'value'),
          )).thenAnswer((_) async => ());

      await authStorage.saveTokens(
        accessToken: 'test-access-token',
        refreshToken: 'test-refresh-token',
      );

      verify(() => mockStorage.write(
            key: 'auth_access_token',
            value: 'test-access-token',
          )).called(1);
      verify(() => mockStorage.write(
            key: 'auth_refresh_token',
            value: 'test-refresh-token',
          )).called(1);
    });

    test('accessToken returns saved token', () async {
      when(() => mockStorage.read(key: 'auth_access_token'))
          .thenAnswer((_) async => 'stored-access-token');

      final token = await authStorage.accessToken;

      expect(token, 'stored-access-token');
    });

    test('refreshToken returns saved token', () async {
      when(() => mockStorage.read(key: 'auth_refresh_token'))
          .thenAnswer((_) async => 'stored-refresh-token');

      final token = await authStorage.refreshToken;

      expect(token, 'stored-refresh-token');
    });

    test('accessToken returns null when no token stored', () async {
      when(() => mockStorage.read(key: 'auth_access_token'))
          .thenAnswer((_) async => null);

      final token = await authStorage.accessToken;

      expect(token, isNull);
    });

    test('clear removes all auth keys', () async {
      when(() => mockStorage.delete(key: any(named: 'key')))
          .thenAnswer((_) async => '');

      await authStorage.clear();

      verify(() => mockStorage.delete(key: 'auth_access_token')).called(1);
      verify(() => mockStorage.delete(key: 'auth_refresh_token')).called(1);
      verify(() => mockStorage.delete(key: 'auth_user_data')).called(1);
    });

    test('saveUserData stores encoded JSON', () async {
      when(() => mockStorage.write(
            key: any(named: 'key'),
            value: any(named: 'value'),
          )).thenAnswer((_) async => ());

      await authStorage.saveUserData({'id': '1', 'email': 'test@flux.test'});

      verify(() => mockStorage.write(
            key: 'auth_user_data',
            value: '{"id":"1","email":"test@flux.test"}',
          )).called(1);
    });

    test('userData returns decoded JSON', () async {
      when(() => mockStorage.read(key: 'auth_user_data'))
          .thenAnswer((_) async => '{"id":"1","email":"test@flux.test"}');

      final data = await authStorage.userData;

      expect(data, {'id': '1', 'email': 'test@flux.test'});
    });

    test('userData returns null when not cached', () async {
      when(() => mockStorage.read(key: 'auth_user_data'))
          .thenAnswer((_) async => null);

      final data = await authStorage.userData;

      expect(data, isNull);
    });
  });
}
