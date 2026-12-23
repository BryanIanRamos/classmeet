import 'package:flutter/widgets.dart';

/// Motion tokens (task 13.2), from the prototype's transitions.
///
/// The prototype animates in three ways: state changes (the DS Toggle's
/// "Change to") and its smart-animated page links take 300 ms ease-out, its
/// dissolves 200 ms ease-out, and the flashcard flip 160 ms in and 180 ms
/// out (kept by the flashcard deck). Elsewhere the app keeps the platform's
/// page and sheet transitions.
///
/// Every animated widget reads its duration through [of], which drops the
/// motion when the device asks for less ("Remove animations").
abstract final class AppMotion {
  /// State changes: a toggle's knob and track, the Create "+" turning into
  /// "✕", the Create sheet rising, an answer taking its colours.
  static const standard = Duration(milliseconds: 300);

  /// Cross-fades (the prototype's dissolve).
  static const fade = Duration(milliseconds: 200);

  /// The curve of both.
  static const curve = Curves.easeOut;

  /// [duration], or none when the device asks for reduced motion.
  static Duration of(BuildContext context, Duration duration) =>
      MediaQuery.maybeDisableAnimationsOf(context) ?? false
      ? Duration.zero
      : duration;
}
