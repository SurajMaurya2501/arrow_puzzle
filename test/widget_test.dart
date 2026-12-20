import 'package:arrow_puzzle/main.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('ArrowFlow renders GameWidget and home overlay cleanly', (
    WidgetTester tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(const ArrowFlowApp());
    await tester.pump(const Duration(milliseconds: 200));

    expect(find.text('ArrowFlow'), findsOneWidget);
    expect(find.text('Play'), findsOneWidget);
  });
}
