import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:mocktail/mocktail.dart';
import 'package:dio/dio.dart';
import 'package:flux/app/app.dart';
import 'package:flux/core/storage/secure_storage.dart';
import 'package:flux/features/auth/providers/auth_repository.dart';

class MockFlutterSecureStorage extends Mock implements FlutterSecureStorage {}
class MockAuthRepository extends Mock implements AuthRepository {}

void main() {
  testWidgets('Flux app redirects to login when unauthenticated',
      (WidgetTester tester) async {
    final mockStorage = MockFlutterSecureStorage();

    // Return null for all reads (no cached session, no tokens)
    when(() => mockStorage.read(key: any(named: 'key')))
        .thenAnswer((_) async => null);

    when(() => mockStorage.write(
          key: any(named: 'key'),
          value: any(named: 'value'),
        )).thenAnswer((_) async {});

    when(() => mockStorage.delete(key: any(named: 'key')))
        .thenAnswer((_) async {});

    when(() => mockStorage.deleteAll()).thenAnswer((_) async {});

    final mockRepo = MockAuthRepository();
    when(() => mockRepo.refresh()).thenThrow(
      DioException(
        requestOptions: RequestOptions(path: '/auth/refresh'),
        type: DioExceptionType.connectionError,
      ),
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          secureStorageProvider.overrideWithValue(mockStorage),
          authRepositoryProvider.overrideWithValue(mockRepo),
        ],
        child: const FluxApp(),
      ),
    );

    // Wait for auth check to complete (no session → unauthenticated)
    await tester.pumpAndSettle();

    // Should redirect to login screen
    expect(find.text('Welcome back'), findsOneWidget);
  });
}
