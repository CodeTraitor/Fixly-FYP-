import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fixly/features/auth/splash_screen.dart';

void main() {
  testWidgets('Splash shows get started action when user is logged out', (tester) async {
    var continued = false;
    await tester.pumpWidget(MaterialApp(home: SplashScreen(isLoggedIn: false, onContinue: () => continued = true)));
    expect(find.text('Get started  →'), findsOneWidget);
    await tester.tap(find.text('Get started  →'));
    expect(continued, isTrue);
  });

  testWidgets('Splash hides get started action when user is logged in', (tester) async {
    await tester.pumpWidget(MaterialApp(home: SplashScreen(isLoggedIn: true, onContinue: () {})));
    expect(find.text('Get started  →'), findsNothing);
    await tester.pump(const Duration(milliseconds: 2100));
  });
}
