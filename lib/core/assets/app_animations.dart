/// Rive files (animated vector art), exported from the Rive editor with
/// "Export > For Runtime".
///
/// This file is plain Dart (no Flutter imports) so `tool/check_assets.dart`
/// can read it.
library;

abstract final class AppAnimations {
  /// The Boss Fight characters: the Hero Owl and the four enemies, one
  /// artboard each (D-38); and the power-up cards' props, one "Prop …"
  /// artboard each (D-47).
  static const bossFight = 'assets/rive/boss_fight.riv';

  /// Every file, for the asset check.
  static const all = [bossFight];
}
