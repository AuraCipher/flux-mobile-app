import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flux/features/notifications/presentation/notifications_page.dart';

/// Helper to wrap NotificationsPage in a ProviderScope + MaterialApp
/// for widget testing.
Widget createTestApp() {
  return const ProviderScope(
    child: MaterialApp(
      home: NotificationsPage(),
    ),
  );
}

/// Find text rendered inside a RichText widget (which uses TextSpans).
/// Falls back to find.text for plain Text widgets.
Finder findRichText(String content) {
  return find.byWidgetPredicate(
    (widget) {
      if (widget is Text && widget.data == content) return true;
      if (widget is RichText) {
        return widget.text.toPlainText().contains(content);
      }
      return false;
    },
  );
}

void main() {
  group('NotificationsPage', () {
    testWidgets('1. renders AppBar with title Activity and back arrow',
        (tester) async {
      await tester.pumpWidget(createTestApp());

      expect(find.text('Activity'), findsOneWidget);
      expect(find.byIcon(Icons.arrow_back), findsOneWidget);
    });

    testWidgets('2. renders Mark all read button in AppBar',
        (tester) async {
      await tester.pumpWidget(createTestApp());

      expect(find.text('Mark all read'), findsOneWidget);
    });

    testWidgets('3. displays notification list with multiple items',
        (tester) async {
      await tester.pumpWidget(createTestApp());

      expect(find.byType(ListView), findsOneWidget);
      // ListTile divider presence confirms multiple items
      expect(find.byType(Divider), findsAtLeast(1));
    });

    testWidgets('4. shows unread blue dot for unread notifications',
        (tester) async {
      await tester.pumpWidget(createTestApp());

      final dots = find.byWidgetPredicate(
        (widget) =>
            widget is Container &&
            widget.decoration is BoxDecoration &&
            (widget.decoration as BoxDecoration).color ==
                const Color(0xFF0095F6) &&
            (widget.decoration as BoxDecoration).shape == BoxShape.circle,
      );
      expect(dots, findsAtLeast(1));
    });

    testWidgets('5. renders person_add icon for follow notifications',
        (tester) async {
      await tester.pumpWidget(createTestApp());

      // The first notification uses person_add icon
      expect(find.byIcon(Icons.person_add), findsAtLeast(1));
    });

    testWidgets('6. renders heart icon for like notifications',
        (tester) async {
      await tester.pumpWidget(createTestApp());

      expect(find.byIcon(Icons.favorite), findsOneWidget);
    });

    testWidgets('7. displays RichText for each notification item',
        (tester) async {
      await tester.pumpWidget(createTestApp());

      // Each notification tile uses RichText for title + subtitle
      expect(find.byType(RichText), findsAtLeast(5));
    });

    testWidgets('8. shows timestamp text for each notification',
        (tester) async {
      await tester.pumpWidget(createTestApp());

      expect(find.text('2m'), findsOneWidget);
      expect(find.text('15m'), findsOneWidget);
      expect(find.text('1h'), findsOneWidget);
      expect(find.text('2h'), findsOneWidget);
      expect(find.text('1d'), findsOneWidget);
    });

    testWidgets('9. tapping back arrow pops the page without error',
        (tester) async {
      await tester.pumpWidget(createTestApp());

      // Tap the back arrow — should pop the page cleanly
      await tester.tap(find.byIcon(Icons.arrow_back));
      await tester.pumpAndSettle();

      // Verify no error occurred by checking the page is gone
      expect(find.byType(NotificationsPage), findsNothing);
    });

    testWidgets('10. notification icons render with correct types',
        (tester) async {
      await tester.pumpWidget(createTestApp());

      // Verify all expected icon types are rendered
      expect(find.byIcon(Icons.person_add), findsAtLeast(1));
      expect(find.byIcon(Icons.favorite), findsOneWidget);
      expect(find.byIcon(Icons.chat_bubble_outline), findsAtLeast(1));
      expect(find.byIcon(Icons.reply), findsOneWidget);
      expect(find.byIcon(Icons.trending_up), findsOneWidget);
      expect(find.byIcon(Icons.alternate_email), findsOneWidget);
    });
  });
}
