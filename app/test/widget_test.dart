import 'package:flutter_test/flutter_test.dart';
import 'package:veraki/main.dart';

void main() {
  testWidgets('VeraKI starts on mandatory login screen', (WidgetTester tester) async {
    await tester.pumpWidget(const VeraKiApp());
    await tester.pump();
    expect(find.text('VeraKI'), findsWidgets);
  });
}
