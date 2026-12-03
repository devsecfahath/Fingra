import 'package:flutter_test/flutter_test.dart';
import 'package:finger_reminder/main.dart';

void main() {
  testWidgets('App smoke test', (WidgetTester tester) async {
    await tester.pumpWidget(const FingerReminderApp());
    expect(find.text('FINGERPRINT COMPANION'), findsOneWidget);
  });
}
