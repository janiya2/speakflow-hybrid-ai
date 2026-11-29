import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:language_coach_app/main.dart';

void main() {
  testWidgets('App smoke test', (WidgetTester tester) async {
    await tester.pumpWidget(const LanguageCoachApp());
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.byType(LanguageCoachApp), findsOneWidget);
    // Dispose splash tree cleanly so periodic timers do not linger after test exit
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
