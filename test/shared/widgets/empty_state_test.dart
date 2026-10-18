import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flux/shared/widgets/empty_state.dart';

void main() {
  group('EmptyState', () {
    testWidgets('renders title and optional message', (tester) async {
      await tester.pumpWidget(const MaterialApp(
        home: Scaffold(
          body: EmptyState(
            icon: Icons.people_outline,
            title: 'No friends yet',
            message: 'Search for people to add!',
          ),
        ),
      ));

      expect(find.text('No friends yet'), findsOneWidget);
      expect(find.text('Search for people to add!'), findsOneWidget);
      expect(find.byIcon(Icons.people_outline), findsOneWidget);
    });

    testWidgets('omits the icon when none is provided', (tester) async {
      await tester.pumpWidget(const MaterialApp(
        home: Scaffold(body: EmptyState(title: 'Nothing here')),
      ));

      expect(find.text('Nothing here'), findsOneWidget);
      expect(find.byType(Icon), findsNothing);
    });

    testWidgets('invokes the action when provided', (tester) async {
      var tapped = 0;
      await tester.pumpWidget(MaterialApp(
        home: Scaffold(
          body: EmptyState(
            title: 'Empty',
            actionLabel: 'Reload',
            onAction: () => tapped++,
          ),
        ),
      ));

      await tester.tap(find.text('Reload'));
      await tester.pumpAndSettle();

      expect(tapped, 1);
    });

    testWidgets('does not render an action when only a label is given',
        (tester) async {
      await tester.pumpWidget(const MaterialApp(
        home: Scaffold(body: EmptyState(title: 'Empty', actionLabel: 'Reload')),
      ));

      expect(find.text('Reload'), findsNothing);
    });
  });
}
