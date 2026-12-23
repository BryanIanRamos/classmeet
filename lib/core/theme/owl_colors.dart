import 'package:flutter/painting.dart';

/// The four feather shades the Hero Owl's Rive art takes (D-44): its body,
/// the light on its head and chest, the near wing, and the far wing's
/// feather lines.
typedef OwlShades = ({Color base, Color light, Color mid, Color dark});

/// The colours a student can dress their owl in (D-44). These are art
/// colours for the Rive file, not UI roles: screens show them only as the
/// owl itself and as its swatches.
///
/// Keyed by the names of the data model's `OwlFeathers` and `OwlAccent`,
/// so the theme stays free of data imports; a test checks every value has
/// one.
abstract final class OwlColors {
  /// The owl of the app's art.
  static const ocean = (
    base: Color(0xFF255D7B),
    light: Color(0xFF367896),
    mid: Color(0xFF2F6E8D),
    dark: Color(0xFF07354E),
  );

  static const Map<String, OwlShades> feathers = {
    'ocean': ocean,
    'forest': (
      base: Color(0xFF2E6B45),
      light: Color(0xFF43875C),
      mid: Color(0xFF387A51),
      dark: Color(0xFF123D22),
    ),
    'rose': (
      base: Color(0xFFB8577A),
      light: Color(0xFFD27596),
      mid: Color(0xFFC56688),
      dark: Color(0xFF5E1F36),
    ),
    'berry': (
      base: Color(0xFF6A3D8F),
      light: Color(0xFF8457AB),
      mid: Color(0xFF77499D),
      dark: Color(0xFF2F1647),
    ),
    'sunset': (
      base: Color(0xFFC8642A),
      light: Color(0xFFE08143),
      mid: Color(0xFFD47236),
      dark: Color(0xFF5C2A0B),
    ),
    'slate': (
      base: Color(0xFF4B5563),
      light: Color(0xFF657083),
      mid: Color(0xFF586273),
      dark: Color(0xFF1E242C),
    ),
    'midnight': (
      base: Color(0xFF1D2A4D),
      light: Color(0xFF2F406B),
      mid: Color(0xFF26355C),
      dark: Color(0xFF0A1024),
    ),
    'gold': (
      base: Color(0xFFB8891F),
      light: Color(0xFFD6A73A),
      mid: Color(0xFFC7982C),
      dark: Color(0xFF5A400A),
    ),
  };

  /// The tie's colour in the app's art.
  static const ink = Color(0xFF242732);

  static const Map<String, Color> accents = {
    'ink': ink,
    'ember': Color(0xFFD9453F),
    'sky': Color(0xFF1F8FE0),
    'sprout': Color(0xFF3A9D52),
    'violet': Color(0xFF7B4FD0),
    'talon': Color(0xFFE0A21A),
  };
}
