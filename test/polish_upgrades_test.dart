import 'package:arrow_puzzle/theme/palette.dart';
import 'package:arrow_puzzle/ui/widgets/game_transition_loader.dart';
import 'package:arrow_puzzle/ui/widgets/heart_loss_feedback.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('GameTransitionLoader fades in with label and blocks taps', (
    WidgetTester tester,
  ) async {
    final notifier = ValueNotifier<TransitionOverlayState>(
      const TransitionOverlayState.hidden(),
    );
    var tapCount = 0;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Stack(
            children: [
              Center(
                child: ElevatedButton(
                  onPressed: () => tapCount++,
                  child: const Text('Tap Me'),
                ),
              ),
              GameTransitionLoader(
                stateListenable: notifier,
                palette: ArrowPalette.obsidianFlow,
              ),
            ],
          ),
        ),
      ),
    );

    expect(find.text('Preparing Level 21...'), findsNothing);

    notifier.value = const TransitionOverlayState(
      isVisible: true,
      label: 'Preparing Level 21...',
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 140));

    expect(find.text('Preparing Level 21...'), findsOneWidget);

    await tester.tap(find.text('Tap Me'), warnIfMissed: false);
    expect(tapCount, 0);

    notifier.value = const TransitionOverlayState(
      isVisible: true,
      label: 'Resetting board...',
    );
    await tester.pump();
    expect(find.text('Resetting board...'), findsOneWidget);

    notifier.value = const TransitionOverlayState.hidden();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 220));
    expect(find.text('Resetting board...'), findsNothing);

    notifier.dispose();
  });

  testWidgets('HeartLossFeedbackOverlay animates cleanly on trigger', (
    WidgetTester tester,
  ) async {
    final trigger = ValueNotifier<int>(0);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Stack(
            fit: StackFit.expand,
            children: [
              HeartLossFeedbackOverlay(
                triggerListenable: trigger,
                palette: ArrowPalette.paperAndInk,
              ),
            ],
          ),
        ),
      ),
    );

    trigger.value += 1;
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 120));
    await tester.pump(const Duration(milliseconds: 260));
    await tester.pump(const Duration(milliseconds: 250));

    expect(tester.takeException(), isNull);
    trigger.dispose();
  });
}
