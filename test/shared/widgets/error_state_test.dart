import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flux/shared/widgets/error_state.dart';

void main() {
  group('ErrorState', () {
    testWidgets('renders the error message', (tester) async {
      await tester.pumpWidget(MaterialApp(
        home: Scaffold(body: ErrorState(message: 'Failed to load', onRetry: () {})),
      ));
      expect(find.text('Failed to load'), findsOneWidget);
      expect(find.text('Retry'), findsOneWidget);
    });

    testWidgets('invokes onRetry when tapped', (tester) async {
      var retried = 0;
      await tester.pumpWidget(MaterialApp(
        home: Scaffold(
          body: ErrorState(message: 'Failed', onRetry: () => retried++),
        ),
      ));

      await tester.tap(find.text('Retry'));
      await tester.pumpAndSettle();

      expect(retried, 1);
    });

    testWidgets('disables the retry button while retrying', (tester) async {
      var retried = 0;
      await tester.pumpWidget(MaterialApp(
        home: Scaffold(
          body: ErrorState(
            message: 'Failed',
            onRetry: () => retried++,
            isRetrying: true,
          ),
        ),
      ));

      await tester.tap(find.byType(FilledButton));
      await tester.pump();

      expect(retried, 0);
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
    });
  });
}
