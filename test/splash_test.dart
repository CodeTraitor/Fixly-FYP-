import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fixly/features/auth/splash_screen.dart';

void main() {
  testWidgets('Splash renders Fixly logo and slogan', (tester) async {
    var continued = false;
    await tester.pumpWidget(MaterialApp(home: SplashScreen(onContinue: () => continued = true)));
    expect(find.text('Fixly'), findsOneWidget);
    expect(find.text('Civic reporting,'), findsOneWidget);
    expect(find.text('on the road.'), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 2300));
    expect(continued, isTrue);
  });
}
