import 'package:classmeet/core/widgets/feedback/app_alert.dart';
import 'package:classmeet/core/widgets/selection/app_answer_option.dart';
import 'package:classmeet/features/play/presentation/widgets/frost_overlay.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'render_harness.dart';

/// The ice over the 1v1 screen while a Freeze holds the user's answer, over
/// a stand-in round (the computer rival picks its own cards, so the real
/// screen can't be made to freeze here).
void main() {
  testWidgets('frost', (tester) async {
    await renderScreen(
      tester,
      'quiz-battle/09_frozen',
      Stack(
        children: [
          Scaffold(
            body: SafeArea(
              child: ListView(
                padding: const EdgeInsets.all(20),
                children: [
                  const SizedBox(height: 160),
                  const Text(
                    'Which part of the computer runs the instructions?',
                  ),
                  const SizedBox(height: 12),
                  const AppAlert(
                    title: 'Frozen: your answer unlocks in 4 seconds',
                    tone: AppAlertTone.info,
                  ),
                  const SizedBox(height: 16),
                  for (final label in ['CPU', 'RAM', 'Hard drive', 'Monitor'])
                    Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: AppAnswerOption(
                        label: label,
                        state: AppAnswerOptionState.idle,
                        onTap: null,
                      ),
                    ),
                ],
              ),
            ),
          ),
          const Positioned.fill(child: FrostOverlay(frozen: true)),
        ],
      ),
      settle: false,
      prepare: (t) => t.pump(FrostOverlay.fallTime * 0.3),
    );
  });
}
