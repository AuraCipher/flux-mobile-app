import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:quickchat_mobile/app/app.dart';

void main() {
  testWidgets('QuickChat app renders home page', (WidgetTester tester) async {
    await tester.pumpWidget(
      const ProviderScope(child: QuickChatApp()),
    );
    await tester.pumpAndSettle();

    expect(find.text('QuickChat'), findsWidgets);
    expect(find.text('Welcome to QuickChat'), findsOneWidget);
  });
}
