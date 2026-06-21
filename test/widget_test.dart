import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:t_manager/main.dart';
import 'package:t_manager/services/mock_auth_service.dart';

void main() {
  testWidgets('App starts on the auth screen when signed out',
      (WidgetTester tester) async {
    await tester.pumpWidget(TManagerApp(auth: MockAuthService()));
    await tester.pumpAndSettle();

    expect(find.text('Welcome back'), findsOneWidget);
    expect(find.widgetWithText(FilledButton, 'Sign in'), findsOneWidget);
  });

  testWidgets('Signing in lands on the home dashboard',
      (WidgetTester tester) async {
    await tester.pumpWidget(TManagerApp(auth: MockAuthService()));
    await tester.pumpAndSettle();

    final Finder fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), 'taylor@example.com');
    await tester.enterText(fields.at(1), 'secret123');

    await tester.tap(find.widgetWithText(FilledButton, 'Sign in'));
    await tester.pumpAndSettle();

    // Bottom nav + personalized greeting confirm we reached the app shell.
    expect(find.text('Home'), findsOneWidget);
    expect(find.textContaining('taylor'), findsWidgets);
  });
}
