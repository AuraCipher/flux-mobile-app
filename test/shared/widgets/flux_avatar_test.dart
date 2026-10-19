import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flux/app/colors.dart';
import 'package:flux/shared/widgets/flux_avatar.dart';

Finder _avatarWithGradient() => find.byWidgetPredicate(
      (widget) =>
          widget is Container &&
          widget.decoration is BoxDecoration &&
          (widget.decoration as BoxDecoration).shape == BoxShape.circle &&
          (widget.decoration as BoxDecoration).gradient is LinearGradient,
    );

Finder _ringContainer(Color color) => find.byWidgetPredicate(
      (widget) =>
          widget is Container &&
          widget.decoration is BoxDecoration &&
          (widget.decoration as BoxDecoration).color == color &&
          (widget.decoration as BoxDecoration).shape == BoxShape.circle,
    );

void main() {
  group('FluxAvatar', () {
    testWidgets('renders the fallback letter when no image is provided',
        (tester) async {
      await tester.pumpWidget(const MaterialApp(
        home: Scaffold(
          body: FluxAvatar(fallbackLetter: 'John Doe'),
        ),
      ));

      expect(find.text('J'), findsOneWidget);
    });

    testWidgets('applies custom fallback colors', (tester) async {
      await tester.pumpWidget(const MaterialApp(
        home: Scaffold(
          body: FluxAvatar(
            fallbackLetter: 'Jane',
            fallbackColor: FluxColors.accent,
            fallbackTextColor: FluxColors.white,
          ),
        ),
      ));

      final container = tester.widget<Container>(find.byWidgetPredicate(
        (widget) => widget is Container && widget.color == FluxColors.accent,
      ));
      expect(container.color, FluxColors.accent);
      expect((tester.widget<Text>(find.text('J')).style)!.color,
          FluxColors.white);
    });

    testWidgets('honors a custom size', (tester) async {
      await tester.pumpWidget(const MaterialApp(
        home: Scaffold(body: FluxAvatar(fallbackLetter: 'A', size: 80)),
      ));

      final box = tester.getSize(find.byType(FluxAvatar));
      expect(box.width, 80);
      expect(box.height, 80);
    });

    testWidgets('renders the online indicator when enabled', (tester) async {
      await tester.pumpWidget(const MaterialApp(
        home: Scaffold(
          body: FluxAvatar(fallbackLetter: 'A', showOnline: true),
        ),
      ));

      final dot = find.byWidgetPredicate(
        (widget) =>
            widget is Container &&
            widget.decoration is BoxDecoration &&
            (widget.decoration as BoxDecoration).color == FluxColors.online &&
            (widget.decoration as BoxDecoration).shape == BoxShape.circle,
      );
      expect(dot, findsOneWidget);
    });

    testWidgets('does not render the online indicator by default',
        (tester) async {
      await tester.pumpWidget(const MaterialApp(
        home: Scaffold(body: FluxAvatar(fallbackLetter: 'A')),
      ));

      final dot = find.byWidgetPredicate(
        (widget) =>
            widget is Container &&
            widget.decoration is BoxDecoration &&
            (widget.decoration as BoxDecoration).color == FluxColors.online,
      );
      expect(dot, findsNothing);
    });

    testWidgets('uses a gradient ring by default and a flat ring when disabled',
        (tester) async {
      await tester.pumpWidget(const MaterialApp(
        home: Scaffold(body: FluxAvatar(fallbackLetter: 'A')),
      ));
      expect(_avatarWithGradient(), findsOneWidget);

      await tester.pumpWidget(const MaterialApp(
        home: Scaffold(body: FluxAvatar(fallbackLetter: 'A', isGradient: false)),
      ));
      expect(_avatarWithGradient(), findsNothing);
    });

    testWidgets('renders an icon fallback when provided', (tester) async {
      await tester.pumpWidget(const MaterialApp(
        home: Scaffold(body: FluxAvatar(fallbackIcon: Icons.person)),
      ));

      expect(find.byIcon(Icons.person), findsOneWidget);
      expect(find.text('?'), findsNothing);
    });

    testWidgets('applies a custom icon fallback color', (tester) async {
      await tester.pumpWidget(const MaterialApp(
        home: Scaffold(
          body: FluxAvatar(
            fallbackIcon: Icons.group,
            fallbackIconColor: FluxColors.error,
          ),
        ),
      ));

      expect((tester.widget<Icon>(find.byIcon(Icons.group)).color),
          FluxColors.error);
    });

    testWidgets('keeps the default letter fallback when no icon is provided',
        (tester) async {
      await tester.pumpWidget(const MaterialApp(
        home: Scaffold(body: FluxAvatar(fallbackLetter: 'Alice')),
      ));

      expect(find.text('A'), findsOneWidget);
      expect(find.byType(Icon), findsNothing);
    });

    testWidgets('renders no ring when showRing is false', (tester) async {
      await tester.pumpWidget(const MaterialApp(
        home: Scaffold(
          body: FluxAvatar(
            fallbackLetter: 'A',
            isGradient: false,
            showRing: false,
          ),
        ),
      ));

      expect(_ringContainer(FluxColors.card), findsNothing);
      expect(_ringContainer(FluxColors.background), findsNothing);
      expect(_avatarWithGradient(), findsNothing);

      // The fallback still renders, directly inside the circular clip.
      expect(find.text('A'), findsOneWidget);
      final fill = tester.widget<Container>(find.byWidgetPredicate(
        (widget) =>
            widget is Container &&
            widget.decoration == null &&
            widget.color == FluxColors.card,
      ));
      expect(fill.color, FluxColors.card);

      // Dimensions are preserved without the ring.
      final box = tester.getSize(find.byType(FluxAvatar));
      expect(box.width, 44);
      expect(box.height, 44);
    });

    testWidgets('shows a flat ring by default when isGradient is false',
        (tester) async {
      await tester.pumpWidget(const MaterialApp(
        home: Scaffold(
          body: FluxAvatar(
            fallbackLetter: 'A',
            isGradient: false,
          ),
        ),
      ));

      expect(_ringContainer(FluxColors.card), findsOneWidget);
      expect(_ringContainer(FluxColors.background), findsOneWidget);
      expect(_avatarWithGradient(), findsNothing);
      expect(find.text('A'), findsOneWidget);
    });

    testWidgets('keeps the gradient ring by default', (tester) async {
      await tester.pumpWidget(const MaterialApp(
        home: Scaffold(body: FluxAvatar(fallbackLetter: 'A')),
      ));

      expect(_avatarWithGradient(), findsOneWidget);
      expect(_ringContainer(FluxColors.card), findsNothing);
      expect(_ringContainer(FluxColors.background), findsOneWidget);
      expect(find.text('A'), findsOneWidget);
    });

    testWidgets(
        'renders an icon fallback without a ring when showRing is false',
        (tester) async {
      await tester.pumpWidget(const MaterialApp(
        home: Scaffold(
          body: FluxAvatar(
            fallbackIcon: Icons.person,
            isGradient: false,
            showRing: false,
          ),
        ),
      ));

      expect(find.byIcon(Icons.person), findsOneWidget);
      expect(find.text('?'), findsNothing);
      expect(_ringContainer(FluxColors.card), findsNothing);
      expect(_ringContainer(FluxColors.background), findsNothing);
    });

    testWidgets('online indicator renders independently of showRing',
        (tester) async {
      await tester.pumpWidget(const MaterialApp(
        home: Scaffold(
          body: FluxAvatar(
            fallbackLetter: 'A',
            isGradient: false,
            showRing: false,
            showOnline: true,
          ),
        ),
      ));

      final dot = find.byWidgetPredicate(
        (widget) =>
            widget is Container &&
            widget.decoration is BoxDecoration &&
            (widget.decoration as BoxDecoration).color == FluxColors.online &&
            (widget.decoration as BoxDecoration).shape == BoxShape.circle,
      );
      expect(dot, findsOneWidget);
      expect(find.text('A'), findsOneWidget);
      expect(_ringContainer(FluxColors.card), findsNothing);
      expect(_ringContainer(FluxColors.background), findsNothing);
    });
  });
}
