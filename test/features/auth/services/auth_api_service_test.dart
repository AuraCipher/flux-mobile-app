import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:dio/dio.dart';
import 'package:flux/core/network/api_exception.dart';
import 'package:flux/features/auth/services/auth_api_service.dart';

class MockDio extends Mock implements Dio {}

void main() {
  late MockDio mockDio;
  late AuthApiService service;

  setUp(() {
    mockDio = MockDio();
    service = AuthApiService(mockDio);
  });

  group('AuthApiService', () {
    test('login returns LoginResponse on success', () async {
      when(() => mockDio.post(
            any(),
            data: any(named: 'data'),
          )).thenAnswer((_) async => Response(
            requestOptions: RequestOptions(path: '/auth/login'),
            statusCode: 200,
            data: {
              'data': {
                'accessToken': 'token-123',
                'user': {
                  'id': 'user-1',
                  'email': 'test@flux.test',
                  'username': 'testuser',
                  'displayName': 'Test User',
                  'isVerified': true,
                  'createdAt': '2026-01-01T00:00:00.000Z',
                },
              },
            },
          ));

      final result = await service.login('test@flux.test', 'password123');

      expect(result.accessToken, 'token-123');
      expect(result.user.email, 'test@flux.test');
      expect(result.user.username, 'testuser');
    });

    test('login throws ApiException on failure', () async {
      when(() => mockDio.post(
            any(),
            data: any(named: 'data'),
          )).thenThrow(DioException(
            requestOptions: RequestOptions(path: '/auth/login'),
            response: Response(
              requestOptions: RequestOptions(path: '/auth/login'),
              statusCode: 401,
              data: {'error': 'Invalid credentials', 'code': 'INVALID_CREDENTIALS'},
            ),
            type: DioExceptionType.badResponse,
          ));

      expect(
        () => service.login('test@flux.test', 'wrong'),
        throwsA(isA<ApiException>()),
      );
    });

    test('getProfile returns UserProfile', () async {
      when(() => mockDio.get(any())).thenAnswer((_) async => Response(
            requestOptions: RequestOptions(path: '/auth/profile'),
            statusCode: 200,
            data: {
              'data': {
                'id': 'user-1',
                'email': 'test@flux.test',
                'username': 'testuser',
                'displayName': 'Test User',
                'isVerified': true,
                'createdAt': '2026-01-01T00:00:00.000Z',
              },
            },
          ));

      final profile = await service.getProfile();

      expect(profile.id, 'user-1');
      expect(profile.email, 'test@flux.test');
      expect(profile.username, 'testuser');
    });

    test('changePassword calls POST /auth/change-password', () async {
      when(() => mockDio.post(
            any(),
            data: any(named: 'data'),
          )).thenAnswer((_) async => Response(
            requestOptions: RequestOptions(path: '/auth/change-password'),
            statusCode: 200,
            data: {'data': {'message': 'Password changed'}},
          ));

      await service.changePassword('Old1', 'New1');

      verify(() => mockDio.post(
            '/auth/change-password',
            data: {
              'currentPassword': 'Old1',
              'newPassword': 'New1',
            },
          )).called(1);
    });

    test('updateProfile sends only non-null fields', () async {
      when(() => mockDio.put(
            any(),
            data: any(named: 'data'),
          )).thenAnswer((_) async => Response(
            requestOptions: RequestOptions(path: '/auth/profile'),
            statusCode: 200,
            data: {
              'data': {
                'id': 'user-1',
                'email': 'test@flux.test',
                'username': 'testuser',
                'displayName': 'New Name',
                'isVerified': true,
                'createdAt': '2026-01-01T00:00:00.000Z',
              },
            },
          ));

      await service.updateProfile(displayName: 'New Name');

      verify(() => mockDio.put(
            '/auth/profile',
            data: {'displayName': 'New Name'},
          )).called(1);
    });

    test('validateResetToken returns true for valid token', () async {
      when(() => mockDio.get(
            any(),
            queryParameters: any(named: 'queryParameters'),
          )).thenAnswer((_) async => Response(
            requestOptions: RequestOptions(path: '/auth/reset-password/validate'),
            statusCode: 200,
            data: {'data': {'valid': true}},
          ));

      final result = await service.validateResetToken('valid-token');

      expect(result, isTrue);
    });

    test('validateResetToken returns false for invalid token', () async {
      when(() => mockDio.get(
            any(),
            queryParameters: any(named: 'queryParameters'),
          )).thenAnswer((_) async => Response(
            requestOptions: RequestOptions(path: '/auth/reset-password/validate'),
            statusCode: 200,
            data: {'data': {'valid': false}},
          ));

      final result = await service.validateResetToken('invalid-token');

      expect(result, isFalse);
    });

    test('validateResetToken returns false on error', () async {
      when(() => mockDio.get(
            any(),
            queryParameters: any(named: 'queryParameters'),
          )).thenThrow(DioException(
            requestOptions: RequestOptions(path: '/auth/reset-password/validate'),
            type: DioExceptionType.connectionError,
          ));

      final result = await service.validateResetToken('any-token');

      expect(result, isFalse);
    });
  });
}
