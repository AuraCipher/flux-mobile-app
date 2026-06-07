import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flux/app/app.dart';

void main() {
  testWidgets('Flux app renders home page', (WidgetTester tester) async {
    await tester.pumpWidget(
      const ProviderScope(child: FluxApp()),
    );
    await tester.pumpAndSettle();

    expect(find.text('Flux'), findsWidgets);
    expect(find.text('Welcome to Flux'), findsOneWidget);
  });
}
