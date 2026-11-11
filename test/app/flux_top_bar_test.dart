import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flux/app/colors.dart';
import 'package:flux/app/flux_nav_style.dart';
import 'package:flux/app/flux_top_bar.dart';

Future<void> _pumpTopBar(
  WidgetTester tester, {
  int unreadCount = 0,
  VoidCallback? onNotificationsTap,
}) {
  return tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        backgroundColor: Colors.black,
        body: FluxTopBar(
          unreadCount: unreadCount,
          onNotificationsTap: onNotificationsTap ?? () {},
        ),
      ),
    ),
  );
}

void main() {
  testWidgets('header is flat: no surface container, border or glow', (tester) async {
    await _pumpTopBar(tester);

    // Instagram-like: seamless with the black page — the badge container is
    // the only decorated widget and it is absent at zero unread.
    expect(
      find.byWidgetPredicate((w) => w is Container && w.decoration != null),
      findsNothing,
    );
    expect(tester.getSize(find.byType(FluxTopBar)).height, FluxNavStyle.topBarHeight);
  });

  testWidgets('wordmark sits left, notification action right (Instagram layout)',
      (tester) async {
    await _pumpTopBar(tester, unreadCount: 3);

    // Default test surface is 800 wide: wordmark anchored to the left
    // padding, action anchored to the right edge.
    expect(tester.getTopLeft(find.text('flux')).dx, closeTo(16, 4));
    // Logo-scale wordmark — clearly a brand mark, not a small label.
    expect(tester.getSize(find.text('flux')).height, greaterThan(36));
    expect(
      tester.getTopRight(find.byIcon(Icons.favorite_border)).dx,
      greaterThan(700),
    );
    expect(find.text('3'), findsOneWidget); // badge alongside the action
  });

  testWidgets('notification action preserved and tappable', (tester) async {
    var taps = 0;
    await _pumpTopBar(tester, onNotificationsTap: () => taps++);

    expect(find.byIcon(Icons.favorite_border), findsOneWidget);
    expect(
      tester.widget<Icon>(find.byIcon(Icons.favorite_border)).color,
      FluxColors.textPrimary,
    );

    await tester.tap(find.byIcon(Icons.favorite_border));
    expect(taps, 1);
  });

  testWidgets('unread badge appears with the count and hides at zero', (tester) async {
    await _pumpTopBar(tester, unreadCount: 0);
    expect(find.text('0'), findsNothing);

    await _pumpTopBar(tester, unreadCount: 3);
    expect(find.text('3'), findsOneWidget);
  });
}
