import 'package:flutter/painting.dart';

/// The ClassMeet type scale, from the Figma text styles
/// (`design/notes/tokens.md`).
///
/// Sizes and line heights are in dp. Each style sets
/// `height = lineHeight / fontSize` with even leading, so a line box is exactly
/// the Figma line height. Styles carry no colour: they inherit it from the
/// surrounding `DefaultTextStyle` or take one with `copyWith(color: ...)`.
///
/// Headings/H4 is not used anywhere in the file (checked in task 1.5).
/// Some styles carry no Figma style but recur on screens: [c3Medium],
/// [h3ExtraBold], and the Bold weights Figma applies as character overrides
/// ([b3Bold], [c1Bold], [c3Bold]; specs mark them `**w700 override**`).
abstract final class AppTypography {
  /// Font family for every style except the `inter*` ones.
  static const jakarta = 'PlusJakartaSans';

  /// Font family of the Figma "Text Font" styles.
  static const inter = 'Inter';

  /// Monospace font family of code blocks (D-50; no Figma style).
  static const mono = 'JetBrainsMono';

  // Headings.

  /// Headings/H1: 48/58 SemiBold.
  static const h1 = TextStyle(
    fontFamily: jakarta,
    fontSize: 48,
    height: 58 / 48,
    fontWeight: FontWeight.w600,
    letterSpacing: 0,
    leadingDistribution: TextLeadingDistribution.even,
  );

  /// Headings/H2: 40/48 SemiBold.
  static const h2 = TextStyle(
    fontFamily: jakarta,
    fontSize: 40,
    height: 48 / 40,
    fontWeight: FontWeight.w600,
    letterSpacing: 0,
    leadingDistribution: TextLeadingDistribution.even,
  );

  /// Headings/H3: 32/38 SemiBold.
  static const h3 = TextStyle(
    fontFamily: jakarta,
    fontSize: 32,
    height: 38 / 32,
    fontWeight: FontWeight.w600,
    letterSpacing: 0,
    leadingDistribution: TextLeadingDistribution.even,
  );

  /// 32/38 ExtraBold, no Figma style: the onboarding headlines (frames 94
  /// and 95).
  static const h3ExtraBold = TextStyle(
    fontFamily: jakarta,
    fontSize: 32,
    height: 38 / 32,
    fontWeight: FontWeight.w800,
    letterSpacing: 0,
    leadingDistribution: TextLeadingDistribution.even,
  );

  /// 32/40 Regular, no Figma style: the question and the answer on a
  /// flashcard face (CS6/CS7). Note the taller line than [h3]'s 38.
  static const h3Regular = TextStyle(
    fontFamily: jakarta,
    fontSize: 32,
    height: 40 / 32,
    fontWeight: FontWeight.w400,
    letterSpacing: 0,
    leadingDistribution: TextLeadingDistribution.even,
  );

  /// Headings/H5: 24/28 SemiBold.
  static const h5 = TextStyle(
    fontFamily: jakarta,
    fontSize: 24,
    height: 28 / 24,
    fontWeight: FontWeight.w600,
    letterSpacing: 0,
    leadingDistribution: TextLeadingDistribution.even,
  );

  // Subtitles.

  /// Subtitle/S1: 18/28 SemiBold.
  static const s1 = TextStyle(
    fontFamily: jakarta,
    fontSize: 18,
    height: 28 / 18,
    fontWeight: FontWeight.w600,
    letterSpacing: 0,
    leadingDistribution: TextLeadingDistribution.even,
  );

  /// Subtitle/S2: 16/24 SemiBold.
  static const s2 = TextStyle(
    fontFamily: jakarta,
    fontSize: 16,
    height: 24 / 16,
    fontWeight: FontWeight.w600,
    letterSpacing: 0,
    leadingDistribution: TextLeadingDistribution.even,
  );

  // Body.

  /// Body/B1: 16/24 Regular.
  static const b1 = TextStyle(
    fontFamily: jakarta,
    fontSize: 16,
    height: 24 / 16,
    fontWeight: FontWeight.w400,
    letterSpacing: 0,
    leadingDistribution: TextLeadingDistribution.even,
  );

  /// Body/B2: 16/24 Medium.
  static const b2 = TextStyle(
    fontFamily: jakarta,
    fontSize: 16,
    height: 24 / 16,
    fontWeight: FontWeight.w500,
    letterSpacing: 0,
    leadingDistribution: TextLeadingDistribution.even,
  );

  /// Body/B3: 14/20 Regular.
  static const b3 = TextStyle(
    fontFamily: jakarta,
    fontSize: 14,
    height: 20 / 14,
    fontWeight: FontWeight.w400,
    letterSpacing: 0,
    leadingDistribution: TextLeadingDistribution.even,
  );

  /// Body/B4: 14/20 Medium.
  static const b4 = TextStyle(
    fontFamily: jakarta,
    fontSize: 14,
    height: 20 / 14,
    fontWeight: FontWeight.w500,
    letterSpacing: 0,
    leadingDistribution: TextLeadingDistribution.even,
  );

  /// Body/B3 with the Bold override: 14/20 Bold (the week title in 87, the
  /// rank numbers in 132).
  static const b3Bold = TextStyle(
    fontFamily: jakarta,
    fontSize: 14,
    height: 20 / 14,
    fontWeight: FontWeight.w700,
    letterSpacing: 0,
    leadingDistribution: TextLeadingDistribution.even,
  );

  // Captions.

  /// Caption/C1: 12/16 Regular.
  static const c1 = TextStyle(
    fontFamily: jakarta,
    fontSize: 12,
    height: 16 / 12,
    fontWeight: FontWeight.w400,
    letterSpacing: 0,
    leadingDistribution: TextLeadingDistribution.even,
  );

  /// Caption/C2: 12/16 Medium.
  static const c2 = TextStyle(
    fontFamily: jakarta,
    fontSize: 12,
    height: 16 / 12,
    fontWeight: FontWeight.w500,
    letterSpacing: 0,
    leadingDistribution: TextLeadingDistribution.even,
  );

  /// Caption/C3: 10/14 Regular.
  static const c3 = TextStyle(
    fontFamily: jakarta,
    fontSize: 10,
    height: 14 / 10,
    fontWeight: FontWeight.w400,
    letterSpacing: 0,
    leadingDistribution: TextLeadingDistribution.even,
  );

  /// Caption/C3 with the Medium weight Figma applies as an override: progress
  /// labels and the bottom-nav labels, 10/14 Medium.
  static const c3Medium = TextStyle(
    fontFamily: jakarta,
    fontSize: 10,
    height: 14 / 10,
    fontWeight: FontWeight.w500,
    letterSpacing: 0,
    leadingDistribution: TextLeadingDistribution.even,
  );

  /// Caption C1/C2 with the Bold override: 12/16 Bold (the Home stat card
  /// titles and "+2 talons" in 8).
  static const c1Bold = TextStyle(
    fontFamily: jakarta,
    fontSize: 12,
    height: 16 / 12,
    fontWeight: FontWeight.w700,
    letterSpacing: 0,
    leadingDistribution: TextLeadingDistribution.even,
  );

  /// Caption/C3 with the Bold override: 10/14 Bold ("Reply" in 128,
  /// "AI-generated" in 118).
  static const c3Bold = TextStyle(
    fontFamily: jakarta,
    fontSize: 10,
    height: 14 / 10,
    fontWeight: FontWeight.w700,
    letterSpacing: 0,
    leadingDistribution: TextLeadingDistribution.even,
  );

  // Buttons.

  /// Button/Giant: 18/24 SemiBold.
  static const buttonGiant = TextStyle(
    fontFamily: jakarta,
    fontSize: 18,
    height: 24 / 18,
    fontWeight: FontWeight.w600,
    letterSpacing: 0,
    leadingDistribution: TextLeadingDistribution.even,
  );

  /// Button/Large: 16/20 SemiBold.
  static const buttonLarge = TextStyle(
    fontFamily: jakarta,
    fontSize: 16,
    height: 20 / 16,
    fontWeight: FontWeight.w600,
    letterSpacing: 0,
    leadingDistribution: TextLeadingDistribution.even,
  );

  /// Button/Medium: 14/16 SemiBold.
  static const buttonMedium = TextStyle(
    fontFamily: jakarta,
    fontSize: 14,
    height: 16 / 14,
    fontWeight: FontWeight.w600,
    letterSpacing: 0,
    leadingDistribution: TextLeadingDistribution.even,
  );

  /// Button/Small: 12/16 SemiBold.
  static const buttonSmall = TextStyle(
    fontFamily: jakarta,
    fontSize: 12,
    height: 16 / 12,
    fontWeight: FontWeight.w600,
    letterSpacing: 0,
    leadingDistribution: TextLeadingDistribution.even,
  );

  /// Button/Tiny: 10/12 SemiBold.
  static const buttonTiny = TextStyle(
    fontFamily: jakarta,
    fontSize: 10,
    height: 12 / 10,
    fontWeight: FontWeight.w600,
    letterSpacing: 0,
    leadingDistribution: TextLeadingDistribution.even,
  );

  // Inter ("Text Font" styles).

  /// Text Font/C1 Caption: Inter 12/16 Regular.
  static const interC1 = TextStyle(
    fontFamily: inter,
    fontSize: 12,
    height: 16 / 12,
    fontWeight: FontWeight.w400,
    letterSpacing: 0,
    leadingDistribution: TextLeadingDistribution.even,
  );

  /// Text Font/B1 Body: Inter 16/24 Regular.
  static const interB1 = TextStyle(
    fontFamily: inter,
    fontSize: 16,
    height: 24 / 16,
    fontWeight: FontWeight.w400,
    letterSpacing: 0,
    leadingDistribution: TextLeadingDistribution.even,
  );

  // Code (D-50): no Figma style; the app's code blocks in reviewers and
  // quizzes. A little more line height than body text, so lines of code
  // stay apart. Ligatures are off: a student sees `->` and `<<` as typed,
  // not joined into arrows.

  /// Turns off JetBrains Mono's joined characters (`calt`).
  static const codeFeatures = [FontFeature.disable('calt')];

  /// 14/22 Regular monospace: code in reviewers and quiz questions.
  static const code = TextStyle(
    fontFamily: mono,
    fontSize: 14,
    height: 22 / 14,
    fontWeight: FontWeight.w400,
    letterSpacing: 0,
    fontFeatures: codeFeatures,
    leadingDistribution: TextLeadingDistribution.even,
  );

  /// 12/18 Regular monospace: code in the game modes, where room is short.
  static const codeSmall = TextStyle(
    fontFamily: mono,
    fontSize: 12,
    height: 18 / 12,
    fontWeight: FontWeight.w400,
    letterSpacing: 0,
    fontFeatures: codeFeatures,
    leadingDistribution: TextLeadingDistribution.even,
  );

  /// Every style by its Figma text-style name (the styles without one are
  /// named after their base style). Used by the token gallery and the
  /// tests.
  static const Map<String, TextStyle> byFigmaName = {
    'Headings/H1': h1,
    'Headings/H2': h2,
    'Headings/H3': h3,
    'Headings/H3 ExtraBold': h3ExtraBold,
    'Headings/H5': h5,
    'Subtitle/S1': s1,
    'Subtitle/S2': s2,
    'Body/B1': b1,
    'Body/B2': b2,
    'Body/B3': b3,
    'Body/B3 Bold': b3Bold,
    'Body/B4': b4,
    'Caption/C1': c1,
    'Caption/C1 Bold': c1Bold,
    'Caption/C2': c2,
    'Caption/C3': c3,
    'Caption/C3 Medium': c3Medium,
    'Caption/C3 Bold': c3Bold,
    'Button/Giant': buttonGiant,
    'Button/Large': buttonLarge,
    'Button/Medium': buttonMedium,
    'Button/Small': buttonSmall,
    'Button/Tiny': buttonTiny,
    'Text Font/C1 Caption': interC1,
    'Text Font/B1 Body': interB1,
    'Code/Body': code,
    'Code/Small': codeSmall,
  };
}
