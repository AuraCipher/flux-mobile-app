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
        body: FluxTopBar(
          unreadCount: unreadCount,
          onNotificationsTap: onNotificationsTap ?? () {},
        ),
      ),
    ),
  );
}

void main() {
  testWidgets('top bar is a rounded floating surface with border and quiet glow',
      (tester) async {
    await _pumpTopBar(tester);

    final bar = tester.widget<Container>(
      find.byWidgetPredicate(
        (w) =>
            w is Container &&
            w.decoration is BoxDecoration &&
            (w.decoration! as BoxDecoration).borderRadius != null,
      ),
    );
    final deco = bar.decoration! as BoxDecoration;
    expect(deco.borderRadius, BorderRadius.circular(FluxNavStyle.barRadius));
    expect(deco.color, FluxNavStyle.surface);
    expect(deco.border!.top.color, FluxColors.borderDark);
    expect(deco.boxShadow, FluxNavStyle.topBarGlow); // quieter than the dock's
    expect(tester.getSize(find.byWidget(bar)).height, FluxNavStyle.topBarHeight);
  });

  testWidgets('wordmark stays visually centred regardless of the notification action',
      (tester) async {
    await _pumpTopBar(tester, unreadCount: 0);
    expect(tester.getCenter(find.text('flux')).dx, closeTo(400, 1));

    await _pumpTopBar(tester, unreadCount: 3); // badge widens the action side
    expect(tester.getCenter(find.text('flux')).dx, closeTo(400, 1));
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
