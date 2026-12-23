import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/local/device_prefs.dart';
import '../../../data/providers.dart';

/// How big the app's text is, on top of the phone's own text size.
enum AppTextSize {
  standard('Default', 1),
  large('Large', 1.15),
  larger('Larger', 1.3);

  const AppTextSize(this.label, this.factor);

  final String label;

  /// What the phone's text scale is multiplied by.
  final double factor;
}

/// Settings → Accessibility (GAP-74): the app's own text size, reduced
/// motion and bold text, kept on this device. Each adds to what the phone
/// asks for; none can turn the phone's setting off.
final class AccessibilitySettings {
  const AccessibilitySettings({
    this.textSize = AppTextSize.standard,
    this.reduceMotion = false,
    this.boldText = false,
  });

  final AppTextSize textSize;
  final bool reduceMotion;
  final bool boldText;

  AccessibilitySettings copyWith({
    AppTextSize? textSize,
    bool? reduceMotion,
    bool? boldText,
  }) => AccessibilitySettings(
    textSize: textSize ?? this.textSize,
    reduceMotion: reduceMotion ?? this.reduceMotion,
    boldText: boldText ?? this.boldText,
  );

  /// The phone's [media] with these settings added.
  MediaQueryData applyTo(MediaQueryData media) {
    if (textSize == AppTextSize.standard && !reduceMotion && !boldText) {
      return media;
    }
    return media.copyWith(
      textScaler: textSize == AppTextSize.standard
          ? media.textScaler
          : _Scaled(media.textScaler, textSize.factor),
      disableAnimations: media.disableAnimations || reduceMotion,
      boldText: media.boldText || boldText,
    );
  }
}

/// The phone's scaler, then [factor].
final class _Scaled extends TextScaler {
  const _Scaled(this.base, this.factor);

  final TextScaler base;
  final double factor;

  @override
  double scale(double fontSize) => base.scale(fontSize) * factor;

  @override
  // The interface's own deprecated member; a linear guess for old callers.
  // ignore: deprecated_member_use
  double get textScaleFactor => base.scale(14) / 14 * factor;

  @override
  bool operator ==(Object other) =>
      other is _Scaled && other.base == base && other.factor == factor;

  @override
  int get hashCode => Object.hash(base, factor);
}

/// Reads and saves [AccessibilitySettings]. The app applies them above every
/// page (`ClassMeetApp`), so a change shows at once.
class AccessibilityController extends Notifier<AccessibilitySettings> {
  DevicePrefs get _prefs => ref.read(devicePrefsProvider);

  @override
  AccessibilitySettings build() {
    final prefs = ref.watch(devicePrefsProvider);
    final size = prefs.getString(PrefKeys.a11yTextSize);
    return AccessibilitySettings(
      textSize: AppTextSize.values.firstWhere(
        (s) => s.name == size,
        orElse: () => AppTextSize.standard,
      ),
      reduceMotion: prefs.getBool(PrefKeys.a11yReduceMotion) ?? false,
      boldText: prefs.getBool(PrefKeys.a11yBoldText) ?? false,
    );
  }

  Future<void> setTextSize(AppTextSize size) {
    state = state.copyWith(textSize: size);
    return writeOrReport(
      () => _prefs.setString(PrefKeys.a11yTextSize, size.name),
      what: 'the text size',
    );
  }

  Future<void> setReduceMotion({required bool on}) {
    state = state.copyWith(reduceMotion: on);
    return writeOrReport(
      () => _prefs.setBool(PrefKeys.a11yReduceMotion, on),
      what: 'reduced motion',
    );
  }

  Future<void> setBoldText({required bool on}) {
    state = state.copyWith(boldText: on);
    return writeOrReport(
      () => _prefs.setBool(PrefKeys.a11yBoldText, on),
      what: 'bold text',
    );
  }
}

final accessibilityProvider =
    NotifierProvider<AccessibilityController, AccessibilitySettings>(
      AccessibilityController.new,
    );
