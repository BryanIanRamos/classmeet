import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/local/device_prefs.dart';
import '../../../data/providers.dart';

/// Settings → Accessibility → Theme (D-53): the phone's choice, light or
/// dark, kept on this device.
enum AppThemeChoice {
  system('Same as phone', ThemeMode.system),
  light('Light', ThemeMode.light),
  dark('Dark', ThemeMode.dark);

  const AppThemeChoice(this.label, this.mode);

  final String label;
  final ThemeMode mode;
}

/// Reads and saves the [AppThemeChoice]; `ClassMeetApp` paints with it.
class ThemeChoiceController extends Notifier<AppThemeChoice> {
  @override
  AppThemeChoice build() {
    final saved = ref
        .watch(devicePrefsProvider)
        .getString(PrefKeys.appearanceTheme);
    return AppThemeChoice.values.firstWhere(
      (c) => c.name == saved,
      orElse: () => AppThemeChoice.system,
    );
  }

  Future<void> set(AppThemeChoice choice) {
    state = choice;
    return writeOrReport(
      () => ref
          .read(devicePrefsProvider)
          .setString(PrefKeys.appearanceTheme, choice.name),
      what: 'the theme',
    );
  }
}

final themeChoiceProvider =
    NotifierProvider<ThemeChoiceController, AppThemeChoice>(
      ThemeChoiceController.new,
    );

/// The phone's light or dark setting, as it changes.
class PlatformBrightnessController extends Notifier<Brightness>
    with WidgetsBindingObserver {
  @override
  Brightness build() {
    final binding = WidgetsBinding.instance;
    binding.addObserver(this);
    ref.onDispose(() => binding.removeObserver(this));
    return binding.platformDispatcher.platformBrightness;
  }

  @override
  void didChangePlatformBrightness() {
    state = WidgetsBinding.instance.platformDispatcher.platformBrightness;
  }
}

final platformBrightnessProvider =
    NotifierProvider<PlatformBrightnessController, Brightness>(
      PlatformBrightnessController.new,
    );

/// Whether the app paints dark: the choice, or the phone's when it follows
/// the phone.
final darkModeProvider = Provider<bool>(
  (ref) => switch (ref.watch(themeChoiceProvider)) {
    AppThemeChoice.dark => true,
    AppThemeChoice.light => false,
    AppThemeChoice.system =>
      ref.watch(platformBrightnessProvider) == Brightness.dark,
  },
);
