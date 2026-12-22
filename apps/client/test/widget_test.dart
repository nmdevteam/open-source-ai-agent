import 'package:client/auth_screen.dart';
import 'package:client/updater.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('shows sign in', (tester) async {
    await tester.pumpWidget(MaterialApp(home: AuthScreen((_) {})));
    expect(find.text('Open Bot'), findsOneWidget);
  });

  test('compares versions numerically', () {
    expect(isNewer('v0.10.0', '0.9.0'), isTrue);
    expect(isNewer('v0.3.0', '0.3.0'), isFalse);
  });
}
