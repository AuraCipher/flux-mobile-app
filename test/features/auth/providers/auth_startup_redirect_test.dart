import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:mocktail/mocktail.dart';
import 'package:dio/dio.dart';
import 'package:flux/app/app.dart';
import 'package:flux/core/ws/ws_provider.dart';
import 'package:flux/features/auth/providers/auth_repository.dart';
import 'package:flux/core/storage/secure_storage.dart';

class MockAuthRepository extends Mock implements AuthRepository {}
class MockFlutterSecureStorage extends Mock implements FlutterSecureStorage {}

/// Silent stand-in for the real notifier: widget tests must never open real
/// network sockets. connect()/disconnect() are no-ops.
class SilentWs extends WsNotifier {
  @override
  Future<void> connect() async {}

  @override
  void disconnect() {}
}

/// Build a mocked FlutterSecureStorage with controllable session values.
FlutterSecureStorage buildMockStorage({
  bool hasSession = false,
  String? userDataJson,
}) {
  final storage = MockFlutterSecureStorage();

  when(() => storage.read(key: any(named: 'key'))).thenAnswer(
    (invocation) async {
      if (!hasSession) return null;
      final key = invocation.namedArguments[#key] as String;
      switch (key) {
        case 'auth_session_flag':
          return 'true';
        case 'auth_user_data':
          return userDataJson ?? '{"id":"u1","email":"t@t.com","username":"t"}';
        case 'auth_cached_at':
          return '2026-06-13T12:00:00.000';
        default:
          return null;
      }
    },
  );

  when(() => storage.write(
        key: any(named: 'key'),
        value: any(named: 'value'),
      )).thenAnswer((_) async {});

  when(() => storage.delete(key: any(named: 'key')))
      .thenAnswer((_) async {});

  when(() => storage.deleteAll()).thenAnswer((_) async {});

  return storage;
}

ProviderScope createApp({
  required FlutterSecureStorage storage,
  required AuthRepository repository,
}) {
  return ProviderScope(
    overrides: [
      secureStorageProvider.overrideWithValue(storage),
      authRepositoryProvider.overrideWithValue(repository),
      wsProvider.overrideWith(SilentWs.new),
    ],
    child: const FluxApp(),
  );
}

void main() {
  // ─── TEST 1: Cached session → shell shows, no login flash ───
  testWidgets(
    'auth.state.isLoading guard prevents redirect to login',
    (WidgetTester tester) async {
      final mockRepo = MockAuthRepository();
      when(() => mockRepo.refresh()).thenThrow(
        DioException(
          requestOptions: RequestOptions(path: '/auth/refresh'),
          type: DioExceptionType.connectionError,
        ),
      );

      await tester.pumpWidget(
        createApp(
          storage: buildMockStorage(hasSession: true),
          repository: mockRepo,
        ),
      );

      await tester.pumpAndSettle();

      // Shell is the final destination — not the login screen
      expect(find.text('flux'), findsOneWidget,
          reason: 'Shell must show when user has cached session');
      expect(find.text('Welcome back'), findsNothing,
          reason: 'Login must NOT show for cached session');
    },
  );

  // ─── TEST 2: 401 refresh from server → login ───
  testWidgets(
    'cached session with revoked token transitions to login after 401',
    (WidgetTester tester) async {
      final mockRepo = MockAuthRepository();

      // Mock returns 401 — same as server rejecting expired/revoked token
      when(() => mockRepo.refresh()).thenThrow(
        DioException(
          requestOptions: RequestOptions(path: '/auth/refresh'),
          response: Response(
            requestOptions: RequestOptions(path: '/auth/refresh'),
            statusCode: 401,
            data: {'error': 'Session revoked', 'code': 'UNAUTHORIZED'},
          ),
          type: DioExceptionType.badResponse,
        ),
      );

      await tester.pumpWidget(
        createApp(
          storage: buildMockStorage(hasSession: true),
          repository: mockRepo,
        ),
      );

      await tester.pumpAndSettle();

      expect(find.text('Welcome back'), findsOneWidget,
          reason: 'Login must show after refresh returns 401');
    },
  );

  // ─── TEST 3: Missing refresh token → login ───
  testWidgets(
    'cached session with no stored refresh token shows login',
    (WidgetTester tester) async {
      final repo = MockAuthRepository();

      when(() => repo.refresh()).thenThrow(
        AuthException('No refresh token available', 'NO_REFRESH_TOKEN'),
      );

      await tester.pumpWidget(
        createApp(
          storage: buildMockStorage(hasSession: true),
          repository: repo,
        ),
      );

      await tester.pumpAndSettle();

      expect(find.text('Welcome back'), findsOneWidget,
          reason: 'Login must show when no refresh token exists');
    },
  );

  // ─── TEST 4: Successful refresh → stays on shell ───
  testWidgets(
    'cached session with successful refresh stays on shell',
    (WidgetTester tester) async {
      final mockRepo = MockAuthRepository();

      when(() => mockRepo.refresh()).thenAnswer(
        (_) async => AuthRefreshResult(
          accessToken: 'new-at',
          refreshToken: 'new-rt',
        ),
      );

      await tester.pumpWidget(
        createApp(
          storage: buildMockStorage(hasSession: true),
          repository: mockRepo,
        ),
      );

      await tester.pumpAndSettle();

      expect(find.text('flux'), findsOneWidget,
          reason: 'Shell must show when refresh succeeds');
      expect(find.text('Welcome back'), findsNothing,
          reason: 'Login must not show when refresh succeeds');
    },
  );
}
