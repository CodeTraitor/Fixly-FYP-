import 'package:flutter_test/flutter_test.dart';
import 'package:fixly/features/auth/splash_screen.dart';
import 'package:flutter/material.dart';

void main() {
  testWidgets('Fixly App Splash Screen Test', (WidgetTester tester) async {
    await tester.pumpWidget(MaterialApp(home: SplashScreen(onContinue: () {})));
    expect(find.text('Make your city better'), findsOneWidget);
  });
}
