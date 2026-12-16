import 'package:classmeet/data/local/device_prefs.dart';
import 'package:classmeet/data/models/quiz.dart';
import 'package:classmeet/data/providers.dart';
import 'package:classmeet/features/play/application/quiz_setup_controller.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

/// The game settings on the quiz setup (123) are remembered on the device
/// (D-22); the mode is not.
void main() {
  const args = (
    quizId: 'intro-computing',
    mode: GameMode.streakRun,
    format: null,
  );
  final setup = quizSetupControllerProvider(args);

  ProviderContainer open(MemoryDevicePrefs prefs) {
    final container = ProviderContainer(
      overrides: [devicePrefsProvider.overrideWithValue(prefs)],
      retry: (_, _) => null,
    );
    addTearDown(container.dispose);
    // Keep the auto-disposed controller alive for the test.
    container.listen(setup, (_, _) {});
    return container;
  }

  test('a first setup opens with the design defaults', () {
    final state = open(MemoryDevicePrefs()).read(setup);
    expect(state.mode, GameMode.streakRun);
    expect(state.settings.askBeforeReveal, isTrue);
    expect(state.settings.showComments, isTrue);
    expect(state.settings.timed, isFalse);
  });

  test('a setup opens with the settings saved last time', () {
    final prefs = MemoryDevicePrefs({
      PrefKeys.gameAskBeforeReveal: false,
      PrefKeys.gameTimed: true,
    });
    final state = open(prefs).read(setup);
    expect(state.settings.askBeforeReveal, isFalse);
    expect(state.settings.showComments, isTrue, reason: 'not saved yet');
    expect(state.settings.timed, isTrue);
  });

  test('each toggle is saved as it changes, and the next setup has it', () {
    final prefs = MemoryDevicePrefs();
    open(prefs).read(setup.notifier)
      ..setAskBeforeReveal(false)
      ..setShowComments(false)
      ..setTimed(true)
      ..selectMode(GameMode.standard);
    expect(prefs.values, {
      PrefKeys.gameAskBeforeReveal: false,
      PrefKeys.gameShowComments: false,
      PrefKeys.gameTimed: true,
    });

    final next = open(prefs).read(setup);
    expect(next.mode, GameMode.streakRun, reason: 'the mode is not saved');
    expect(next.settings.askBeforeReveal, isFalse);
    expect(next.settings.showComments, isFalse);
    expect(next.settings.timed, isTrue);
  });
}
