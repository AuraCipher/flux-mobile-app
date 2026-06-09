import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flux/app/app.dart';

void main() {
  testWidgets('Flux app redirects to login when unauthenticated',
      (WidgetTester tester) async {
    await tester.pumpWidget(
      const ProviderScope(child: FluxApp()),
    );

    // Wait for auth check to complete (refresh will fail → unauthenticated)
    await tester.pumpAndSettle();

    // Should redirect to login screen (shows branded placeholder)
    expect(find.text('Login — coming in Phase 15'), findsOneWidget);
  });
}
