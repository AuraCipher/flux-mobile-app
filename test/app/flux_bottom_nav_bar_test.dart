import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flux/app/colors.dart';
import 'package:flux/app/flux_bottom_nav_bar.dart';
import 'package:flux/app/flux_nav_style.dart';

/// The five V1 destinations exactly as MainShell passes them.
const _destinations = [
  FluxNavDestination(icon: Icons.home_outlined, selectedIcon: Icons.home, label: 'Home'),
  FluxNavDestination(icon: Icons.smart_toy_outlined, selectedIcon: Icons.smart_toy, label: 'Ax'),
  FluxNavDestination(
    icon: Icons.chat_bubble_outline,
    selectedIcon: Icons.chat_bubble,
    label: 'Messages',
    emphasized: true,
  ),
  FluxNavDestination(icon: Icons.search, label: 'Search'),
  FluxNavDestination(icon: Icons.person_outline, selectedIcon: Icons.person, label: 'Profile'),
];

Future<void> _pumpBar(WidgetTester tester, {required int currentIndex}) {
  return tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        bottomNavigationBar: FluxBottomNavBar(
          currentIndex: currentIndex,
          onTap: (_) {},
          destinations: _destinations,
        ),
      ),
    ),
  );
}

/// The centre Message button's circular container (the only circular
/// decoration in the bar).
Finder _centerCircle() => find.byWidgetPredicate(
      (w) =>
          w is Container &&
          w.decoration is BoxDecoration &&
          (w.decoration! as BoxDecoration).shape == BoxShape.circle,
    );

void main() {
  testWidgets('renders exactly the five V1 destinations, no AI Magic', (tester) async {
    await _pumpBar(tester, currentIndex: 0);

    expect(find.byIcon(Icons.home), findsOneWidget); // selected Home (filled pair)
    expect(find.byIcon(Icons.smart_toy_outlined), findsOneWidget);
    expect(find.byIcon(Icons.chat_bubble_outline), findsOneWidget);
    expect(find.byIcon(Icons.search), findsOneWidget);
    expect(find.byIcon(Icons.person_outline), findsOneWidget);
    // AI Magic (`auto_awesome`) was removed from navigation.
    expect(find.byIcon(Icons.auto_awesome), findsNothing);
  });

  testWidgets('navigation order is Home, Ax, Messages, Search, Profile', (tester) async {
    await _pumpBar(tester, currentIndex: 0);

    final xs = [
      tester.getCenter(find.byIcon(Icons.home)).dx,
      tester.getCenter(find.byIcon(Icons.smart_toy_outlined)).dx,
      tester.getCenter(find.byIcon(Icons.chat_bubble_outline)).dx,
      tester.getCenter(find.byIcon(Icons.search)).dx,
      tester.getCenter(find.byIcon(Icons.person_outline)).dx,
    ];
    for (var i = 0; i < xs.length - 1; i++) {
      expect(xs[i] < xs[i + 1], isTrue,
          reason: 'destination $i must sit left of destination ${i + 1}');
    }
  });

  testWidgets('centre Message icon is slightly larger than the standard icons', (tester) async {
    await _pumpBar(tester, currentIndex: 0);

    final centerIcon = tester.widget<Icon>(
      find.descendant(of: _centerCircle(), matching: find.byType(Icon)),
    );
    final standardIcon = tester.widget<Icon>(find.byIcon(Icons.search));
    expect(centerIcon.size, 28);
    expect(standardIcon.size, 24);
  });

  testWidgets('centre Message button is raised above the standard items', (tester) async {
    await _pumpBar(tester, currentIndex: 0);

    final circleTop = tester.getTopRight(_centerCircle()).dy;
    final standardTop = tester.getTopRight(find.byIcon(Icons.search)).dy;
    expect(circleTop, lessThan(standardTop));
  });

  testWidgets('centre Message button has a restrained accent glow', (tester) async {
    await _pumpBar(tester, currentIndex: 0);

    final deco = tester.widget<Container>(_centerCircle()).decoration! as BoxDecoration;
    final shadows = deco.boxShadow ?? const <BoxShadow>[];
    expect(shadows.length, 1); // a single soft layer — not a neon ring
    expect(shadows.single.color, FluxColors.accent.withValues(alpha: 0.28));
  });

  testWidgets('centre Message button selected state: accent fill, white icon, stronger glow',
      (tester) async {
    await _pumpBar(tester, currentIndex: 2);

    final deco = tester.widget<Container>(_centerCircle()).decoration! as BoxDecoration;
    expect(deco.color, FluxColors.accent);
    expect(deco.boxShadow!.single.color, FluxColors.accent.withValues(alpha: 0.45));

    final centerIcon = tester.widget<Icon>(
      find.descendant(of: _centerCircle(), matching: find.byType(Icon)),
    );
    expect(centerIcon.color, FluxColors.white);
  });

  testWidgets('centre Message button unselected state: restrained but prominent', (tester) async {
    await _pumpBar(tester, currentIndex: 0);

    final deco = tester.widget<Container>(_centerCircle()).decoration! as BoxDecoration;
    expect(deco.color, FluxColors.surfaceVariant);

    final centerIcon = tester.widget<Icon>(
      find.descendant(of: _centerCircle(), matching: find.byType(Icon)),
    );
    expect(centerIcon.color, FluxColors.accent);
  });

  testWidgets('standard items switch icon pair and colour on selection', (tester) async {
    await _pumpBar(tester, currentIndex: 0);
    expect(tester.widget<Icon>(find.byIcon(Icons.home)).color, FluxColors.textPrimary);
    expect(tester.widget<Icon>(find.byIcon(Icons.smart_toy_outlined)).color,
        FluxColors.textDisabled);

    await _pumpBar(tester, currentIndex: 1); // Ax selected
    expect(find.byIcon(Icons.smart_toy), findsOneWidget); // filled pair shown
    expect(find.byIcon(Icons.home_outlined), findsOneWidget); // Home back to outline
    expect(find.byIcon(Icons.home), findsNothing);
  });

  testWidgets('every destination exposes button semantics with label and selected flag',
      (tester) async {
    final handle = tester.ensureSemantics();
    await _pumpBar(tester, currentIndex: 0);

    const labels = ['Home', 'Ax', 'Messages', 'Search', 'Profile'];
    for (final label in labels) {
      final node = tester.getSemantics(find.bySemanticsLabel(label));
      final flags = node.flagsCollection;
      expect(flags.isButton, isTrue, reason: label);
      expect(
        flags.isSelected.toBoolOrNull() ?? false,
        label == 'Home',
        reason: 'only the active destination is selected ($label)',
      );
    }
    handle.dispose();
  });

  testWidgets('tapping a destination reports its index', (tester) async {
    var tapped = -1;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          bottomNavigationBar: FluxBottomNavBar(
            currentIndex: 0,
            onTap: (i) => tapped = i,
            destinations: _destinations,
          ),
        ),
      ),
    );

    await tester.tap(find.byIcon(Icons.chat_bubble_outline));
    expect(tapped, 2);

    await tester.tap(find.byIcon(Icons.person_outline));
    expect(tapped, 4);
  });

  testWidgets('dock is a rounded floating surface with border and glow', (tester) async {
    await _pumpBar(tester, currentIndex: 0);

    final dock = tester.widget<Container>(
      find.byWidgetPredicate(
        (w) =>
            w is Container &&
            w.decoration is BoxDecoration &&
            (w.decoration! as BoxDecoration).borderRadius != null,
      ),
    );
    final deco = dock.decoration! as BoxDecoration;
    expect(deco.borderRadius, BorderRadius.circular(FluxNavStyle.barRadius));
    expect(deco.color, FluxNavStyle.surface);
    expect(deco.border!.top.color, FluxColors.borderDark);
    expect(deco.boxShadow, FluxNavStyle.dockGlow);
    expect(tester.getSize(find.byWidget(dock)).height, FluxNavStyle.dockHeight);
  });
}
