import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/material.dart';

import 'package:hulipresyo/main.dart';

void main() {
  testWidgets('HuliPresyo App smoke test', (WidgetTester tester) async {
    // Build our app and trigger a frame.
    await tester.pumpWidget(const HuliPresyoApp());

    // Verify that the splash screen renders HuliPresyo title.
    expect(find.text('HuliPresyo'), findsOneWidget);

    // Pump to let the timer complete
    await tester.pumpAndSettle(const Duration(seconds: 3));
  });
}
