import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:flux/core/network/api_client.dart';
import 'package:flux/core/storage/secure_storage.dart';

class MockFlutterSecureStorage extends Mock implements FlutterSecureStorage {}

/// Deterministic in-memory HTTP stub — no network, no sleeps.
class RecordingAdapter implements HttpClientAdapter {
  RecordingAdapter(this.handler);

  final Future<ResponseBody> Function(RequestOptions options) handler;
  final List<RecordedRequest> calls = [];

  @override
  Future<ResponseBody> fetch(RequestOptions options,
      Stream<Uint8List>? requestStream, Future<void>? cancelFuture) {
    calls.add(RecordedRequest(
      method: options.method,
      path: options.path,
      data: options.data,
      queryParameters: Map<String, dynamic>.from(options.queryParameters),
    ));
    return handler(options);
  }

  @override
  void close({bool force = false}) {}
}

class RecordedRequest {
  final String method;
  final String path;
  final dynamic data;
  final Map<String, dynamic> queryParameters;

  RecordedRequest({
    required this.method,
    required this.path,
    required this.data,
    required this.queryParameters,
  });
}

ResponseBody jsonResponse(
  Map<String, dynamic> body,
  int statusCode, {
  Map<String, List<String>> headers = const {},
}) {
  return ResponseBody.fromString(
    jsonEncode(body),
    statusCode,
    headers: {
      Headers.contentTypeHeader: [Headers.jsonContentType],
      ...headers,
    },
  );
}

/// Prints made inside [run] go to [lines] instead of the test console.
class PrintCapture {
  final List<String> lines = [];

  Future<T> run<T>(Future<T> Function() action) {
    return runZoned<Future<T>>(
      action,
      zoneSpecification: ZoneSpecification(
        print: (self, parent, zone, line) => lines.add(line),
      ),
    );
  }
}

/// Synthetic secrets — must NEVER appear in captured console output.
const _email = 'leaker-login@example.test';
const _password = 'synth-password-V3rySecret';
const _resetToken = 'synth-reset-token-E8B2';
const _oldAccess = 'old-access-token-1337';
const _oldRefresh = 'old-refresh-token-42c9';
const _newAccess = 'synth-access-token-A7F9';
const _newRefresh = 'synth-refresh-token-C3D5';
const _body500Secret = 'synth-500-body-secret';
const _queryTerm = 'synth-q-term-secret';

/// LogInterceptor's unique structural signatures — these line shapes must not
/// reappear from any interceptor.
const _logSignatures = [
  '*** Request ***',
  '*** Response ***',
  '*** DioException ***',
  'headers:',
  'data:',
];

void _expectNothingSensitive(List<String> printed) {
  final all = printed.join('\n');
  for (final secret in [
    _email,
    _password,
    _resetToken,
    _oldAccess,
    _oldRefresh,
    _newAccess,
    _newRefresh,
    _body500Secret,
    _queryTerm,
  ]) {
    expect(all, isNot(contains(secret)), reason: 'console leaked: $secret');
  }
  for (final signature in _logSignatures) {
    expect(all, isNot(contains(signature)),
        reason: 'LogInterceptor signature leaked: $signature');
  }
}

/// Builds Dio through the production [dioProvider] (real chain, real
/// validateStatus, real screen wiring) on instant in-memory storage.
({Dio dio, RecordingAdapter adapter, Map<String, String?> backing, ProviderContainer container})
    buildProviderDio({
  required Future<ResponseBody> Function(RequestOptions options) script,
  Map<String, String?> seed = const {},
}) {
  final backing = Map<String, String?>.from(seed);
  final storage = MockFlutterSecureStorage();
  when(() => storage.read(key: any(named: 'key')))
      .thenAnswer((i) async => backing[i.namedArguments[#key] as String]);
  when(() => storage.write(key: any(named: 'key'), value: any(named: 'value')))
      .thenAnswer((i) async {
    final args = i.namedArguments;
    backing[args[#key] as String] = args[#value] as String;
  });
  when(() => storage.delete(key: any(named: 'key'))).thenAnswer((i) async {
    backing.remove(i.namedArguments[#key] as String);
  });

  final container = ProviderContainer(overrides: [
    secureStorageProvider.overrideWithValue(storage),
  ]);

  final dio = container.read(dioProvider);
  final adapter = RecordingAdapter(script);
  dio.httpClientAdapter = adapter;

  return (dio: dio, adapter: adapter, backing: backing, container: container);
}

const seededOldTokens = {
  'auth_access_token': _oldAccess,
  'auth_refresh_token': _oldRefresh,
};

void main() {
  test('dioProvider builds exactly the [ErrorInterceptor, AuthInterceptor] chain — no log interceptor',
      () {
    final container = ProviderContainer(overrides: [
      secureStorageProvider.overrideWithValue(MockFlutterSecureStorage()),
    ]);
    addTearDown(container.dispose);

    final dio = container.read(dioProvider);

    // ImplyContentTypeInterceptor is Dio's built-in first interceptor
    // (set from construction; only fills a missing content-type — prints
    // nothing). Exact enumeration proves no custom log interceptor exists.
    expect(
      dio.interceptors.map((e) => e.runtimeType.toString()).toList(),
      ['ImplyContentTypeInterceptor', 'ErrorInterceptor', 'AuthInterceptor'],
    );
    expect(dio.interceptors.length, 3);

    // validateStatus contract untouched (401 recovery depends on it).
    expect(dio.options.validateStatus(400), isTrue);
    expect(dio.options.validateStatus(499), isTrue);
    expect(dio.options.validateStatus(500), isFalse);
  });

  test('POST /auth/login: password request body and token response body are never printed',
      () async {
    late final RecordingAdapter adapter;
    final capture = PrintCapture();
    late final Response<dynamic> response;

    await capture.run(() async {
      final harness = buildProviderDio(script: (options) async {
        return jsonResponse({
          'success': true,
          'data': {
            'accessToken': _newAccess,
            'refreshToken': _newRefresh,
            'user': {'id': 'u1', 'email': _email},
          },
        }, 200, headers: {
          'set-cookie': ['refreshToken=$_newRefresh; HttpOnly; Path=/auth']
        });
      });
      adapter = harness.adapter;
      harness.container.dispose();
      response = await harness.dio
          .post('/auth/login', data: {'email': _email, 'password': _password});
    });

    expect(response.statusCode, 200);
    expect(response.data['data']['accessToken'], _newAccess);

    // Scenario is real: the sensitive body actually reached the client.
    expect((adapter.calls.single.data as Map)['password'], _password);

    _expectNothingSensitive(capture.lines);
  });

  test('POST /auth/reset-password: reset token and new password body never printed', () async {
    late final RecordingAdapter adapter;
    final capture = PrintCapture();
    late final Response<dynamic> response;

    await capture.run(() async {
      final harness = buildProviderDio(script: (options) async {
        return jsonResponse(
            {'success': true, 'message': 'password updated'}, 200);
      });
      adapter = harness.adapter;
      harness.container.dispose();
      response = await harness.dio.post('/auth/reset-password', data: {
        'token': _resetToken,
        'newPassword': _password,
      });
    });

    expect(response.statusCode, 200);
    expect((adapter.calls.single.data as Map)['token'], _resetToken);

    _expectNothingSensitive(capture.lines);
  });

  test('non-public 401 recovers via refresh-and-retry with no token printed, auth rotation intact',
      () async {
    final capture = PrintCapture();
    late final Response<dynamic> response;
    late final Map<String, String?> backing;
    var refreshCalls = 0;

    await capture.run(() async {
      final harness = buildProviderDio(
        seed: seededOldTokens,
        script: (options) async {
          if (options.path.startsWith('/auth/refresh')) {
            refreshCalls++;
            return jsonResponse({
              'data': {
                'accessToken': _newAccess,
                'refreshToken': _newRefresh,
              }
            }, 200, headers: {
              'set-cookie': ['refreshToken=$_newRefresh; HttpOnly; Path=/auth']
            });
          }
          // /conversations: 401 on first call, 200 after retry.
          if (options.extra['flux_refresh_retried'] == true) {
            return jsonResponse({'data': []}, 200);
          }
          return jsonResponse({'message': 'token expired'}, 401);
        },
      );
      response = await harness.dio.get('/conversations');
      backing = harness.backing;
      harness.container.dispose();
    });

    expect(response.statusCode, 200);
    expect(refreshCalls, 1);

    // AuthInterceptor wiring through dioProvider still rotates tokens in
    // secure storage — recovery behavior unchanged.
    expect(backing['auth_access_token'], _newAccess);
    expect(backing['auth_refresh_token'], _newRefresh);

    _expectNothingSensitive(capture.lines);
  });

  test('5xx error path: error response body and cookies never printed', () async {
    final capture = PrintCapture();

    await capture.run(() async {
      final harness = buildProviderDio(script: (options) async {
        return jsonResponse(
            {'message': 'boom', 'error': _body500Secret}, 500, headers: {
          'set-cookie': ['refreshToken=$_newRefresh; HttpOnly; Path=/auth']
        });
      });
      await expectLater(
        harness.dio.post('/auth/login', data: {'email': _email, 'password': _password}),
        throwsA(isA<DioException>()),
      );
      harness.container.dispose();
    });

    _expectNothingSensitive(capture.lines);
  });

  test('query parameters are never printed', () async {
    final capture = PrintCapture();
    late final Response<dynamic> response;

    await capture.run(() async {
      final harness = buildProviderDio(
        seed: seededOldTokens,
        script: (options) async {
          return jsonResponse({'data': []}, 200);
        },
      );
      response = await harness.dio
          .get('/conversations/1/messages', queryParameters: {
        'q': _queryTerm,
        'limit': '20',
      });
      harness.container.dispose();
    });

    expect(response.statusCode, 200);
    _expectNothingSensitive(capture.lines);
  });
}
