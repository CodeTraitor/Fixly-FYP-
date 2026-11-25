import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fixly/features/auth/splash_screen.dart';

void main() {
  testWidgets('Splash shows the agreed slogan and onboarding action', (tester) async {
    var continued = false;
    await tester.pumpWidget(MaterialApp(home: SplashScreen(onContinue: () => continued = true)));
    expect(find.text('Make your city better'), findsOneWidget);
    expect(find.text('Get started  →'), findsOneWidget);
    await tester.tap(find.text('Get started  →'));
    expect(continued, isTrue);
  });
}
