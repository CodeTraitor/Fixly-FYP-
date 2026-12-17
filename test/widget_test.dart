import 'package:flutter_test/flutter_test.dart';
import 'package:fixly/app/fixly_app.dart';

void main() {
  testWidgets('Fixly app boots to splash', (tester) async {
    await tester.pumpWidget(const FixlyApp());
    expect(find.text('Fixly'), findsWidgets);
  });
}
