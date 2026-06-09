import 'package:flutter_test/flutter_test.dart';
import 'package:dio/dio.dart';
import 'package:flux/core/network/api_exception.dart';

void main() {
  group('ApiException', () {
    test('fromDioException parses structured error response', () {
      final response = Response(
        requestOptions: RequestOptions(path: '/test'),
        statusCode: 400,
        data: {
          'error': 'Invalid input',
          'code': 'VALIDATION_ERROR',
          'details': {'field': 'email'},
        },
      );
      final dioError = DioException(
        requestOptions: RequestOptions(path: '/test'),
        response: response,
        type: DioExceptionType.badResponse,
      );

      final apiError = ApiException.fromDioException(dioError);

      expect(apiError.message, 'Invalid input');
      expect(apiError.statusCode, 400);
      expect(apiError.code, 'VALIDATION_ERROR');
      expect(apiError.details, {'field': 'email'});
    });

    test('fromDioException handles timeout', () {
      final dioError = DioException(
        requestOptions: RequestOptions(path: '/test'),
        type: DioExceptionType.connectionTimeout,
      );

      final apiError = ApiException.fromDioException(dioError);

      expect(apiError.message, contains('timed out'));
      expect(apiError.code, 'TIMEOUT');
    });

    test('fromDioException handles connection error', () {
      final dioError = DioException(
        requestOptions: RequestOptions(path: '/test'),
        type: DioExceptionType.connectionError,
      );

      final apiError = ApiException.fromDioException(dioError);

      expect(apiError.message, contains('Unable to connect'));
      expect(apiError.code, 'CONNECTION_ERROR');
    });

    test('fromDioException handles generic error', () {
      final dioError = DioException(
        requestOptions: RequestOptions(path: '/test'),
        type: DioExceptionType.unknown,
        message: 'Something went wrong',
      );

      final apiError = ApiException.fromDioException(dioError);

      expect(apiError.message, 'Something went wrong');
      expect(apiError.code, 'NETWORK_ERROR');
    });

    test('isAuthError returns true for 401', () {
      const error = ApiException(message: 'Unauthorized', statusCode: 401);
      expect(error.isAuthError, isTrue);
      expect(error.isValidationError, isFalse);
    });

    test('isRateLimited returns true for 429', () {
      const error = ApiException(message: 'Too many', statusCode: 429);
      expect(error.isRateLimited, isTrue);
    });

    test('isServerError returns true for 5xx', () {
      const error = ApiException(message: 'Server error', statusCode: 500);
      expect(error.isServerError, isTrue);
    });

    test('toString includes status code and code', () {
      const error = ApiException(
        message: 'Not found',
        statusCode: 404,
        code: 'NOT_FOUND',
      );
      expect(error.toString(), contains('404'));
      expect(error.toString(), contains('NOT_FOUND'));
      expect(error.toString(), contains('Not found'));
    });
  });
}
