import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';
import 'package:flux/core/network/api_exception.dart';
import 'package:flux/core/storage/auth_storage.dart';
import 'package:flux/core/storage/secure_storage.dart';
import 'package:flux/features/auth/presentation/profile/change_password_screen.dart';
import 'package:flux/features/auth/presentation/widgets/flux_button.dart';
import 'package:flux/features/auth/providers/auth_repository.dart';
import 'package:flux/features/auth/providers/profile_provider.dart';
import 'package:flux/features/auth/services/auth_api_service.dart';

class MockAuthApiService extends Mock implements AuthApiService {}

class MockAuthRepository extends Mock implements AuthRepository {}

class MockFlutterSecureStorage extends Mock implements FlutterSecureStorage {}

late MockAuthApiService mockApiService;
late MockAuthRepository mockRepository;

/// Synthetic credentials only — no real values anywhere.
const _current = 'Password123!';
const _strongNew = 'NewPassw0rd9!';
const _mismatched = 'Different1A';

Widget _profileStub(BuildContext context) => Scaffold(
      body: TextButton(
        onPressed: () => context.push('/profile/change-password'),
        child: const Text('Open Change Password'),
      ),
    );

GoRouter _buildRouter() => GoRouter(
      initialLocation: '/profile',
      routes: [
        GoRoute(
          path: '/profile',
          name: 'profile',
          builder: (context, _) => _profileStub(context),
        ),
        GoRoute(
          path: '/profile/change-password',
          name: 'changePassword',
          builder: (_, __) => const ChangePasswordScreen(),
        ),
      ],
    );

AuthStorage _authStorage() {
  final mock = MockFlutterSecureStorage();
  when(() => mock.read(key: any(named: 'key'))).thenAnswer((_) async => null);
  when(() => mock.write(key: any(named: 'key'), value: any(named: 'value')))
      .thenAnswer((_) async {});
  when(() => mock.delete(key: any(named: 'key'))).thenAnswer((_) async {});
  when(() => mock.deleteAll()).thenAnswer((_) async {});
  return AuthStorage(SecureStorage(mock));
}

Future<void> _pumpScreen(WidgetTester tester) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        authApiServiceProvider.overrideWithValue(mockApiService),
        authRepositoryProvider.overrideWithValue(mockRepository),
        authStorageProvider.overrideWithValue(_authStorage()),
      ],
      child: MaterialApp.router(routerConfig: _buildRouter()),
    ),
  );
  await tester.pumpAndSettle();
  await tester.tap(find.text('Open Change Password'));
  await tester.pumpAndSettle();
}

void main() {
  setUp(() {
    mockApiService = MockAuthApiService();
    mockRepository = MockAuthRepository();
    when(() => mockRepository.refresh()).thenAnswer(
      (_) async => AuthRefreshResult(
        accessToken: 'test-at',
        refreshToken: 'test-rt',
      ),
    );
    when(() => mockRepository.logout()).thenAnswer((_) async => ());
  });

  Future<void> tapSubmit(WidgetTester tester) async {
    // The button can sit below the fold once the requirements checklist and
    // error text are shown; bring it on-screen before tapping.
    await tester.ensureVisible(find.text('Update Password'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Update Password'));
    await tester.pump();
  }

  testWidgets('renders all three fields and accepts typed input',
      (tester) async {
    await _pumpScreen(tester);

    expect(find.text(' Current password'), findsOneWidget);
    expect(find.text(' New password'), findsOneWidget);
    expect(find.text(' Confirm new password'), findsOneWidget);
    expect(find.text('Update Password'), findsOneWidget);
    expect(find.text('Current password is required'), findsNothing);

    await tester.enterText(find.byType(TextField).at(0), _current);
    await tester.enterText(find.byType(TextField).at(1), _strongNew);
    await tester.enterText(find.byType(TextField).at(2), _strongNew);
    await tester.pump();

    expect(find.text(_current), findsOneWidget);
    expect(find.text(_strongNew), findsNWidgets(2));
  });

  testWidgets('empty current field shows feedback and sends no request',
      (tester) async {
    await _pumpScreen(tester);

    await tapSubmit(tester);
    await tester.pump();

    expect(find.text('Current password is required'), findsOneWidget);
    verifyNever(() => mockApiService.changePassword(any(), any()));
  });

  testWidgets('empty new-password field shows feedback and sends no request',
      (tester) async {
    await _pumpScreen(tester);

    await tester.enterText(find.byType(TextField).at(0), _current);
    await tester.pump();
    await tapSubmit(tester);
    await tester.pump();

    expect(find.text('Password is required'), findsOneWidget);
    verifyNever(() => mockApiService.changePassword(any(), any()));
  });

  testWidgets('empty confirmation field shows feedback and sends no request',
      (tester) async {
    await _pumpScreen(tester);

    await tester.enterText(find.byType(TextField).at(0), _current);
    await tester.enterText(find.byType(TextField).at(1), _strongNew);
    await tester.pump();
    await tapSubmit(tester);
    await tester.pump();

    expect(find.text('Please confirm your password'), findsOneWidget);
    verifyNever(() => mockApiService.changePassword(any(), any()));
  });

  testWidgets('confirmation mismatch shows feedback and sends no request',
      (tester) async {
    await _pumpScreen(tester);

    await tester.enterText(find.byType(TextField).at(0), _current);
    await tester.enterText(find.byType(TextField).at(1), _strongNew);
    await tester.enterText(find.byType(TextField).at(2), _mismatched);
    await tester.pump();
    await tapSubmit(tester);
    await tester.pump();

    expect(find.text('Passwords do not match'), findsOneWidget);
    verifyNever(() => mockApiService.changePassword(any(), any()));
  });

  testWidgets('weak new passwords are rejected per the signup/reset policy with no request',
      (tester) async {
    await _pumpScreen(tester);

    const cases = {
      'Aa123': 'Password must be at least 8 characters',
      'password123': 'Must contain an uppercase letter',
      'PASSWORD123': 'Must contain a lowercase letter',
      'Passwordx': 'Must contain a digit',
      'Password1x': 'Must contain a special character',
    };

    for (final entry in cases.entries) {
      await tester.enterText(find.byType(TextField).at(0), _current);
      await tester.enterText(find.byType(TextField).at(1), entry.key);
      await tester.enterText(find.byType(TextField).at(2), entry.key);
      await tester.pump();

      await tapSubmit(tester);
      await tester.pump();

      expect(find.text(entry.value), findsOneWidget,
          reason: 'weak "${entry.key}" must show "${entry.value}"');
    }

    verifyNever(() => mockApiService.changePassword(any(), any()));
  });

  testWidgets('provider failure (wrong current password) is visibly rendered',
      (tester) async {
    when(() => mockApiService.changePassword(any(), any())).thenThrow(
      const ApiException(
        code: 'INVALID_PASSWORD',
        message: 'Current password is incorrect',
      ),
    );

    await _pumpScreen(tester);

    await tester.enterText(find.byType(TextField).at(0), 'Password12X');
    await tester.enterText(find.byType(TextField).at(1), _strongNew);
    await tester.enterText(find.byType(TextField).at(2), _strongNew);
    await tester.pump();

    await tapSubmit(tester);
    await tester.pumpAndSettle();

    expect(find.text('Current password is incorrect'), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsNothing);
  });

  testWidgets('validation error clears when the user starts correcting input',
      (tester) async {
    await _pumpScreen(tester);

    await tapSubmit(tester);
    await tester.pump();
    expect(find.text('Current password is required'), findsOneWidget);

    await tester.enterText(find.byType(TextField).at(0), _current);
    await tester.pump();

    expect(find.text('Current password is required'), findsNothing);
  });

  testWidgets('submit shows loading state and blocks duplicate submissions',
      (tester) async {
    final pending = Completer<void>();
    var calls = 0;
    when(() => mockApiService.changePassword(any(), any())).thenAnswer((_) {
      calls++;
      return pending.future;
    });

    await _pumpScreen(tester);

    await tester.enterText(find.byType(TextField).at(0), _current);
    await tester.enterText(find.byType(TextField).at(1), _strongNew);
    await tester.enterText(find.byType(TextField).at(2), _strongNew);
    await tester.pump();

    await tapSubmit(tester);
    await tester.pump();

    // In-progress state: spinner inside the button.
    expect(
      find.descendant(
        of: find.byType(FluxButton),
        matching: find.byType(CircularProgressIndicator),
      ),
      findsOneWidget,
    );

    // Second tap while pending must be ignored. While loading the label
    // widget is replaced by the spinner's GestureDetector, so tap the whole
    // button area.
    await tester.tap(find.byType(FluxButton), warnIfMissed: false);
    await tester.pump();
    expect(calls, 1);

    pending.complete();
    await tester.pumpAndSettle();

    expect(calls, 1);
    expect(find.byType(CircularProgressIndicator), findsNothing);
    verify(() => mockApiService.changePassword(_current, _strongNew)).called(1);
  });

  testWidgets('loading state clears after a failure and allows a retry',
      (tester) async {
    final blocking = Completer<void>();
    var calls = 0;
    when(() => mockApiService.changePassword(any(), any())).thenAnswer((_) {
      calls++;
      if (calls == 1) return blocking.future;
      return Future.value();
    });

    await _pumpScreen(tester);

    await tester.enterText(find.byType(TextField).at(0), _current);
    await tester.enterText(find.byType(TextField).at(1), _strongNew);
    await tester.enterText(find.byType(TextField).at(2), _strongNew);
    await tester.pump();

    await tapSubmit(tester);
    await tester.pump();
    expect(
      find.descendant(
        of: find.byType(FluxButton),
        matching: find.byType(CircularProgressIndicator),
      ),
      findsOneWidget,
    );

    // Operation throws unexpectedly while pending — loading must not stick.
    blocking.completeError(
      const ApiException(code: 'RATE_LIMITED', message: 'rate limited'),
    );
    await tester.pumpAndSettle();

    expect(find.text('Too many attempts. Please wait and try again.'),
        findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsNothing);

    // Retry path is available and succeeds.
    await tapSubmit(tester);
    await tester.pumpAndSettle();

    expect(calls, 2);
    expect(find.byType(CircularProgressIndicator), findsNothing);
  });

  testWidgets(
      'raw non-ApiException throw maps to the generic failure message and clears loading',
      (tester) async {
    when(() => mockApiService.changePassword(any(), any()))
        .thenThrow(StateError('synthetic raw failure'));

    await _pumpScreen(tester);

    await tester.enterText(find.byType(TextField).at(0), _current);
    await tester.enterText(find.byType(TextField).at(1), _strongNew);
    await tester.enterText(find.byType(TextField).at(2), _strongNew);
    await tester.pump();

    await tapSubmit(tester);
    await tester.pumpAndSettle();

    // The provider's catch-alls convert any non-ApiException throw into the
    // generic message; the screen renders it and never stays stuck loading.
    expect(find.text('Something went wrong. Please try again.'),
        findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsNothing);
    verify(() => mockApiService.changePassword(any(), any())).called(1);
  });

  testWidgets('successful change shows the existing success feedback and pops',
      (tester) async {
    when(() => mockApiService.changePassword(any(), any()))
        .thenAnswer((_) async {});

    await _pumpScreen(tester);

    await tester.enterText(find.byType(TextField).at(0), _current);
    await tester.enterText(find.byType(TextField).at(1), _strongNew);
    await tester.enterText(find.byType(TextField).at(2), _strongNew);
    await tester.pump();

    await tapSubmit(tester);
    await tester.pumpAndSettle();

    expect(find.text('Password changed successfully'), findsOneWidget);
    // Popped back to the profile stub route.
    expect(find.text('Open Change Password'), findsOneWidget);
  });

  testWidgets('typed values survive a provider-state rebuild and unmounts dispose cleanly',
      (tester) async {
    await _pumpScreen(tester);

    await tester.enterText(find.byType(TextField).at(0), _current);
    await tester.enterText(find.byType(TextField).at(1), _strongNew);
    await tester.enterText(find.byType(TextField).at(2), _strongNew);
    await tester.pump();

    // Trigger a profileProvider state transition (clearError creates a new
    // state instance). Under the old implementation, build()-created
    // controllers re-created empty and the typed values were wiped.
    final container = ProviderScope.containerOf(
      tester.element(find.byType(ChangePasswordScreen)),
    );
    container.read(profileProvider.notifier).clearError();
    await tester.pump();

    expect(find.text(_current), findsOneWidget);
    expect(find.text(_strongNew), findsNWidgets(2));

    // Unmount through dispose: any orphaned/disposed-misuse error would fail
    // the test run; a clean unmount must produce no exception.
    await tester.pumpWidget(const SizedBox());
    await tester.pump();
    expect(tester.takeException(), isNull);
  });
}
