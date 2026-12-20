import 'package:arrow_puzzle/main.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('ArrowFlow renders animated home overlay with Start button', (
    WidgetTester tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(const ArrowFlowApp());
    await tester.pump(const Duration(milliseconds: 250));

    expect(find.text('ArrowFlow'), findsOneWidget);
    expect(find.text('Start'), findsOneWidget);
    expect(find.text('Zen'), findsOneWidget);
    expect(find.text('Blitz 60s'), findsOneWidget);
  });

  testWidgets('ArrowFlow displays Continue with saved progress level', (
    WidgetTester tester,
  ) async {
    SharedPreferences.setMockInitialValues({
      'af_current_level': 6,
      'af_max_unlocked_level': 6,
      'af_high_score': 420,
    });
    await tester.pumpWidget(const ArrowFlowApp());
    await tester.pump(const Duration(milliseconds: 250));

    expect(find.text('Continue · Level 6'), findsOneWidget);
    expect(find.text('BEST  420'), findsOneWidget);
  });
}
