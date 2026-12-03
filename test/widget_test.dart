// Basic test: checks that the login page shows up.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:personal_calander/screens/login.dart';

void main() {
  testWidgets('Login page shows the app name', (WidgetTester tester) async {
    await tester.pumpWidget(const MaterialApp(home: LoginScreen()));

    expect(find.text('DC Planner'), findsOneWidget);
    expect(find.text('Log in'), findsOneWidget);
  });
}
