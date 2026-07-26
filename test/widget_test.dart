import 'package:flutter_test/flutter_test.dart';
import 'package:showup/main.dart';

void main() {
  testWidgets('ShowUp app smoke test', (WidgetTester tester) async {
    await tester.pumpWidget(const ShowUpApp());
    expect(find.byType(ShowUpApp), findsOneWidget);
  });
}
