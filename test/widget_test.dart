import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:yevmiye_takip/screens/startup_screen.dart';

void main() {
  testWidgets('StartupScreen renders app title', (WidgetTester tester) async {
    await tester.pumpWidget(const MaterialApp(home: StartupScreen()));
    expect(find.text('Yevmiye Takip'), findsOneWidget);
  });
}
