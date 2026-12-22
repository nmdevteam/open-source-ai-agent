import 'package:client/main.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('launches on Home', (tester) async {
    await tester.pumpWidget(const AgentApp());
    expect(find.text('Home'), findsOneWidget);
  });
}
