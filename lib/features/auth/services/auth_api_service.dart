import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/network/api_client.dart';
import '../../../core/network/api_exception.dart';

// --- Response Models ---

class LoginResponse {
  final String accessToken;
  final UserProfile user;

  LoginResponse({required this.accessToken, required this.user});

  factory LoginResponse.fromJson(Map<String, dynamic> json) {
    return LoginResponse(
      accessToken: json['accessToken'] as String,
      user: UserProfile.fromJson(json['user'] as Map<String, dynamic>),
    );
  }
}

class UserProfile {
  final String id;
  final String email;
  final String username;
  final String? displayName;
  final String? avatarUrl;
  final String? bio;
  final bool isVerified;
  final DateTime createdAt;

  UserProfile({
    required this.id,
    required this.email,
    required this.username,
    this.displayName,
    this.avatarUrl,
    this.bio,
    required this.isVerified,
    required this.createdAt,
  });

  factory UserProfile.fromJson(Map<String, dynamic> json) {
    return UserProfile(
      id: json['id'] as String,
      email: json['email'] as String,
      username: json['username'] as String,
      displayName: json['displayName'] as String?,
      avatarUrl: json['avatarUrl'] as String?,
      bio: json['bio'] as String?,
      isVerified: json['isVerified'] as bool? ?? false,
      createdAt: DateTime.parse(json['createdAt'] as String),
    );
  }
}

// --- Service ---

class AuthApiService {
  final Dio _dio;

  AuthApiService(this._dio);

  /// The dio client deliberately accepts every status below 500 (so the 401
  /// refresh can run in onResponse), which means 4xx responses arrive as
  /// normal results. Every method must check the status itself — a 409 or
  /// 400 body is not a success.
  void _ensureOk(Response response) {
    final status = response.statusCode ?? 0;
    if (status < 400) return;
    final data =
        response.data is Map ? response.data as Map<String, dynamic> : null;
    var message = data?['error'] as String? ?? 'Request failed';
    // zod VALIDATION_ERROR bodies carry `details: [{path, message}]` —
    // surfacing the first issue ("Username must be at least 3 characters")
    // beats showing the bare "Validation error" label.
    final details = data?['details'];
    if (details is List && details.isNotEmpty) {
      final first = details.first;
      if (first is Map && first['message'] is String) {
        message = first['message'] as String;
      }
    }
    throw ApiException(
      message: message,
      statusCode: status,
      code: data?['code'] as String?,
      field: data?['field'] as String?,
    );
  }

  Future<LoginResponse> login(String login, String password) async {
    try {
      final response = await _dio.post('/auth/login', data: {
        'login': login,
        'password': password,
      });
      _ensureOk(response);
      return LoginResponse.fromJson(
          response.data['data'] as Map<String, dynamic>);
    } on DioException catch (e) {
      throw e.error ?? const ApiException(message: 'Login failed');
    }
  }

  Future<void> signup({
    required String email,
    required String username,
    required String password,
  }) async {
    try {
      final response = await _dio.post('/auth/signup', data: {
        'email': email,
        'username': username,
        'password': password,
      });
      _ensureOk(response);
    } on DioException catch (e) {
      throw e.error ?? const ApiException(message: 'Signup failed');
    }
  }

  Future<void> forgotPassword(String email) async {
    try {
      final response =
          await _dio.post('/auth/forgot-password', data: {'email': email});
      _ensureOk(response);
    } on DioException catch (e) {
      throw e.error ?? const ApiException(message: 'Request failed');
    }
  }

  Future<void> resendVerification(String email) async {
    try {
      final response =
          await _dio.post('/auth/resend-verification', data: {'email': email});
      _ensureOk(response);
    } on DioException catch (e) {
      throw e.error ?? const ApiException(message: 'Failed to resend verification');
    }
  }

  Future<void> resetPassword(String token, String password) async {
    try {
      final response = await _dio.post('/auth/reset-password', data: {
        'token': token,
        'password': password,
      });
      _ensureOk(response);
    } on DioException catch (e) {
      throw e.error ?? const ApiException(message: 'Password reset failed');
    }
  }

  Future<bool> validateResetToken(String token) async {
    try {
      final response = await _dio.get(
        '/auth/reset-password/validate',
        queryParameters: {'token': token},
      );
      _ensureOk(response);
      final data = response.data['data'] as Map<String, dynamic>;
      return data['valid'] as bool? ?? false;
    } on ApiException {
      return false;
    } on DioException {
      return false;
    }
  }

  Future<UserProfile> getProfile() async {
    try {
      final response = await _dio.get('/auth/profile');
      _ensureOk(response);
      return UserProfile.fromJson(
          response.data['data'] as Map<String, dynamic>);
    } on DioException catch (e) {
      throw e.error ?? const ApiException(message: 'Failed to load profile');
    }
  }

  Future<UserProfile> updateProfile({
    String? displayName,
    String? username,
    String? avatarUrl,
    String? bio,
  }) async {
    try {
      final body = <String, dynamic>{};
      if (displayName != null) body['displayName'] = displayName;
      if (username != null) body['username'] = username;
      if (avatarUrl != null) body['avatarUrl'] = avatarUrl;
      if (bio != null) body['bio'] = bio;

      final response = await _dio.put('/auth/profile', data: body);
      _ensureOk(response);
      return UserProfile.fromJson(
          response.data['data'] as Map<String, dynamic>);
    } on DioException catch (e) {
      throw e.error ??
          const ApiException(message: 'Failed to update profile');
    }
  }

  Future<void> changePassword(
      String currentPassword, String newPassword) async {
    try {
      final response = await _dio.post('/auth/change-password', data: {
        'currentPassword': currentPassword,
        'newPassword': newPassword,
      });
      _ensureOk(response);
    } on DioException catch (e) {
      throw e.error ??
          const ApiException(message: 'Failed to change password');
    }
  }

  Future<void> deleteAccount(String password) async {
    try {
      final response =
          await _dio.delete('/auth/profile', data: {'password': password});
      _ensureOk(response);
    } on DioException catch (e) {
      throw e.error ??
          const ApiException(message: 'Failed to delete account');
    }
  }

  Future<void> logout() async {
    try {
      await _dio.post('/auth/logout');
    } on DioException {
      // Best-effort
    }
  }
}

// --- Provider ---

final authApiServiceProvider = Provider<AuthApiService>((ref) {
  final dio = ref.watch(dioProvider);
  return AuthApiService(dio);
});
