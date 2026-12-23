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
import 'package:classmeet/features/profile/presentation/widgets/owl_view.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:rive/rive.dart' as rive;

import 'render_harness.dart';

/// MOCKUP ONLY (no game logic): the co-op mountain quiz the user proposed
/// (session 45), to agree on the look before it is planned. You and two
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
    await rive.RiveNative.init();
    file = (await rive.File.decode(
      io.File(AppAnimations.bossFight).readAsBytesSync(),
      riveFactory: rive.Factory.flutter,
    ))!;
  });

  List<Override> riveArt() => [
    fakeConfigProvider.overrideWithValue(FakeConfig.instant),
    bossFightArtProvider.overrideWith((_) => file),
  ];

  Future<void> landed(WidgetTester tester) async {
    for (var i = 0; i < 20; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
  }

  Future<void> shot(WidgetTester tester, String name, Widget screen) =>
      renderScreen(
        tester,
        'summit-climb/$name',
        screen,
        overrides: riveArt(),
        fullPage: true,
        settle: false,
        prepare: landed,
      );

  testWidgets('climb', (t) => shot(t, '01_climb_ask_team', const _Climb()));
  testWidgets('pull up', (t) => shot(t, '02_pull_up', const _PullUp()));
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
      mountain: const _Mountain(
        at: [1.78, 1.50, 1.22],
        storm: 0.2,
        stormLabel: 'Storm · 3 questions behind',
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
      mountain: const _Mountain(
        at: [1.84, 1.56, 1.28],
        slipped: 2,
        storm: 0.27,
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
      mountain: const _Mountain(
        at: [2.72, 2.42, 2.12],
        storm: 0.18,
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
      mountain: const _Mountain(
        at: [2.0, 1.76, 1.52],
        storm: 0.12,
        camp: 2,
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
      mountain: const _Mountain(
        at: [4.0, 3.62, 3.24],
        storm: 0.10,
        camp: 4,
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

/// The route's stops in the panel's unit square: Base, Camp 1–3, Summit.
const _route = [
  Offset(0.10, 0.88),
  Offset(0.28, 0.70),
  Offset(0.76, 0.54),
  Offset(0.36, 0.40),
  Offset(0.60, 0.21),
];

/// Where each stop's label sits, clear of the climbers on the way.
enum _Side { right, left, below }

const _sides = [_Side.right, _Side.below, _Side.below, _Side.left, _Side.left];
const _stops = ['Base', 'Camp 1', 'Camp 2', 'Camp 3', 'Summit'];

/// The point [t] along the route (0 = Base, 4 = Summit).
Offset _along(double t) {
  final i = t.floor().clamp(0, _route.length - 2);
  final f = t - i;
  return Offset.lerp(_route[i], _route[i + 1], f)!;
}

class _Mountain extends StatelessWidget {
  const _Mountain({
    required this.at,
    required this.storm,
    required this.stormLabel,
    this.slipped,
    this.camp,
  });

  /// Where each climber is on the route (Mika, You, Jun).
  final List<double> at;

  /// How high the storm reaches, in parts of the panel.
  final double storm;
  final String stormLabel;
  final int? slipped;

  /// The camp the team is at, if resting.
  final int? camp;

  static const height = 236.0;
  static const owl = 54.0;

  @override
  Widget build(BuildContext context) {
    final looks = [_mika, _you, _jun];
    final reached = camp ?? at.first.floor();
    return ClipRRect(
      borderRadius: BorderRadius.circular(AppRadii.lg),
      child: SizedBox(
        height: height,
        child: LayoutBuilder(
          builder: (context, box) {
            final size = Size(box.maxWidth, height);
            Offset px(Offset u) =>
                Offset(u.dx * size.width, u.dy * size.height);
            final spots = [
              for (final (i, t) in at.indexed)
                px(_along(t)) + Offset(0, i == slipped ? 26 : 0),
            ];
            return Stack(
              clipBehavior: Clip.none,
              children: [
                Positioned.fill(
                  child: CustomPaint(
                    painter: _MountainPainter(
                      reached: reached,
                      storm: storm,
                      rope: spots,
                      slipped: slipped,
                    ),
                  ),
                ),
                for (final (i, name) in _stops.indexed)
                  // On the summit the climbers mark the top themselves.
                  if (!(i == 4 && reached == 4))
                    _StopLabel(
                      at: px(_route[i]),
                      label: name,
                      side: _sides[i],
                      done: i <= reached,
                      next: i == reached + 1,
                      maxX: size.width,
                    ),
                for (final (i, p) in spots.indexed)
                  Positioned(
                    left: p.dx - owl / 2,
                    top: p.dy - owl * 0.78,
                    child: Stack(
                      clipBehavior: Clip.none,
                      children: [
                        OwlView(look: looks[i], size: owl, animate: false),
                        if (i == slipped)
                          const Positioned(
                            right: 0,
                            top: 0,
                            child: _Badge(
                              LucideIcons.triangleAlert,
                              AppColors.ember500,
                            ),
                          ),
                        if (i == 1)
                          const Positioned(
                            right: 2,
                            top: 0,
                            child: _Badge(LucideIcons.user, AppColors.sage500),
                          ),
                      ],
                    ),
                  ),
                Positioned(
                  right: AppSpacing.sm,
                  bottom: AppSpacing.sm,
                  child: _Pill(
                    icon: LucideIcons.cloudLightning,
                    label: stormLabel,
                    fill: AppColors.grey900,
                    ink: AppColors.white,
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _Badge extends StatelessWidget {
  const _Badge(this.icon, this.fill);
  final IconData icon;
  final Color fill;

  @override
  Widget build(BuildContext context) => Container(
    width: 16,
    height: 16,
    decoration: BoxDecoration(
      color: fill,
      shape: BoxShape.circle,
      border: Border.all(color: AppColors.white, width: 1.5),
    ),
    child: Icon(icon, size: 9, color: AppColors.white),
  );
}

class _StopLabel extends StatelessWidget {
  const _StopLabel({
    required this.at,
    required this.label,
    required this.side,
    required this.done,
    required this.next,
    required this.maxX,
  });
  final Offset at;
  final String label;
  final _Side side;
  final bool done;
  final bool next;
  final double maxX;

  @override
  Widget build(BuildContext context) {
    final summit = label == 'Summit';
    final fill = done
        ? AppColors.sprout500
        : next
        ? AppColors.sage500
        : AppColors.white;
    final ink = done || next ? AppColors.white : AppColors.grey600;
    final pill = Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: fill,
        borderRadius: BorderRadius.circular(AppRadii.xl5),
        border: Border.all(color: done || next ? fill : AppColors.grey300),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (summit) ...[
            Icon(LucideIcons.flagTriangleRight, size: 11, color: ink),
            const SizedBox(width: 2),
          ],
          Text(label, style: AppTypography.c3Bold.copyWith(color: ink)),
        ],
      ),
    );
    return switch (side) {
      _Side.right => Positioned(left: at.dx + 10, top: at.dy - 10, child: pill),
      _Side.left => Positioned(
        right: maxX - at.dx + 10,
        top: at.dy - 10,
        child: pill,
      ),
      _Side.below => Positioned(
        left: at.dx,
        top: at.dy + 9,
        child: FractionalTranslation(
          translation: const Offset(-0.5, 0),
          child: pill,
        ),
      ),
    };
  }
}

class _MountainPainter extends CustomPainter {
  _MountainPainter({
    required this.reached,
    required this.storm,
    required this.rope,
    required this.slipped,
  });

  final int reached;
  final double storm;
  final List<Offset> rope;
  final int? slipped;

  @override
  void paint(Canvas canvas, Size size) {
    Offset p(double x, double y) => Offset(x * size.width, y * size.height);
    Path poly(List<Offset> pts) => Path()..addPolygon(pts, true);

    // Sky.
    canvas.drawRect(
      Offset.zero & size,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [AppColors.sky100, AppColors.sky50],
        ).createShader(Offset.zero & size),
    );
    // Far range.
    canvas.drawPath(
      poly([
        p(0, 0.55),
        p(0.12, 0.38),
        p(0.24, 0.50),
        p(0.86, 0.30),
        p(1, 0.42),
        p(1, 1),
        p(0, 1),
      ]),
      Paint()..color = AppColors.sage100,
    );
    // The mountain, a lit side and a shadow side.
    canvas.drawPath(
      poly([
        p(0, 1),
        p(0, 0.82),
        p(0.20, 0.66),
        p(0.32, 0.50),
        p(0.46, 0.27),
        p(0.60, 0.08),
        p(0.72, 0.30),
        p(0.86, 0.44),
        p(1, 0.58),
        p(1, 1),
      ]),
      Paint()..color = AppColors.grey300,
    );
    canvas.drawPath(
      poly([
        p(0.60, 0.08),
        p(0.72, 0.30),
        p(0.86, 0.44),
        p(1, 0.58),
        p(1, 1),
        p(0.62, 1),
        p(0.66, 0.60),
        p(0.60, 0.30),
      ]),
      Paint()..color = AppColors.grey400.withValues(alpha: 0.55),
    );
    // Snow cap.
    canvas.drawPath(
      poly([
        p(0.52, 0.21),
        p(0.60, 0.08),
        p(0.69, 0.23),
        p(0.65, 0.20),
        p(0.62, 0.25),
        p(0.58, 0.20),
        p(0.55, 0.24),
      ]),
      Paint()..color = AppColors.white,
    );

    // The route: walked in Sprout, the rest dashed.
    final walked = Paint()
      ..color = AppColors.sprout500
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round;
    final ahead = Paint()
      ..color = AppColors.white
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round;
    for (var i = 0; i < _route.length - 1; i++) {
      final a = p(_route[i].dx, _route[i].dy);
      final b = p(_route[i + 1].dx, _route[i + 1].dy);
      if (i < reached) {
        canvas.drawLine(a, b, walked);
      } else {
        final n = ((b - a).distance / 9).floor();
        for (var k = 0; k < n; k += 2) {
          canvas.drawLine(
            Offset.lerp(a, b, k / n)!,
            Offset.lerp(a, b, math.min(1, (k + 1) / n))!,
            ahead,
          );
        }
      }
    }
    for (var i = 0; i < _route.length; i++) {
      final c = p(_route[i].dx, _route[i].dy);
      canvas.drawCircle(c, 7, Paint()..color = AppColors.white);
      canvas.drawCircle(
        c,
        5,
        Paint()
          ..color = i <= reached
              ? AppColors.sprout500
              : i == reached + 1
              ? AppColors.sage500
              : AppColors.grey400,
      );
    }

    // The rope between the climbers, sagging a little.
    final ropePaint = Paint()
      ..color = AppColors.talon700
      ..strokeWidth = 2.5
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;
    for (var i = 0; i < rope.length - 1; i++) {
      final a = rope[i];
      final b = rope[i + 1];
      final tight = i + 1 == slipped || i == slipped;
      final mid = Offset.lerp(a, b, 0.5)! + Offset(0, tight ? 0 : 8);
      canvas.drawPath(
        Path()
          ..moveTo(a.dx, a.dy)
          ..quadraticBezierTo(mid.dx, mid.dy, b.dx, b.dy),
        ropePaint,
      );
    }

    // The storm climbing from below.
    final top = size.height * (1 - storm);
    final stormRect = Rect.fromLTRB(0, top - 14, size.width, size.height);
    canvas.drawRect(
      stormRect,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            AppColors.grey600.withValues(alpha: 0.0),
            AppColors.grey600.withValues(alpha: 0.75),
          ],
        ).createShader(stormRect),
    );
    final cloud = Paint()..color = AppColors.grey500.withValues(alpha: 0.8);
    for (var x = -10.0; x < size.width + 20; x += 34) {
      canvas.drawCircle(Offset(x, top + 4), 18, cloud);
      canvas.drawCircle(Offset(x + 17, top + 10), 14, cloud);
    }
  }

  @override
  bool shouldRepaint(_MountainPainter old) => true;
}
