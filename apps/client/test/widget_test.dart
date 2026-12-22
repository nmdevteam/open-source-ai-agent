import 'package:client/main.dart';
import 'package:client/updater.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('launches on Home', (tester) async {
    await tester.pumpWidget(const AgentApp());
    expect(find.text('Coming next'), findsOneWidget);
  });

  test('compares versions numerically', () {
    expect(isNewer('v0.10.0', '0.9.0'), isTrue);
    expect(isNewer('v0.2.0', '0.2.0'), isFalse);
  });
}
