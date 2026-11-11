import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:flux/core/network/auth_interceptor.dart';
import 'package:flux/core/network/error_interceptor.dart';
import 'package:flux/core/network/refresh_coordinator.dart';
import 'package:flux/core/storage/auth_storage.dart';
import 'package:flux/core/storage/secure_storage.dart';
import 'package:flux/features/auth/providers/auth_repository.dart';

class MockFlutterSecureStorage extends Mock implements FlutterSecureStorage {}

/// Deterministic in-memory HTTP stub — no network, no sleeps.
class ScriptedAdapter implements HttpClientAdapter {
  ScriptedAdapter(this.handler);

  final Future<ResponseBody> Function(RequestOptions options) handler;
  final List<RecordedRequest> calls = [];

  @override
  Future<ResponseBody> fetch(RequestOptions options,
      Stream<Uint8List>? requestStream, Future<void>? cancelFuture) {
    calls.add(RecordedRequest(
      method: options.method,
      path: options.path,
      authorization: options.headers['Authorization'] as String?,
      data: options.data,
      queryParameters: Map<String, dynamic>.from(options.queryParameters),
    ));
    return handler(options);
  }

  @override
  void close({bool force = false}) {}

  int countWhere(bool Function(RecordedRequest) test) =>
      calls.where(test).length;
}

class RecordedRequest {
  final String method;
  final String path;
  final String? authorization;
  final dynamic data;
  final Map<String, dynamic> queryParameters;

  RecordedRequest({
    required this.method,
    required this.path,
    required this.authorization,
    required this.data,
    required this.queryParameters,
  });
}

ResponseBody jsonResponse(Map<String, dynamic> body, int statusCode) {
  return ResponseBody.fromString(
    jsonEncode(body),
    statusCode,
    headers: {
      Headers.contentTypeHeader: [Headers.jsonContentType],
    },
  );
}

const _oldAccess = 'old-access-token';
const _oldRefresh = 'old-refresh-token';
const _newAccess = 'new-access-token';
const _newRefresh = 'new-refresh-token';

/// Builds the production-shaped client: same validateStatus contract,
/// same interceptor order (Error, Auth), and the production wiring — the
/// interceptor's onRefresh delegates to an AuthRepository that shares THE
/// SAME dio + storage (exactly what api_client.dart wires), so the
/// single-flight refresh is exercised for real. Silent log output.
({Dio dio, ScriptedAdapter adapter, Map<String, String?> backing, int Function() refreshCalls, bool Function() refreshFailed, AuthRepository repo, int Function(String key) writes})
    buildClient({
  required Future<ResponseBody> Function(RequestOptions options) script,
  Map<String, String?> seed = const {},
}) {
  final backing = Map<String, String?>.from(seed);
  final writeCounts = <String, int>{};
  final storage = MockFlutterSecureStorage();
  when(() => storage.read(key: any(named: 'key')))
      .thenAnswer((i) async => backing[i.namedArguments[#key] as String]);
  when(() => storage.write(key: any(named: 'key'), value: any(named: 'value')))
      .thenAnswer((i) async {
    final args = i.namedArguments;
    final key = args[#key] as String;
    writeCounts[key] = (writeCounts[key] ?? 0) + 1;
    backing[key] = args[#value] as String;
  });
  when(() => storage.delete(key: any(named: 'key')))
      .thenAnswer((i) async {
    backing.remove(i.namedArguments[#key] as String);
  });

  var failed = false;
  late final ScriptedAdapter adapter;
  final dio = Dio(
    BaseOptions(
      baseUrl: 'https://api.test',
      validateStatus: (status) => status != null && status < 500,
    ),
  );
  adapter = ScriptedAdapter(script);
  dio.httpClientAdapter = adapter;
  dio.interceptors.add(ErrorInterceptor());

  // Production shape: one RefreshCoordinator shared by the AuthRepository
  // and the interceptor (exactly what the providers wire), plus one
  // AuthRepository instance over the same dio + storage.
  final authStorage = AuthStorage(SecureStorage(storage));
  final coordinator = RefreshCoordinator();
  final repo = AuthRepository(dio, authStorage, coordinator);
  dio.interceptors.add(AuthInterceptor(
    storage: authStorage,
    dio: dio,
    refreshCoordinator: coordinator,
    onRefreshFailed: () => failed = true,
  ));
  return (
    dio: dio,
    adapter: adapter,
    backing: backing,
    refreshCalls: () => adapter.countWhere((c) => c.path == '/auth/refresh'),
    refreshFailed: () => failed,
    repo: repo,
    writes: (key) => writeCounts[key] ?? 0,
  );
}

Map<String, String?> seededTokens() => {
      'auth_access_token': _oldAccess,
      'auth_refresh_token': _oldRefresh,
    };

void main() {
  group('AuthInterceptor 401 recovery', () {
    test('TEST A+B: 401 triggers refresh and the retry succeeds', () async {
      var protectedCalls = 0;
      final env = buildClient(
        seed: seededTokens(),
        script: (options) async {
          if (options.path == '/auth/refresh') {
            return jsonResponse({
              'data': {
                'accessToken': _newAccess,
                'refreshToken': _newRefresh,
              }
            }, 200);
          }
          protectedCalls++;
          if (protectedCalls == 1) {
            return jsonResponse({'error': 'Unauthorized'}, 401);
          }
          return jsonResponse({
            'data': {'ok': true}
          }, 200);
        },
      );

      final response = await env.dio.get('/protected');

      expect(response.statusCode, 200);
      expect(response.data['data'], {'ok': true});
      expect(env.refreshCalls(), 1,
          reason: 'exactly one refresh request expected');
      expect(env.refreshFailed(), isFalse);
    });

    test('TEST C: retry uses the new access token', () async {
      var protectedCalls = 0;
      final env = buildClient(
        seed: seededTokens(),
        script: (options) async {
          if (options.path == '/auth/refresh') {
            return jsonResponse({
              'data': {
                'accessToken': _newAccess,
                'refreshToken': _newRefresh,
              }
            }, 200);
          }
          protectedCalls++;
          if (protectedCalls == 1) {
            return jsonResponse({'error': 'Unauthorized'}, 401);
          }
          return jsonResponse({
            'data': {'ok': true}
          }, 200);
        },
      );

      await env.dio.get('/protected');

      final retries = env.adapter.calls
          .where((c) => c.path == '/protected')
          .toList();
      expect(retries.length, 2);
      expect(retries[0].authorization, 'Bearer $_oldAccess');
      expect(retries[1].authorization, 'Bearer $_newAccess',
          reason: 'retry must carry the refreshed token');
      // Persisted rotation: storage holds the new pair.
      expect(env.backing['auth_access_token'], _newAccess);
      expect(env.backing['auth_refresh_token'], _newRefresh);
    });

    test('TEST D: invalid refresh token — no loop, session invalidated',
        () async {
      final env = buildClient(
        seed: seededTokens(),
        script: (options) async {
          if (options.path == '/auth/refresh') {
            return jsonResponse({'error': 'Invalid refresh token'}, 401);
          }
          return jsonResponse({'error': 'Unauthorized'}, 401);
        },
      );

      final response = await env.dio.get('/protected');

      // Caller receives the original 401; exactly one refresh attempt.
      expect(response.statusCode, 401);
      expect(env.refreshCalls(), 1);
      expect(env.refreshFailed(), isTrue,
          reason: 'definitive rejection must invalidate the session');
      // The repository wipes the revoked session locally too.
      expect(env.backing['auth_access_token'], isNull,
          reason: 'definitive refresh rejection must clear stored tokens');
      expect(env.backing['auth_refresh_token'], isNull);
    });

    test('TEST E1: refresh endpoint 500 — no loop, session invalidated',
        () async {
      final env = buildClient(
        seed: seededTokens(),
        script: (options) async {
          if (options.path == '/auth/refresh') {
            return jsonResponse({'error': 'Server error'}, 500);
          }
          return jsonResponse({'error': 'Unauthorized'}, 401);
        },
      );

      final response = await env.dio.get('/protected');

      expect(response.statusCode, 401);
      expect(env.refreshCalls(), 1);
      expect(env.refreshFailed(), isTrue);
    });

    test('TEST E2: refresh transport failure — no invalidation, no loop',
        () async {
      final env = buildClient(
        seed: seededTokens(),
        script: (options) async {
          if (options.path == '/auth/refresh') {
            throw DioException(
              requestOptions: options,
              type: DioExceptionType.connectionError,
            );
          }
          return jsonResponse({'error': 'Unauthorized'}, 401);
        },
      );

      final response = await env.dio.get('/protected');

      expect(response.statusCode, 401);
      expect(env.refreshCalls(), 1);
      expect(env.refreshFailed(), isFalse,
          reason: 'transient network failure must not log the user out');
    });

    test('TEST F: second 401 after successful refresh — no infinite loop',
        () async {
      final env = buildClient(
        seed: seededTokens(),
        script: (options) async {
          if (options.path == '/auth/refresh') {
            return jsonResponse({
              'data': {
                'accessToken': _newAccess,
                'refreshToken': _newRefresh,
              }
            }, 200);
          }
          return jsonResponse({'error': 'Unauthorized'}, 401);
        },
      );

      final response = await env.dio.get('/protected');

      // One refresh + one guarded retry; the second 401 passes through.
      expect(response.statusCode, 401);
      expect(env.refreshCalls(), 1);
      expect(
          env.adapter.countWhere((c) => c.path == '/protected'), 2);
      expect(env.refreshFailed(), isFalse);
    });

    test('TEST G: public endpoints never trigger refresh', () async {
      final env = buildClient(
        seed: seededTokens(),
        script: (options) async {
          if (options.path == '/auth/refresh') {
            return jsonResponse({
              'data': {
                'accessToken': _newAccess,
                'refreshToken': _newRefresh,
              }
            }, 200);
          }
          return jsonResponse({'error': 'Invalid credentials'}, 401);
        },
      );

      final loginRes = await env.dio.post('/auth/login', data: {
        'login': 'u',
        'password': 'wrong',
      });
      expect(loginRes.statusCode, 401);
      expect(env.refreshCalls(), 0,
          reason: 'public login must not trigger refresh');
      expect(env.refreshFailed(), isFalse);

      final refreshRes = await env.dio.post('/auth/refresh', data: {
        'refreshToken': _oldRefresh,
      });
      expect(refreshRes.statusCode, 200);
      // The refresh endpoint itself must not trigger nested refresh.
      expect(env.refreshCalls(), 1,
          reason: 'only the explicit refresh call, no nested refresh');
      expect(env.refreshFailed(), isFalse);
    });

    test('TEST H: concurrent expired requests share one refresh', () async {
      final refreshEntered = Completer<void>();
      final perPathCalls = <String, int>{};
      final env = buildClient(
        seed: seededTokens(),
        script: (options) async {
          if (options.path == '/auth/refresh') {
            refreshEntered.complete();
            return jsonResponse({
              'data': {
                'accessToken': _newAccess,
                'refreshToken': _newRefresh,
              }
            }, 200);
          }
          // First call per path fails; retries succeed — order-independent.
          final n = (perPathCalls[options.path] ?? 0) + 1;
          perPathCalls[options.path] = n;
          if (n == 1) {
            return jsonResponse({'error': 'Unauthorized'}, 401);
          }
          return jsonResponse({
            'data': {'ok': true}
          }, 200);
        },
      );

      final results = await Future.wait([
        env.dio.get('/protected/a'),
        env.dio.get('/protected/b'),
      ]);

      expect(refreshEntered.isCompleted, isTrue);
      expect(results[0].statusCode, 200);
      expect(results[1].statusCode, 200);
      expect(env.refreshCalls(), 1,
          reason: 'concurrent 401s must share a single refresh');
      expect(env.refreshFailed(), isFalse);
      // Rotation persisted exactly once for both requests.
      expect(env.writes('auth_refresh_token'), 1);
      expect(env.writes('auth_access_token'), 1);
      // Both retries carry the refreshed token.
      final retries = env.adapter.calls
          .where((c) => c.path.startsWith('/protected/'))
          .toList();
      expect(retries.length, 4);
      expect(
          retries
              .where((c) => c.authorization == 'Bearer $_newAccess')
              .length,
          2);
    });

    test('TEST I: rotated pair is used by subsequent requests', () async {
      var protectedCalls = 0;
      var refreshCalls = 0;
      final env = buildClient(
        seed: seededTokens(),
        script: (options) async {
          if (options.path == '/auth/refresh') {
            refreshCalls++;
            if (refreshCalls == 1) {
              return jsonResponse({
                'data': {
                  'accessToken': _newAccess,
                  'refreshToken': _newRefresh,
                }
              }, 200);
            }
            // Second refresh must present the ROTATED refresh token.
            final body = options.data as Map<String, dynamic>;
            expect(body['refreshToken'], _newRefresh);
            return jsonResponse({
              'data': {
                'accessToken': '$_newAccess-2',
                'refreshToken': '$_newRefresh-2',
              }
            }, 200);
          }
          protectedCalls++;
          if (protectedCalls == 1 || protectedCalls == 3) {
            return jsonResponse({'error': 'Unauthorized'}, 401);
          }
          return jsonResponse({
            'data': {'ok': true}
          }, 200);
        },
      );

      // First cycle rotates to new pair.
      final first = await env.dio.get('/protected');
      expect(first.statusCode, 200);
      expect(env.backing['auth_access_token'], _newAccess);
      expect(env.backing['auth_refresh_token'], _newRefresh);

      // Expire the access token again; the next refresh must use the
      // rotated refresh token and persist the newest pair.
      env.backing['auth_access_token'] = 'expired-again';
      final second = await env.dio.get('/protected');
      expect(second.statusCode, 200);
      expect(env.backing['auth_access_token'], '$_newAccess-2');
      expect(env.backing['auth_refresh_token'], '$_newRefresh-2');
      expect(env.refreshCalls(), 2);
      expect(env.refreshFailed(), isFalse);
    });

    test('TEST J: retry preserves method, path, query and JSON body',
        () async {
      var protectedCalls = 0;
      final env = buildClient(
        seed: seededTokens(),
        script: (options) async {
          if (options.path == '/auth/refresh') {
            return jsonResponse({
              'data': {
                'accessToken': _newAccess,
                'refreshToken': _newRefresh,
              }
            }, 200);
          }
          protectedCalls++;
          if (protectedCalls == 1) {
            return jsonResponse({'error': 'Unauthorized'}, 401);
          }
          return jsonResponse({
            'data': {'ok': true}
          }, 200);
        },
      );

      final response = await env.dio.post(
        '/messages',
        queryParameters: {'limit': '20'},
        data: {'conversationId': 'c1', 'content': 'hello'},
      );

      expect(response.statusCode, 200);
      final posts =
          env.adapter.calls.where((c) => c.path == '/messages').toList();
      expect(posts.length, 2);
      for (final call in posts) {
        expect(call.method, 'POST');
        expect(call.queryParameters, {'limit': '20'});
        expect(call.data, {'conversationId': 'c1', 'content': 'hello'});
      }
      expect(posts[1].authorization, 'Bearer $_newAccess');
    });

    test('missing refresh token — pass through and invalidate', () async {
      final env = buildClient(
        seed: const {},
        script: (options) async {
          return jsonResponse({'error': 'Unauthorized'}, 401);
        },
      );

      final response = await env.dio.get('/protected');

      expect(response.statusCode, 401);
      expect(env.refreshCalls(), 0);
      expect(env.refreshFailed(), isTrue);
    });
  });

  group('AuthRepository single-flight refresh (multi-path)', () {
    // THE INCIDENT: a protected request 401s and the interceptor refreshes,
    // while the WS re-auth calls the repository with the same stored
    // refresh token. Two POSTs with the same token => the backend reads
    // token reuse and revokes ALL sessions (forced logout).
    test('TEST K: interceptor recovery + concurrent repo.refresh share ONE '
        'refresh POST', () async {
      final refreshStarted = Completer<void>();
      final releaseRefresh = Completer<void>();
      var protectedCalls = 0;
      final env = buildClient(
        seed: seededTokens(),
        script: (options) async {
          if (options.path == '/auth/refresh') {
            refreshStarted.complete();
            await releaseRefresh.future;
            return jsonResponse({
              'data': {
                'accessToken': _newAccess,
                'refreshToken': _newRefresh,
              }
            }, 200);
          }
          // /protected: 401 on the first call, 200 on the retry — the
          // retry is guarded and must not loop.
          protectedCalls++;
          if (protectedCalls == 1) {
            return jsonResponse({'error': 'Unauthorized'}, 401);
          }
          return jsonResponse({
            'data': {'ok': true}
          }, 200);
        },
      );

      // Path 1 — HTTP request 401s, interceptor recovery starts a refresh.
      final httpFuture = env.dio.get('/protected');
      await refreshStarted.future; // refresh POST is in flight

      // Path 2 — WS re-auth path: direct repository refresh, same instant.
      final wsFuture = env.repo.refresh();

      releaseRefresh.complete();
      final httpRes = await httpFuture;
      final wsResult = await wsFuture;

      expect(env.refreshCalls(), 1,
          reason: 'the two paths must share the in-flight refresh — '
              'a second POST with the same token revokes all sessions');
      expect(httpRes.statusCode, 200,
          reason: 'interceptor retry succeeds with the refreshed token');
      expect(wsResult.accessToken, _newAccess);
      expect(wsResult.refreshToken, _newRefresh);
      expect(env.backing['auth_access_token'], _newAccess);
      expect(env.backing['auth_refresh_token'], _newRefresh);
      // Rotation persisted exactly once, by the repository.
      expect(env.writes('auth_refresh_token'), 1);
      expect(env.writes('auth_access_token'), 1);
      expect(env.refreshFailed(), isFalse);
    });

    test('TEST L: two concurrent repo.refresh() calls share one POST and '
        'one result', () async {
      final refreshStarted = Completer<void>();
      final releaseRefresh = Completer<void>();
      final env = buildClient(
        seed: seededTokens(),
        script: (options) async {
          if (options.path == '/auth/refresh') {
            refreshStarted.complete();
            await releaseRefresh.future;
            return jsonResponse({
              'data': {
                'accessToken': _newAccess,
                'refreshToken': _newRefresh,
              }
            }, 200);
          }
          return jsonResponse({'error': 'Unauthorized'}, 401);
        },
      );

      final first = env.repo.refresh();
      await refreshStarted.future; // first refresh POST in flight
      final second = env.repo.refresh();

      releaseRefresh.complete();
      final r1 = await first;
      final r2 = await second;

      expect(env.refreshCalls(), 1);
      expect(r1.accessToken, _newAccess);
      expect(r2.accessToken, _newAccess,
          reason: 'concurrent callers share the same refreshed tokens');
      expect(r2.refreshToken, _newRefresh);
      expect(env.writes('auth_refresh_token'), 1,
          reason: 'rotation must be persisted once, not per caller');
      expect(env.backing['auth_refresh_token'], _newRefresh);
    });

    test('TEST M: sequential repo.refresh() calls refresh again — no stale '
        'in-flight reuse, rotated token presented', () async {
      var refreshCount = 0;
      final env = buildClient(
        seed: seededTokens(),
        script: (options) async {
          if (options.path == '/auth/refresh') {
            refreshCount++;
            if (refreshCount == 1) {
              return jsonResponse({
                'data': {
                  'accessToken': _newAccess,
                  'refreshToken': _newRefresh,
                }
              }, 200);
            }
            // Second refresh must present the ROTATED token, not the
            // original one.
            final body = options.data as Map<String, dynamic>;
            expect(body['refreshToken'], _newRefresh);
            return jsonResponse({
              'data': {
                'accessToken': '$_newAccess-2',
                'refreshToken': '$_newRefresh-2',
              }
            }, 200);
          }
          return jsonResponse({'error': 'Unauthorized'}, 401);
        },
      );

      final r1 = await env.repo.refresh();
      final r2 = await env.repo.refresh();

      expect(env.refreshCalls(), 2,
          reason: 'the in-flight future must clear once a refresh settles');
      expect(r1.accessToken, _newAccess);
      expect(r2.accessToken, '$_newAccess-2');
      expect(env.backing['auth_access_token'], '$_newAccess-2');
      expect(env.backing['auth_refresh_token'], '$_newRefresh-2');
    });

    test('TEST N: concurrent refreshers all fail together on a definitive '
        '401 — session cleared, single-flight not stuck', () async {
      final refreshStarted = Completer<void>();
      final releaseRefresh = Completer<void>();
      var refreshCount = 0;
      final env = buildClient(
        seed: seededTokens(),
        script: (options) async {
          if (options.path == '/auth/refresh') {
            refreshCount++;
            if (refreshCount == 1) {
              if (!refreshStarted.isCompleted) refreshStarted.complete();
              await releaseRefresh.future;
              return jsonResponse(
                  {'error': 'Refresh token reuse detected'}, 401);
            }
            // The user signing in again later issues a fresh valid pair.
            return jsonResponse({
              'data': {
                'accessToken': _newAccess,
                'refreshToken': _newRefresh,
              }
            }, 200);
          }
          return jsonResponse({'error': 'Unauthorized'}, 401);
        },
      );

      final first = env.repo.refresh();
      final second = env.repo.refresh();
      await refreshStarted.future;
      releaseRefresh.complete();

      // first/second share the same underlying future — each caller
      // observes the same failure through its own await.
      Object? firstError;
      Object? secondError;
      try {
        await first;
      } catch (e) {
        firstError = e;
      }
      try {
        await second;
      } catch (e) {
        secondError = e;
      }

      expect(firstError, isA<AuthException>());
      expect(secondError, isA<AuthException>());
      expect(env.refreshCalls(), 1);
      expect(env.backing['auth_access_token'], isNull,
          reason: 'revoked refresh token must clear the session');
      expect(env.backing['auth_refresh_token'], isNull);

      // The single-flight slot is free again. The first failure cleared
      // storage (revoked token), so simulate a later sign-in providing a
      // fresh refresh token — the next refresh must issue a NEW POST
      // (not replay the failed shared future) and succeed with it.
      env.backing['auth_refresh_token'] = _oldRefresh;
      final retried = await env.repo.refresh();
      expect(env.refreshCalls(), 2,
          reason: 'after a failed refresh the next call must issue a '
              'fresh POST, not replay the failed future');
      expect(retried.accessToken, _newAccess);
      expect(retried.refreshToken, _newRefresh);
      expect(env.backing['auth_access_token'], _newAccess);
      expect(env.backing['auth_refresh_token'], _newRefresh);
    });
  });
}
