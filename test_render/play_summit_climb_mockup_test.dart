import 'dart:io' as io;
import 'dart:math' as math;

import 'package:classmeet/core/assets/app_animations.dart';
import 'package:classmeet/core/theme/app_colors.dart';
import 'package:classmeet/core/theme/app_radii.dart';
import 'package:classmeet/core/theme/app_semantic_colors.dart';
import 'package:classmeet/core/theme/app_spacing.dart';
import 'package:classmeet/core/theme/app_typography.dart';
import 'package:classmeet/core/widgets/buttons/app_button.dart';
import 'package:classmeet/core/widgets/feedback/app_alert.dart';
import 'package:classmeet/core/widgets/selection/app_answer_option.dart';
import 'package:classmeet/data/fakes/fake_config.dart';
import 'package:classmeet/data/models/mascot.dart';
import 'package:classmeet/data/providers.dart';
import 'package:classmeet/features/play/application/power_cards.dart';
import 'package:classmeet/features/play/presentation/widgets/boss_fight_art.dart';
import 'package:classmeet/features/play/presentation/widgets/power_card.dart';
import 'package:classmeet/features/play/presentation/widgets/summit_mountain.dart';
import 'package:classmeet/features/profile/presentation/widgets/owl_view.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:rive/rive.dart' as rive;

import 'render_harness.dart';

/// MOCKUP ONLY (no game logic): the co-op mountain quiz the user proposed
/// (session 45), to agree on the look before it is planned. Second take:
/// the mountain is tall and the view follows the team (00 shows the whole
/// of it), the owls climb, swing on the rope after a slip and pull faces. You and two
/// computer classmates on one rope; slips are pulled up, the team can be
/// asked, some questions split their clue across the climbers, the team
/// shares the rope's strength and a storm climbs behind.
///
/// ```
/// flutter test test_render/play_summit_climb_mockup_test.dart
/// ```
/// → `design/renders/summit-climb/`.
void main() {
  late rive.File file;
  setUpAll(() async {
    expect(
      await rive.RiveNative.init(),
      isNot(isA<rive.RiveNativeInitFailed>()),
    );
    file = (await rive.File.decode(
      io.File(AppAnimations.bossFight).readAsBytesSync(),
      riveFactory: rive.Factory.flutter,
    ))!;
  });

  List<Override> riveArt() => [
    fakeConfigProvider.overrideWithValue(FakeConfig.instant),
    bossFightArtProvider.overrideWith((_) => file),
  ];

  /// Plays [ms] of the moment, in frames (the mountain moves at most 50 ms
  /// a frame).
  Future<void> Function(WidgetTester) play(int ms) => (tester) async {
    for (var t = 0; t < ms; t += 16) {
      await tester.pump(const Duration(milliseconds: 16));
    }
  };

  Future<void> shot(
    WidgetTester tester,
    String name,
    Widget screen, {
    int ms = 1000,
    bool fullPage = true,
  }) => renderScreen(
    tester,
    'summit-climb/$name',
    screen,
    overrides: riveArt(),
    fullPage: fullPage,
    settle: false,
    prepare: play(ms),
  );

  testWidgets(
    'tall mountain',
    (t) => shot(t, '00_tall_mountain', const _TallMountain(), fullPage: false),
  );
  // Mid-climb: the team walks the trail in the climbing pose.
  testWidgets(
    'climb',
    (t) => shot(t, '01_climb_ask_team', const _Climb(), ms: 600),
  );
  // Jun at the far end of the first swing.
  testWidgets(
    'pull up',
    (t) => shot(t, '02_pull_up', const _PullUp(), ms: 950),
  );
  testWidgets('split', (t) => shot(t, '03_split_clue', const _SplitClue()));
  testWidgets('camp', (t) => shot(t, '04_camp_gear', const _Camp()));
  testWidgets('summit', (t) => shot(t, '05_summit', const _Summit()));
}

// ── The team ───────────────────────────────────────────────────────────────

const _you = OwlLook.starter;
const _mika = OwlLook(
  feathers: OwlFeathers.forest,
  accent: OwlAccent.sky,
  hat: OwlHat.beanie,
  glasses: OwlGlasses.none,
  neckwear: OwlNeckwear.scarf,
);
const _jun = OwlLook(
  feathers: OwlFeathers.rose,
  accent: OwlAccent.ember,
  hat: OwlHat.none,
  neckwear: OwlNeckwear.bowTie,
);

enum _Mood { answered, thinking, slipped, pulling, clue, ready, voted }

final class _Mate {
  const _Mate(this.name, this.look, this.mood, {this.note});
  final String name;
  final OwlLook look;
  final _Mood mood;
  final String? note;
}

// ── Screens ────────────────────────────────────────────────────────────────

class _Climb extends StatelessWidget {
  const _Climb();

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return _ClimbScaffold(
      leg: 'Leg 2 of 4 · Camp 1 → Camp 2',
      mountain: _Mountain(
        from: _team(const [1.40, 1.30, 1.20]),
        to: _team(const [1.73, 1.63, 1.53]),
        storm: 0.95,
        stormLabel: 'Storm · 3 questions behind',
        dragHint: true,
      ),
      team: const [
        _Mate('Mika', _mika, _Mood.answered),
        _Mate('You', _you, _Mood.thinking),
        _Mate('Jun', _jun, _Mood.thinking),
      ],
      rope: 4,
      children: [
        Text('Question 7 · Multiple choice', style: _kicker(c)),
        const SizedBox(height: AppSpacing.xxs),
        Text(
          'Which part of the computer runs the instructions?',
          style: AppTypography.s1.copyWith(color: c.textPrimary),
        ),
        const SizedBox(height: AppSpacing.sm),
        const _Suggestion(
          look: _mika,
          title: 'Mika suggests CPU',
          line: 'Pretty sure · Mika got 4 of 5 right on this climb',
        ),
        const SizedBox(height: AppSpacing.sm),
        ..._options(['CPU', 'RAM', 'Hard drive', 'Monitor']),
        const SizedBox(height: AppSpacing.xxs),
        const AppButton(
          label: 'Asked the team · next call at Camp 2',
          leadingIcon: LucideIcons.messageCircleQuestionMark,
          style: AppButtonStyle.outline,
          size: AppButtonSize.medium,
          expand: true,
          onPressed: null,
        ),
      ],
    );
  }
}

class _PullUp extends StatelessWidget {
  const _PullUp();

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return _ClimbScaffold(
      leg: 'Leg 2 of 4 · Camp 1 → Camp 2',
      mountain: _Mountain(
        from: _team(const [1.84, 1.74, 1.64]),
        to: _team(
          const [1.84, 1.74, 1.64],
          slipped: 2,
          faces: const [
            OwlExpression.worried,
            OwlExpression.worried,
            OwlExpression.scared,
          ],
        ),
        storm: 1.3,
        stormLabel: 'Storm · 2 questions behind',
      ),
      team: const [
        _Mate('Mika', _mika, _Mood.pulling),
        _Mate('You', _you, _Mood.ready),
        _Mate('Jun', _jun, _Mood.slipped),
      ],
      rope: 4,
      children: [
        const AppAlert(
          title: 'Jun slipped! Pull them up',
          message:
              'Answer one quick question in 10 seconds. If nobody pulls, '
              'the rope loses 1.',
          tone: AppAlertTone.warning,
          icon: LucideIcons.handHelping,
        ),
        const SizedBox(height: AppSpacing.md),
        Row(
          children: [
            Expanded(
              child: Text('Quick pull · True or false', style: _kicker(c)),
            ),
            const _Pill(
              icon: LucideIcons.timer,
              label: '8 s',
              fill: AppColors.talon50,
              ink: AppColors.talon700,
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.xxs),
        Text(
          'RAM keeps its data when the power is off.',
          style: AppTypography.s1.copyWith(color: c.textPrimary),
        ),
        const SizedBox(height: AppSpacing.sm),
        ..._options(['True', 'False']),
        Text(
          'Mika is pulling too. One right answer is enough.',
          style: AppTypography.c2.copyWith(color: c.textGrey),
        ),
      ],
    );
  }
}

class _SplitClue extends StatelessWidget {
  const _SplitClue();

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return _ClimbScaffold(
      leg: 'Leg 3 of 4 · Camp 2 → Camp 3',
      mountain: _Mountain(
        from: _team(const [2.72, 2.62, 2.52]),
        storm: 1.8,
        stormLabel: 'Storm · 3 questions behind',
      ),
      team: const [
        _Mate('Mika', _mika, _Mood.clue),
        _Mate('You', _you, _Mood.clue),
        _Mate('Jun', _jun, _Mood.clue),
      ],
      rope: 5,
      children: [
        const AppAlert(
          title: 'Rope clue: everyone holds one piece',
          message: 'Share your piece, then answer together.',
          tone: AppAlertTone.info,
          icon: LucideIcons.puzzle,
        ),
        const SizedBox(height: AppSpacing.sm),
        const _Clue(
          look: _you,
          who: 'Your piece',
          clue: 'It sits on the motherboard.',
        ),
        const _Clue(
          look: _mika,
          who: 'Mika shared',
          clue: 'Its speed is measured in GHz.',
        ),
        const _Clue(look: _jun, who: 'Jun is sharing…', clue: null),
        const SizedBox(height: AppSpacing.xs),
        Text('Question 12 · Rope clue', style: _kicker(c)),
        const SizedBox(height: AppSpacing.xxs),
        Text(
          'Which computer part is it?',
          style: AppTypography.s1.copyWith(color: c.textPrimary),
        ),
        const SizedBox(height: AppSpacing.sm),
        ..._options([
          'CPU',
          'RAM',
          'Graphics card',
          'Power supply',
        ], selected: 0),
        const AppButton(
          label: 'Lock in',
          expand: true,
          size: AppButtonSize.medium,
          onPressed: _noop,
        ),
      ],
    );
  }
}

class _Camp extends StatelessWidget {
  const _Camp();

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    const cards = [
      (
        PowerCard(
          id: 'gear.rope',
          title: 'Rope',
          line: 'Repairs 2 of the team rope.',
          art: PlayArt.anchor,
          kicker: 'Team gear',
        ),
        ['Mika'],
      ),
      (
        PowerCard(
          id: 'gear.lantern',
          title: 'Lantern',
          line: 'Takes 2 wrong answers away, once.',
          art: PlayArt.hint,
          kicker: 'Team gear',
        ),
        ['Jun'],
      ),
      (
        PowerCard(
          id: 'gear.tent',
          title: 'Tent',
          line: 'Holds the storm back 2 questions.',
          art: PlayArt.camp,
          kicker: 'Team gear',
        ),
        <String>[],
      ),
    ];
    return _ClimbScaffold(
      leg: 'Camp 2 · rest before Leg 3',
      mountain: _Mountain(
        from: _team(
          const [2.0, 1.9, 1.8],
          faces: const [
            OwlExpression.happy,
            OwlExpression.happy,
            OwlExpression.happy,
          ],
        ),
        storm: 1.1,
        stormLabel: 'Storm · 3 questions behind',
      ),
      team: const [
        _Mate('Mika', _mika, _Mood.voted, note: 'Votes Rope'),
        _Mate('You', _you, _Mood.ready, note: 'Deciding vote'),
        _Mate('Jun', _jun, _Mood.voted, note: 'Votes Lantern'),
      ],
      rope: 4,
      children: [
        Text(
          'Camp 2 reached!',
          style: AppTypography.h5.copyWith(color: c.textPrimary),
        ),
        const SizedBox(height: AppSpacing.xxs),
        Text(
          'The team rests: rope +1, and the storm drops back to 3 questions '
          'behind. Vote for the team gear.',
          style: AppTypography.b3.copyWith(color: c.textSecondary),
        ),
        const SizedBox(height: AppSpacing.md),
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final (i, (card, votes)) in cards.indexed) ...[
                if (i > 0) const SizedBox(width: AppSpacing.xs),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Expanded(
                        child: PowerCardView(
                          card: card,
                          size: PowerCardSize.medium,
                          onTap: _noop,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      _Votes(votes),
                      const SizedBox(height: AppSpacing.xs),
                      const AppButton(
                        label: 'Vote',
                        size: AppButtonSize.small,
                        expand: true,
                        onPressed: _noop,
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

class _Summit extends StatelessWidget {
  const _Summit();

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    const rows = [
      ('Mika', _mika, 'Rescues 2', '19 of 22 right'),
      ('You', _you, 'Rescues 3', '18 of 22 right'),
      ('Jun', _jun, 'Rescues 1', '15 of 22 right'),
    ];
    return _ClimbScaffold(
      leg: 'Summit · Computer Basics quiz',
      mountain: _Mountain(
        from: _team(
          const [4, 4, 4],
          faces: const [
            OwlExpression.happy,
            OwlExpression.happy,
            OwlExpression.happy,
          ],
          cheer: true,
        ),
        storm: 2.6,
        stormLabel: 'Storm left behind',
      ),
      team: null,
      rope: 3,
      children: [
        Center(
          child: Text(
            'The team made the summit!',
            textAlign: TextAlign.center,
            style: AppTypography.h3.copyWith(color: c.textPrimary),
          ),
        ),
        const SizedBox(height: AppSpacing.xxs),
        Center(
          child: Text(
            '4 legs · 22 questions · nobody left behind',
            style: AppTypography.b3.copyWith(color: c.textSecondary),
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        Text('The rope team', style: _kicker(c)),
        const SizedBox(height: AppSpacing.xs),
        for (final (name, look, rescues, right) in rows)
          Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.xs),
            child: _Box(
              child: Row(
                children: [
                  OwlView(look: look, size: 44, animate: false),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          name,
                          style: AppTypography.s2.copyWith(
                            color: c.textPrimary,
                          ),
                        ),
                        Text(
                          right,
                          style: AppTypography.c2.copyWith(color: c.textGrey),
                        ),
                      ],
                    ),
                  ),
                  _Pill(
                    icon: LucideIcons.handHelping,
                    label: rescues,
                    fill: AppColors.sprout50,
                    ink: AppColors.sprout700,
                  ),
                ],
              ),
            ),
          ),
        const SizedBox(height: AppSpacing.xs),
        const AppAlert(
          title: '+120 study points each',
          message: 'Your 4 missed questions are in the Mistake Bank.',
          tone: AppAlertTone.success,
          icon: LucideIcons.mountainSnow,
        ),
        const SizedBox(height: AppSpacing.md),
        const AppButton(label: 'Climb again', expand: true, onPressed: _noop),
        const SizedBox(height: AppSpacing.xs),
        const AppButton(
          label: 'Back to Play',
          style: AppButtonStyle.outline,
          expand: true,
          onPressed: _noop,
        ),
      ],
    );
  }
}

// ── Shared parts ───────────────────────────────────────────────────────────

void _noop() {}

TextStyle _kicker(AppSemanticColors c) =>
    AppTypography.c1Bold.copyWith(color: c.textGrey);

List<Widget> _options(List<String> labels, {int? selected}) => [
  for (final (i, label) in labels.indexed)
    Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: AppAnswerOption(
        label: label,
        state: i == selected
            ? AppAnswerOptionState.selected
            : AppAnswerOptionState.idle,
        onTap: _noop,
      ),
    ),
];

class _ClimbScaffold extends StatelessWidget {
  const _ClimbScaffold({
    required this.leg,
    required this.mountain,
    required this.team,
    required this.rope,
    required this.children,
  });

  final String leg;
  final Widget mountain;
  final List<_Mate>? team;
  final int rope;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Scaffold(
      backgroundColor: c.surfaceWhite,
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.xs,
                vertical: AppSpacing.xxs,
              ),
              child: Row(
                children: [
                  IconButton(
                    onPressed: _noop,
                    icon: Icon(LucideIcons.x, color: c.iconBlack),
                  ),
                  Expanded(
                    child: Column(
                      children: [
                        Text(
                          'Summit Climb',
                          style: AppTypography.h5.copyWith(
                            color: c.textPrimary,
                          ),
                        ),
                        Text(
                          leg,
                          style: AppTypography.c2.copyWith(color: c.textGrey),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    onPressed: _noop,
                    icon: Icon(
                      LucideIcons.circleQuestionMark,
                      color: c.iconBlack,
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.lg,
                  AppSpacing.xxs,
                  AppSpacing.lg,
                  AppSpacing.xl,
                ),
                children: [
                  mountain,
                  const SizedBox(height: AppSpacing.sm),
                  if (team case final team?) ...[
                    _TeamStrip(team),
                    const SizedBox(height: AppSpacing.sm),
                  ],
                  _RopeMeter(left: rope),
                  const SizedBox(height: AppSpacing.md),
                  ...children,
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Box extends StatelessWidget {
  const _Box({required this.child, this.fill = AppColors.white});
  final Widget child;
  final Color fill;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(AppSpacing.xs),
    decoration: BoxDecoration(
      color: fill,
      borderRadius: BorderRadius.circular(AppRadii.sm),
      border: Border.all(color: AppColors.grey200),
    ),
    child: child,
  );
}

class _Pill extends StatelessWidget {
  const _Pill({
    required this.icon,
    required this.label,
    required this.fill,
    required this.ink,
  });
  final IconData icon;
  final String label;
  final Color fill;
  final Color ink;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(
      horizontal: AppSpacing.xs,
      vertical: AppSpacing.xxs,
    ),
    decoration: BoxDecoration(
      color: fill,
      borderRadius: BorderRadius.circular(AppRadii.xl5),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 14, color: ink),
        const SizedBox(width: AppSpacing.xxs),
        Text(label, style: AppTypography.c1Bold.copyWith(color: ink)),
      ],
    ),
  );
}

class _TeamStrip extends StatelessWidget {
  const _TeamStrip(this.team);
  final List<_Mate> team;

  static (String, Color) _status(_Mood mood) => switch (mood) {
    _Mood.answered => ('Answered', AppColors.sprout700),
    _Mood.voted => ('Voted', AppColors.sage700),
    _Mood.thinking => ('Thinking…', AppColors.grey500),
    _Mood.slipped => ('Slipped!', AppColors.ember700),
    _Mood.pulling => ('Pulling', AppColors.sky700),
    _Mood.clue => ('Has a clue', AppColors.plume500),
    _Mood.ready => ('Pull Jun up', AppColors.talon700),
  };

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Row(
      children: [
        for (final (i, mate) in team.indexed) ...[
          if (i > 0) const SizedBox(width: AppSpacing.xs),
          Expanded(
            child: _Box(
              fill: mate.mood == _Mood.slipped
                  ? AppColors.ember50
                  : mate.name == 'You'
                  ? AppColors.sage50
                  : AppColors.white,
              child: Column(
                children: [
                  OwlView(look: mate.look, size: 36, animate: false),
                  Text(
                    mate.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.c1Bold.copyWith(color: c.textPrimary),
                  ),
                  Text(
                    mate.note ?? _status(mate.mood).$1,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.c3.copyWith(
                      color: _status(mate.mood).$2,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ],
    );
  }
}

class _RopeMeter extends StatelessWidget {
  const _RopeMeter({required this.left});
  final int left;
  static const of = 6;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Row(
      children: [
        const Icon(LucideIcons.cable, size: 18, color: AppColors.talon700),
        const SizedBox(width: AppSpacing.xxs),
        Text(
          'Team rope',
          style: AppTypography.c1Bold.copyWith(color: c.textPrimary),
        ),
        const Spacer(),
        for (var i = 0; i < of; i++)
          Container(
            width: 22,
            height: 8,
            margin: const EdgeInsets.only(left: AppSpacing.xxs),
            decoration: BoxDecoration(
              color: i < left ? AppColors.talon500 : AppColors.grey200,
              borderRadius: BorderRadius.circular(AppRadii.xs),
            ),
          ),
        const SizedBox(width: AppSpacing.xs),
        Text(
          '$left/$of',
          style: AppTypography.c1Bold.copyWith(color: c.textPrimary),
        ),
      ],
    );
  }
}

class _Suggestion extends StatelessWidget {
  const _Suggestion({
    required this.look,
    required this.title,
    required this.line,
  });
  final OwlLook look;
  final String title;
  final String line;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Container(
      padding: const EdgeInsets.all(AppSpacing.sm),
      decoration: BoxDecoration(
        color: AppColors.sky50,
        borderRadius: BorderRadius.circular(AppRadii.md),
        border: Border.all(color: AppColors.sky300),
      ),
      child: Row(
        children: [
          OwlView(look: look, size: 40, animate: false),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: AppTypography.b3Bold.copyWith(color: c.textPrimary),
                ),
                Text(
                  line,
                  style: AppTypography.c2.copyWith(color: c.textSecondary),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Clue extends StatelessWidget {
  const _Clue({required this.look, required this.who, required this.clue});
  final OwlLook look;
  final String who;
  final String? clue;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final waiting = clue == null;
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.xs),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          OwlView(look: look, size: 36, animate: false),
          const SizedBox(width: AppSpacing.xs),
          Expanded(
            child: Container(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.sm,
                vertical: AppSpacing.xs,
              ),
              decoration: BoxDecoration(
                color: waiting ? AppColors.grey50 : AppColors.plume50,
                borderRadius: BorderRadius.circular(AppRadii.sm),
                border: Border.all(
                  color: waiting ? AppColors.grey200 : AppColors.plume100,
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    who,
                    style: AppTypography.c1Bold.copyWith(
                      color: AppColors.plume500,
                    ),
                  ),
                  Text(
                    clue ?? '• • •',
                    style: AppTypography.b3.copyWith(
                      color: waiting ? c.textGrey : c.textPrimary,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Votes extends StatelessWidget {
  const _Votes(this.names);
  final List<String> names;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return SizedBox(
      height: 18,
      child: Center(
        child: Text(
          names.isEmpty ? 'No votes yet' : '${names.join(', ')} voted',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: AppTypography.c3.copyWith(
            color: names.isEmpty ? c.textLightGrey : AppColors.sage700,
          ),
        ),
      ),
    );
  }
}

// ── The mountain ───────────────────────────────────────────────────────────

/// The rope team at a moment: where each is (Mika, You, Jun), who slipped,
/// their faces, and the summit cheer.
List<SummitClimber> _team(
  List<double> at, {
  int? slipped,
  List<OwlExpression> faces = const [
    OwlExpression.focused,
    OwlExpression.focused,
    OwlExpression.focused,
  ],
  bool cheer = false,
}) => [
  for (final (i, (name, look)) in const [
    ('Mika', _mika),
    ('You', _you),
    ('Jun', _jun),
  ].indexed)
    SummitClimber(
      name: name,
      look: look,
      isYou: i == 1,
      at: at[i],
      slipped: i == slipped,
      expression: faces[i],
      cheering: cheer,
    ),
];

/// The game's view of the tall mountain: only the stretch around the team,
/// the camera following them. [from] is where the moment starts and [to]
/// where it goes (a climb, a slip), so the render catches it moving. A bar
/// on the right shows where this view is on the whole mountain.
class _Mountain extends StatefulWidget {
  const _Mountain({
    required this.from,
    this.to,
    required this.storm,
    required this.stormLabel,
    this.dragHint = false,
  });

  final List<SummitClimber> from;
  final List<SummitClimber>? to;
  final double storm;
  final String stormLabel;
  final bool dragHint;

  static const height = 300.0;

  @override
  State<_Mountain> createState() => _MountainState();
}

class _MountainState extends State<_Mountain> {
  late var _climbers = widget.from;

  @override
  void initState() {
    super.initState();
    final to = widget.to;
    if (to != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) setState(() => _climbers = to);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final leader = _climbers.map((c) => c.at).reduce(math.max);
    final mean =
        _climbers.map((c) => c.at).reduce((a, b) => a + b) / _climbers.length;
    return ClipRRect(
      borderRadius: BorderRadius.circular(AppRadii.lg),
      child: SizedBox(
        height: _Mountain.height,
        child: Stack(
          children: [
            Positioned.fill(
              child: SummitMountain(climbers: _climbers, storm: widget.storm),
            ),
            Positioned(
              right: AppSpacing.xs,
              top: AppSpacing.sm,
              bottom: AppSpacing.sm,
              child: _Altitude(at: leader, mean: mean),
            ),
            Positioned(
              left: AppSpacing.sm,
              bottom: AppSpacing.sm,
              child: _Pill(
                icon: LucideIcons.cloudLightning,
                label: widget.stormLabel,
                fill: AppColors.grey900,
                ink: AppColors.white,
              ),
            ),
            if (widget.dragHint)
              const Positioned(
                left: AppSpacing.sm,
                top: AppSpacing.sm,
                child: _Pill(
                  icon: LucideIcons.moveVertical,
                  label: 'Drag to look around',
                  fill: AppColors.white,
                  ink: AppColors.grey600,
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// Where the view is on the whole mountain: Base at the bottom, the summit
/// flag on top, the view's window and the team's dot.
class _Altitude extends StatelessWidget {
  const _Altitude({required this.at, required this.mean});
  final double at;
  final double mean;

  @override
  Widget build(BuildContext context) => Container(
    width: 22,
    padding: const EdgeInsets.symmetric(vertical: 6),
    decoration: BoxDecoration(
      color: AppColors.white.withValues(alpha: 0.85),
      borderRadius: BorderRadius.circular(AppRadii.xl5),
    ),
    child: Column(
      children: [
        const Icon(
          LucideIcons.flagTriangleRight,
          size: 12,
          color: AppColors.ember500,
        ),
        const SizedBox(height: 4),
        Expanded(
          child: CustomPaint(
            size: const Size(22, double.infinity),
            painter: _AltitudePainter(at: at, mean: mean),
          ),
        ),
      ],
    ),
  );
}

class _AltitudePainter extends CustomPainter {
  _AltitudePainter({required this.at, required this.mean});
  final double at;
  final double mean;

  @override
  void paint(Canvas canvas, Size size) {
    const legs = SummitMountain.defaultLegs;
    final world = SummitMountain.worldHeight(legs);
    double y(double worldY) => worldY / world * size.height;
    final x = size.width / 2;
    canvas.drawLine(
      Offset(x, 0),
      Offset(x, size.height),
      Paint()
        ..color = AppColors.grey300
        ..strokeWidth = 2,
    );
    // The view's window, where the camera keeps the team.
    final focus = SummitMountain.altitudeOf(legs, mean);
    final top = (focus - _Mountain.height * SummitMountain.cameraFocus).clamp(
      0.0,
      world - _Mountain.height,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTRB(3, y(top), size.width - 3, y(top + _Mountain.height)),
        const Radius.circular(4),
      ),
      Paint()..color = AppColors.sage100,
    );
    for (var i = 0; i <= legs; i++) {
      final c = Offset(x, y(SummitMountain.altitudeOf(legs, i.toDouble())));
      canvas.drawCircle(
        c,
        3,
        Paint()
          ..color = i <= at.floor() ? AppColors.sprout500 : AppColors.grey400,
      );
    }
    canvas
      ..drawCircle(
        Offset(x, y(SummitMountain.altitudeOf(legs, at))),
        5,
        Paint()..color = AppColors.white,
      )
      ..drawCircle(
        Offset(x, y(SummitMountain.altitudeOf(legs, at))),
        3.5,
        Paint()..color = AppColors.sage500,
      );
  }

  @override
  bool shouldRepaint(_AltitudePainter old) => true;
}

/// The whole mountain at once, shrunk to fit, with the stretch the phone
/// shows marked and the rest dimmed: the screen scrolls through it.
class _TallMountain extends StatelessWidget {
  const _TallMountain();

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    const legs = SummitMountain.defaultLegs;
    const world = 428.0;
    final height = SummitMountain.worldHeight(legs);
    final climbers = _team(const [1.62, 1.52, 1.42]);
    final focus = SummitMountain.altitudeOf(legs, 1.52);
    final top = focus - _Mountain.height * SummitMountain.cameraFocus;
    return Scaffold(
      backgroundColor: c.surfaceWhite,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'The mountain is tall',
                style: AppTypography.h5.copyWith(color: c.textPrimary),
              ),
              const SizedBox(height: AppSpacing.xxs),
              Text(
                'Base, 3 camps and the summit. The game shows only the '
                'stretch around the team (the bright window) and scrolls '
                'up as you climb. Drag to look around.',
                style: AppTypography.b3.copyWith(color: c.textSecondary),
              ),
              const SizedBox(height: AppSpacing.md),
              Expanded(
                child: Center(
                  child: FittedBox(
                    child: SizedBox(
                      width: world,
                      height: height,
                      child: Stack(
                        children: [
                          Positioned.fill(
                            child: SummitMountain(
                              climbers: climbers,
                              storm: 0.9,
                            ),
                          ),
                          Positioned.fill(
                            child: CustomPaint(
                              painter: _WindowPainter(
                                Rect.fromLTWH(0, top, world, _Mountain.height),
                              ),
                            ),
                          ),
                          Positioned(
                            left: 12,
                            top: top + 12,
                            child: Transform.scale(
                              scale: 2,
                              alignment: Alignment.topLeft,
                              child: const _Pill(
                                icon: LucideIcons.smartphone,
                                label: 'On screen',
                                fill: AppColors.sage500,
                                ink: AppColors.white,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _WindowPainter extends CustomPainter {
  _WindowPainter(this.window);
  final Rect window;

  @override
  void paint(Canvas canvas, Size size) {
    canvas
      ..drawPath(
        Path.combine(
          PathOperation.difference,
          Path()..addRect(Offset.zero & size),
          Path()..addRect(window),
        ),
        Paint()..color = AppColors.grey900.withValues(alpha: 0.45),
      )
      ..drawRRect(
        RRect.fromRectAndRadius(window.deflate(3), const Radius.circular(16)),
        Paint()
          ..color = AppColors.sage500
          ..style = PaintingStyle.stroke
          ..strokeWidth = 6,
      );
  }

  @override
  bool shouldRepaint(_WindowPainter old) => old.window != window;
}
