import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flux/app/colors.dart';
import 'package:flux/shared/widgets/flux_avatar.dart';

Finder _avatarWithGradient() => find.byWidgetPredicate(
      (widget) =>
          widget is Container &&
          widget.decoration is BoxDecoration &&
          (widget.decoration as BoxDecoration).gradient is LinearGradient,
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
  });
}
