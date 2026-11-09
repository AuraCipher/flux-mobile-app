import 'package:dio/dio.dart';

/// Typed API exception with structured error details from the backend.
class ApiException implements Exception {
  final String message;
  final int? statusCode;
  final String? code;
  /// Offending field for field-level conflicts (e.g. signup 409 bodies carry
  /// `field: 'email' | 'username'`).
  final String? field;
  final Map<String, dynamic>? details;

  const ApiException({
    required this.message,
    this.statusCode,
    this.code,
    this.field,
    this.details,
  });

  bool get isAuthError => statusCode == 401;
  bool get isForbidden => statusCode == 403;
  bool get isNotFound => statusCode == 404;
  bool get isConflict => statusCode == 409;
  bool get isValidationError => statusCode == 400;
  bool get isRateLimited => statusCode == 429;
  bool get isServerError => statusCode != null && statusCode! >= 500;

  factory ApiException.fromDioException(DioException error) {
    if (error.response?.data is Map) {
      final data = error.response!.data as Map<String, dynamic>;
      return ApiException(
        message: data['error'] as String? ?? 'An unexpected error occurred',
        statusCode: error.response?.statusCode,
        code: data['code'] as String?,
        field: data['field'] as String?,
        details: data['details'] as Map<String, dynamic>?,
      );
    }

    if (error.type == DioExceptionType.connectionTimeout ||
        error.type == DioExceptionType.sendTimeout ||
        error.type == DioExceptionType.receiveTimeout) {
      return const ApiException(
        message: 'Connection timed out. Please check your internet connection.',
        code: 'TIMEOUT',
      );
    }

    if (error.type == DioExceptionType.connectionError) {
      return const ApiException(
        message: 'Unable to connect to server. Please try again.',
        code: 'CONNECTION_ERROR',
      );
    }

    return ApiException(
      message: error.message ?? 'An unexpected network error occurred',
      code: 'NETWORK_ERROR',
    );
  }

  @override
  String toString() => 'ApiException($statusCode, $code): $message';
}
