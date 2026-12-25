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

/// A curated profile link (Task 05). Persisted server-side and shown on both
/// the private and the shareable public profile.
class ProfileLink {
  final String id;
  final String title;
  final String url;

  ProfileLink({required this.id, required this.title, required this.url});

  factory ProfileLink.fromJson(Map<String, dynamic> json) {
    return ProfileLink(
      id: json['id'] as String,
      title: json['title'] as String,
      url: json['url'] as String,
    );
  }
}

/// A profile banner ("Add music, profiles and more."). [kind] is one of
/// `music`, `profile`, `other`.
class ProfileBanner {
  final String id;
  final String kind;
  final String title;
  final String url;

  ProfileBanner({
    required this.id,
    required this.kind,
    required this.title,
    required this.url,
  });

  factory ProfileBanner.fromJson(Map<String, dynamic> json) {
    return ProfileBanner(
      id: json['id'] as String,
      kind: json['kind'] as String,
      title: json['title'] as String,
      url: json['url'] as String,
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

  /// Task 05 additions — all optional/defaulted so older fixtures and
  /// cached payloads keep parsing.
  final String? gender;
  final bool aiGeneratedProfile;
  final List<ProfileLink> links;
  final List<ProfileBanner> banners;

  /// Canonical shareable URL built by the backend (never hardcoded here).
  final String? profileUrl;

  UserProfile({
    required this.id,
    required this.email,
    required this.username,
    this.displayName,
    this.avatarUrl,
    this.bio,
    required this.isVerified,
    required this.createdAt,
    this.gender,
    this.aiGeneratedProfile = false,
    this.links = const [],
    this.banners = const [],
    this.profileUrl,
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
      gender: json['gender'] as String?,
      aiGeneratedProfile: json['aiGeneratedProfile'] as bool? ?? false,
      links: (json['links'] as List<dynamic>? ?? const [])
          .map((e) => ProfileLink.fromJson(e as Map<String, dynamic>))
          .toList(growable: false),
      banners: (json['banners'] as List<dynamic>? ?? const [])
          .map((e) => ProfileBanner.fromJson(e as Map<String, dynamic>))
          .toList(growable: false),
      profileUrl: json['profileUrl'] as String?,
    );
  }

  /// Copy helper for the Task 05 extras. Gender is only ever set (never
  /// cleared), so a null argument means "keep the current value".
  UserProfile copyWith({
    String? gender,
    bool? aiGeneratedProfile,
    List<ProfileLink>? links,
    List<ProfileBanner>? banners,
    String? profileUrl,
  }) {
    return UserProfile(
      id: id,
      email: email,
      username: username,
      displayName: displayName,
      avatarUrl: avatarUrl,
      bio: bio,
      isVerified: isVerified,
      createdAt: createdAt,
      gender: gender ?? this.gender,
      aiGeneratedProfile: aiGeneratedProfile ?? this.aiGeneratedProfile,
      links: links ?? this.links,
      banners: banners ?? this.banners,
      profileUrl: profileUrl ?? this.profileUrl,
    );
  }
}

/// Public, shareable profile returned by `GET /api/profiles/:username`.
/// Deliberately has no email/id/gender/AI-label fields.
class PublicProfile {
  final String username;
  final String? displayName;
  final String? avatarUrl;
  final String? bio;
  final bool isVerified;
  final List<ProfileLink> links;
  final List<ProfileBanner> banners;

  PublicProfile({
    required this.username,
    this.displayName,
    this.avatarUrl,
    this.bio,
    required this.isVerified,
    this.links = const [],
    this.banners = const [],
  });

  factory PublicProfile.fromJson(Map<String, dynamic> json) {
    return PublicProfile(
      username: json['username'] as String,
      displayName: json['displayName'] as String?,
      avatarUrl: json['avatarUrl'] as String?,
      bio: json['bio'] as String?,
      isVerified: json['isVerified'] as bool? ?? false,
      links: (json['links'] as List<dynamic>? ?? const [])
          .map((e) => ProfileLink.fromJson(e as Map<String, dynamic>))
          .toList(growable: false),
      banners: (json['banners'] as List<dynamic>? ?? const [])
          .map((e) => ProfileBanner.fromJson(e as Map<String, dynamic>))
          .toList(growable: false),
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
    String? gender,
    bool? aiGeneratedProfile,
  }) async {
    try {
      final body = <String, dynamic>{};
      if (displayName != null) body['displayName'] = displayName;
      if (username != null) body['username'] = username;
      if (avatarUrl != null) body['avatarUrl'] = avatarUrl;
      if (bio != null) body['bio'] = bio;
      if (gender != null) body['gender'] = gender;
      if (aiGeneratedProfile != null) {
        body['aiGeneratedProfile'] = aiGeneratedProfile;
      }

      final response = await _dio.put('/auth/profile', data: body);
      _ensureOk(response);
      return UserProfile.fromJson(
          response.data['data'] as Map<String, dynamic>);
    } on DioException catch (e) {
      throw e.error ??
          const ApiException(message: 'Failed to update profile');
    }
  }

  // --- Task 05 — profile links ---

  Future<ProfileLink> createLink({
    required String title,
    required String url,
  }) async {
    try {
      final response = await _dio.post('/auth/profile/links',
          data: {'title': title, 'url': url});
      _ensureOk(response);
      return ProfileLink.fromJson(
          response.data['data'] as Map<String, dynamic>);
    } on DioException catch (e) {
      throw e.error ?? const ApiException(message: 'Failed to add link');
    }
  }

  Future<ProfileLink> updateLink(
    String id, {
    String? title,
    String? url,
  }) async {
    try {
      final body = <String, dynamic>{};
      if (title != null) body['title'] = title;
      if (url != null) body['url'] = url;

      final response =
          await _dio.put('/auth/profile/links/$id', data: body);
      _ensureOk(response);
      return ProfileLink.fromJson(
          response.data['data'] as Map<String, dynamic>);
    } on DioException catch (e) {
      throw e.error ?? const ApiException(message: 'Failed to update link');
    }
  }

  Future<void> deleteLink(String id) async {
    try {
      final response = await _dio.delete('/auth/profile/links/$id');
      _ensureOk(response);
    } on DioException catch (e) {
      throw e.error ?? const ApiException(message: 'Failed to remove link');
    }
  }

  // --- Task 05 — profile banners ---

  Future<ProfileBanner> createBanner({
    required String kind,
    required String title,
    required String url,
  }) async {
    try {
      final response = await _dio.post('/auth/profile/banners',
          data: {'kind': kind, 'title': title, 'url': url});
      _ensureOk(response);
      return ProfileBanner.fromJson(
          response.data['data'] as Map<String, dynamic>);
    } on DioException catch (e) {
      throw e.error ?? const ApiException(message: 'Failed to add banner');
    }
  }

  Future<ProfileBanner> updateBanner(
    String id, {
    String? kind,
    String? title,
    String? url,
  }) async {
    try {
      final body = <String, dynamic>{};
      if (kind != null) body['kind'] = kind;
      if (title != null) body['title'] = title;
      if (url != null) body['url'] = url;

      final response =
          await _dio.put('/auth/profile/banners/$id', data: body);
      _ensureOk(response);
      return ProfileBanner.fromJson(
          response.data['data'] as Map<String, dynamic>);
    } on DioException catch (e) {
      throw e.error ??
          const ApiException(message: 'Failed to update banner');
    }
  }

  Future<void> deleteBanner(String id) async {
    try {
      final response = await _dio.delete('/auth/profile/banners/$id');
      _ensureOk(response);
    } on DioException catch (e) {
      throw e.error ?? const ApiException(message: 'Failed to remove banner');
    }
  }

  // --- Task 05 — public (shareable) profile ---

  Future<PublicProfile> getPublicProfile(String username) async {
    try {
      final response = await _dio.get('/api/profiles/$username');
      _ensureOk(response);
      return PublicProfile.fromJson(
          response.data['data'] as Map<String, dynamic>);
    } on DioException catch (e) {
      throw e.error ??
          const ApiException(message: 'Failed to load profile');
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
