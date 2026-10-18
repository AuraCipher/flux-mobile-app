import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flux/shared/widgets/flux_text_field.dart';

void main() {
  group('FluxTextField', () {
    testWidgets('renders hint and forwards text changes', (tester) async {
      String? changed;
      await tester.pumpWidget(MaterialApp(
        home: Scaffold(
          body: FluxTextField(
            hint: 'Username',
            onChanged: (v) => changed = v,
          ),
        ),
      ));

      expect(find.text('Username'), findsOneWidget);

      await tester.enterText(find.byType(TextField), 'alice');
      await tester.pump();

      expect(changed, 'alice');
    });

    testWidgets('invokes onSubmitted', (tester) async {
      String? submitted;
      await tester.pumpWidget(MaterialApp(
        home: Scaffold(
          body: FluxTextField(
            hint: 'Username',
            textInputAction: TextInputAction.done,
            onSubmitted: (v) => submitted = v,
          ),
        ),
      ));

      await tester.enterText(find.byType(TextField), 'alice');
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pump();

      expect(submitted, 'alice');
    });

    testWidgets('renders error text below the field', (tester) async {
      await tester.pumpWidget(const MaterialApp(
        home: Scaffold(
          body: FluxTextField(hint: 'Email', errorText: 'Invalid email'),
        ),
      ));

      expect(find.text('Invalid email'), findsOneWidget);
    });

    testWidgets('disables input when enabled is false', (tester) async {
      await tester.pumpWidget(const MaterialApp(
        home: Scaffold(body: FluxTextField(hint: 'Disabled', enabled: false)),
      ));

      final field = tester.widget<TextField>(find.byType(TextField));
      expect(field.enabled, isFalse);
    });

    testWidgets('obscures password text and toggles visibility', (tester) async {
      await tester.pumpWidget(const MaterialApp(
        home: Scaffold(
          body: FluxTextField(hint: 'Password', obscureText: true),
        ),
      ));

      final field = tester.widget<TextField>(find.byType(TextField));
      expect(field.obscureText, isTrue);
      expect(find.byIcon(Icons.visibility_off_outlined), findsOneWidget);

      await tester.tap(find.byIcon(Icons.visibility_off_outlined));
      await tester.pump();

      final fieldAfter = tester.widget<TextField>(find.byType(TextField));
      expect(fieldAfter.obscureText, isFalse);
      expect(find.byIcon(Icons.visibility_outlined), findsOneWidget);
    });
  });
}
