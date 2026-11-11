import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flux/features/home/tabs/home_tab.dart';

void main() {
  testWidgets('Home tab shows the Coming Soon state', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: Scaffold(body: HomeTab())));

    expect(find.text('Home'), findsOneWidget);
    expect(find.text('Something new is coming to Flux.'), findsOneWidget);
    expect(find.text('COMING SOON'), findsOneWidget);
    expect(find.byIcon(Icons.home_outlined), findsOneWidget);
  });

  testWidgets('Coming Soon content is horizontally centred', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: Scaffold(body: HomeTab())));

    // Default test surface is 800x600 logical pixels.
    expect(tester.getCenter(find.text('Home')).dx, closeTo(400, 1));
  });

  testWidgets('placeholder only — no feed or interactive actions behind it yet',
      (tester) async {
    await tester.pumpWidget(const MaterialApp(home: Scaffold(body: HomeTab())));

    expect(find.byType(ListView), findsNothing);
    expect(find.byType(FloatingActionButton), findsNothing);
  });
}
