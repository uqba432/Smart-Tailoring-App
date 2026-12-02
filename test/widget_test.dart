import 'package:flutter_test/flutter_test.dart';

import 'package:smart_tailoring_app/main.dart';

void main() {
  testWidgets('Smart Tailoring app smoke test', (WidgetTester tester) async {
    // Start the app using a test startup error.
    // This avoids requiring Firebase initialization in this widget test.
    await tester.pumpWidget(
      const SmartTailoringApp(startupError: 'Test startup message'),
    );

    // Verify that the app starts and displays its error screen.
    expect(find.text('Connection issue'), findsOneWidget);

    expect(find.text('Test startup message'), findsOneWidget);

    expect(find.text('Try again'), findsOneWidget);
  });
}
