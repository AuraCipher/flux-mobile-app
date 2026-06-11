import 'package:flutter_test/flutter_test.dart';
import 'package:flux/core/network/api_exception.dart';

void main() {
  group('ApiException', () {
    test('isServerError returns false when statusCode is null', () {
      const e = ApiException(message: 'test');
      expect(e.isServerError, isFalse);
    });

    test('isServerError returns true for 500+', () {
      const e = ApiException(message: 'err', statusCode: 503);
      expect(e.isServerError, isTrue);
      expect(e.isAuthError, isFalse);
    });

    test('isRateLimited returns true for 429', () {
      const e = ApiException(message: 'too many', statusCode: 429);
      expect(e.isRateLimited, isTrue);
    });

    test('isAuthError returns true for 401', () {
      const e = ApiException(message: 'unauth', statusCode: 401);
      expect(e.isAuthError, isTrue);
    });

    test('isNotFound returns true for 404', () {
      const e = ApiException(message: 'gone', statusCode: 404);
      expect(e.isNotFound, isTrue);
    });

    test('isValidationError returns true for 400', () {
      const e = ApiException(message: 'bad', statusCode: 400);
      expect(e.isValidationError, isTrue);
    });

    test('toString includes statusCode and code', () {
      const e = ApiException(message: 'err', statusCode: 409, code: 'CONFLICT');
      expect(e.toString(), contains('409'));
      expect(e.toString(), contains('CONFLICT'));
    });

    test('handles null details', () {
      const e = ApiException(message: 'test', statusCode: 400, code: 'BAD');
      expect(e.details, isNull);
    });
  });
}
