import 'dart:ui' show Color;

/// The raw ClassMeet palette, from the Figma colour variables
/// (`design/notes/tokens.md`), each with its dark-mode value (D-53).
///
/// Widgets should prefer the semantic roles in `AppSemanticColors`
/// (`context.colors`). Use a palette colour directly only where the design
/// uses one without a role, such as card fills and borders.
abstract final class AppColors {
  // Sage: primary.
  static const sage50 = AppColor(0xFFEDF5F4, dark: Color(0xFF1B2A33));
  static const sage100 = AppColor(0xFFD9EAE8, dark: Color(0xFF21373D));
  static const sage300 = AppColor(0xFF94BDB8, dark: Color(0xFF30575B));
  static const sage500 = AppColor(0xFF42807F, dark: Color(0xFF42807F));
  static const sage700 = AppColor(0xFF2B5756, dark: Color(0xFF94BDB8));
  static const sage900 = AppColor(0xFF173332, dark: Color(0xFFD9EAE8));

  // Plume: secondary and accent.
  static const plume50 = AppColor(0xFFE6F1F4, dark: Color(0xFF1A2A36));
  static const plume100 = AppColor(0xFFC5E0E6, dark: Color(0xFF1F3643));
  static const plume300 = AppColor(0xFF6F9DA8, dark: Color(0xFF2B5566));
  static const plume500 = AppColor(0xFF084457, dark: Color(0xFF3A7D92));

  // Talon: credits and warnings.
  static const talon50 = AppColor(0xFFFFFAED, dark: Color(0xFF3A352C));
  static const talon100 = AppColor(0xFFFFF2D6, dark: Color(0xFF564A32));
  static const talon300 = AppColor(0xFFFFD77F, dark: Color(0xFFA18043));
  static const talon500 = AppColor(0xFFFFC457, dark: Color(0xFFFFC457));
  static const talon700 = AppColor(0xFFB77B21, dark: Color(0xFFFFD77F));
  static const talon900 = AppColor(0xFF5D3D15, dark: Color(0xFFFFF2D6));

  // Ember: streaks and alerts.
  static const ember50 = AppColor(0xFFFFF2EF, dark: Color(0xFF3A2428));
  static const ember100 = AppColor(0xFFFFDCD5, dark: Color(0xFF562C2A));
  static const ember300 = AppColor(0xFFFF9D8B, dark: Color(0xFFA14032));
  static const ember500 = AppColor(0xFFFF5A3B, dark: Color(0xFFFF5A3B));
  static const ember700 = AppColor(0xFFCC4830, dark: Color(0xFFFF9D8B));

  // Sprout: success.
  static const sprout50 = AppColor(0xFFECF9F1, dark: Color(0xFF1C3331));
  static const sprout100 = AppColor(0xFFD3F0DE, dark: Color(0xFF22473C));
  static const sprout300 = AppColor(0xFF8BD0A5, dark: Color(0xFF317956));
  static const sprout500 = AppColor(0xFF45B978, dark: Color(0xFF45B978));
  static const sprout700 = AppColor(0xFF35935E, dark: Color(0xFF8BD0A5));
  static const sprout900 = AppColor(0xFF287247, dark: Color(0xFFD3F0DE));

  // Sky: info.
  static const sky50 = AppColor(0xFFF0F7F9, dark: Color(0xFF23313C));
  static const sky100 = AppColor(0xFFD9E6F0, dark: Color(0xFF2F414E));
  static const sky300 = AppColor(0xFFA5C6D5, dark: Color(0xFF4E6F7F));
  static const sky500 = AppColor(0xFF74A7BB, dark: Color(0xFF74A7BB));
  static const sky700 = AppColor(0xFF598AA3, dark: Color(0xFFA5C6D5));
  static const sky900 = AppColor(0xFF466382, dark: Color(0xFFD9E6F0));

  // Grey.
  static const grey50 = AppColor(0xFFF9FAFB, dark: Color(0xFF1B2230));
  static const grey100 = AppColor(0xFFF3F4F6, dark: Color(0xFF232B3A));
  static const grey200 = AppColor(0xFFE5E7EA, dark: Color(0xFF2E3747));
  static const grey300 = AppColor(0xFFD2D5DB, dark: Color(0xFF3C4657));
  static const grey400 = AppColor(0xFF9EA2AE, dark: Color(0xFF808797));
  static const grey500 = AppColor(0xFF6D717F, dark: Color(0xFFA4AAB6));
  static const grey600 = AppColor(0xFF4D5461, dark: Color(0xFFC4C8D0));
  static const grey900 = AppColor(0xFF131927, dark: Color(0xFFEEF0F4));

  // Base colours and overlays. [white] is the page and card surface (dark
  // in dark mode); [onFill] is text and icons on a coloured fill, white in
  // both modes.
  static const onFill = Color(0xFFFFFFFF);
  static const white = AppColor(0xFFFFFFFF, dark: Color(0xFF141A24));
  static const black = Color(0xFF000000);
  static const black10 = Color(0x1A000000);
  static const black30 = Color(0x4D000000);
  static const black50 = Color(0x80000000);
  static const white10 = Color(0x1AFFFFFF);

  /// Every palette family by Figma name, then shade. Used by the token
  /// gallery and the tests.
  static const Map<String, Map<int, Color>> families = {
    'Sage': {
      50: sage50,
      100: sage100,
      300: sage300,
      500: sage500,
      700: sage700,
      900: sage900,
    },
    'Plume': {50: plume50, 100: plume100, 300: plume300, 500: plume500},
    'Talon': {
      50: talon50,
      100: talon100,
      300: talon300,
      500: talon500,
      700: talon700,
      900: talon900,
    },
    'Ember': {
      50: ember50,
      100: ember100,
      300: ember300,
      500: ember500,
      700: ember700,
    },
    'Sprout': {
      50: sprout50,
      100: sprout100,
      300: sprout300,
      500: sprout500,
      700: sprout700,
      900: sprout900,
    },
    'Sky': {
      50: sky50,
      100: sky100,
      300: sky300,
      500: sky500,
      700: sky700,
      900: sky900,
    },
    'Grey': {
      50: grey50,
      100: grey100,
      200: grey200,
      300: grey300,
      400: grey400,
      500: grey500,
      600: grey600,
      900: grey900,
    },
  };

  /// Base colours and overlays by Figma name.
  static const Map<String, Color> overlays = {
    'White 100%': white,
    'Labels/Primary': black,
    'Black 10%': black10,
    'Black 30%': black30,
    'Black 50%': black50,
    'White 10%': white10,
  };
}

/// Whether the app paints in dark mode (D-53). `ClassMeetApp` sets it from
/// Settings → Accessibility → Theme (or the phone) and rebuilds every page
/// when it changes; tests and renders stay light unless they set it.
abstract final class AppBrightness {
  static bool dark = false;
}

/// A palette colour with a value for each mode (D-53): it reads as its
/// light value, or [dark] while [AppBrightness.dark] is on. Being a const
/// [Color], every `AppColors` use in the app follows the mode with no
/// change at the call site; a page reads it again when the app rebuilds.
final class AppColor extends Color {
  const AppColor(super.value, {required this.dark});

  /// The value in dark mode.
  final Color dark;

  /// The light value, whatever the mode (for art that keeps its colours).
  Color get light =>
      Color.from(alpha: super.a, red: super.r, green: super.g, blue: super.b);

  @override
  double get a => AppBrightness.dark ? dark.a : super.a;

  @override
  double get r => AppBrightness.dark ? dark.r : super.r;

  @override
  double get g => AppBrightness.dark ? dark.g : super.g;

  @override
  double get b => AppBrightness.dark ? dark.b : super.b;

  /// Equal to any colour with the same value now, a plain [Color] too (the
  /// base class also asks for the same runtime type).
  @override
  bool operator ==(Object other) =>
      other is Color &&
      other.a == a &&
      other.r == r &&
      other.g == g &&
      other.b == b &&
      other.colorSpace == colorSpace;

  @override
  int get hashCode => Object.hash(a, r, g, b, colorSpace);
}

/// A colour's light value (D-53): for art and art cards, which look the same
/// in both modes.
extension FixedLight on Color {
  Color get fixedLight => switch (this) {
    final AppColor c => c.light,
    _ => this,
  };
}
