// This is a basic Flutter widget test.
//
// To perform an interaction with a widget in your test, use the WidgetTester
// utility in the flutter_test package. For example, you can send tap and scroll
// gestures. You can also use WidgetTester to find child widgets in the widget
// tree, read text, and verify that the values of widget properties are correct.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:auth_framework/auth/login_page.dart';

void main() {
  testWidgets('login screen is the auth entry point', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: LoginPage()));

    expect(find.text('Auth Framework'), findsOneWidget);
    expect(find.text('LOGIN'), findsOneWidget);
    expect(find.text('Belum punya akun? Daftar di sini'), findsOneWidget);
  });
}
