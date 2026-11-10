import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flux/app/colors.dart';
import 'package:flux/shared/widgets/flux_password_requirements.dart';

Widget _wrap(String password) => MaterialApp(
      home: Scaffold(
        body: FluxPasswordRequirements(password: password),
      ),
    );

void main() {
  group('FluxPasswordRequirements', () {
    testWidgets('renders all five requirement labels', (tester) async {
      await tester.pumpWidget(_wrap(''));

      expect(find.text('8+ characters'), findsOneWidget);
      expect(find.text('Uppercase letter'), findsOneWidget);
      expect(find.text('Lowercase letter'), findsOneWidget);
      expect(find.text('Number'), findsOneWidget);
      expect(find.text('Special character'), findsOneWidget);
    });

    testWidgets('empty password shows every row unmet', (tester) async {
      await tester.pumpWidget(_wrap(''));

      expect(find.byIcon(Icons.check_circle), findsNothing);
      expect(find.byIcon(Icons.radio_button_unchecked), findsNWidgets(5));

      final label = tester.widget<Text>(find.text('Special character'));
      expect(label.style?.color, FluxColors.textSecondary);
    });

    testWidgets('marks only the met requirements for a partial password',
        (tester) async {
      // Has length, upper, lower — no digit, no special character.
      await tester.pumpWidget(_wrap('Password'));

      expect(find.byIcon(Icons.check_circle), findsNWidgets(3));
      expect(find.byIcon(Icons.radio_button_unchecked), findsNWidgets(2));
    });

    testWidgets('marks every row met and brightens labels when satisfied',
        (tester) async {
      await tester.pumpWidget(_wrap('Password1!'));

      expect(find.byIcon(Icons.check_circle), findsNWidgets(5));
      expect(find.byIcon(Icons.radio_button_unchecked), findsNothing);

      final label = tester.widget<Text>(find.text('Special character'));
      expect(label.style?.color, FluxColors.textPrimary);
    });

    testWidgets('updates as the password changes', (tester) async {
      await tester.pumpWidget(_wrap(''));

      expect(find.byIcon(Icons.check_circle), findsNothing);

      await tester.pumpWidget(_wrap('Passw0rd9!'));

      expect(find.byIcon(Icons.check_circle), findsNWidgets(5));
    });
  });
}
