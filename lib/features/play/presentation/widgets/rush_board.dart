import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/assets/app_icons.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radii.dart';
import '../../../../core/theme/app_semantic_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../data/models/mascot.dart';
import '../../../profile/application/mascot_providers.dart';
import '../../../profile/presentation/widgets/owl_view.dart';
import '../../application/semester_rush_board.dart';
import '../../application/semester_rush_controller.dart';
import '../../application/semester_rush_match.dart';
import '../../application/semester_rush_rules.dart';
import 'rush_copy.dart';

/// Colours and glyphs of Semester Rush (D-34; no Figma frame, so they are
/// the app's own, from the palette).
abstract final class RushLook {
  /// The thin gaps of the board's small parts (tokens, standings rows).
  static const tight = 2.0;

  /// Player tokens: the user is Sage, the others take the rest in turn
  /// order (each a colour of their own, up to six players).
  static const tokens = [
    AppColors.sage500,
    AppColors.ember500,
    AppColors.sprout500,
    AppColors.talon500,
    AppColors.sky500,
    AppColors.plume500,
  ];

  /// The owls of computer classmates, one each in turn order.
  static const botLooks = [
    OwlLook(
      feathers: OwlFeathers.forest,
      accent: OwlAccent.sprout,
      hat: OwlHat.beanie,
      glasses: OwlGlasses.none,
      neckwear: OwlNeckwear.scarf,
    ),
    OwlLook(
      feathers: OwlFeathers.sunset,
      accent: OwlAccent.ember,
      hat: OwlHat.none,
      neckwear: OwlNeckwear.bowTie,
    ),
    OwlLook(
      feathers: OwlFeathers.berry,
      accent: OwlAccent.violet,
      hat: OwlHat.wizard,
      glasses: OwlGlasses.none,
    ),
    OwlLook(
      feathers: OwlFeathers.slate,
      accent: OwlAccent.sky,
      glasses: OwlGlasses.square,
      neckwear: OwlNeckwear.none,
    ),
    OwlLook(
      feathers: OwlFeathers.rose,
      accent: OwlAccent.talon,
      hat: OwlHat.crown,
      glasses: OwlGlasses.starShades,
      neckwear: OwlNeckwear.medal,
    ),
  ];

  /// The owl of computer classmate [id] in [m].
  static OwlLook botLookOf(RushMatch m, String id) {
    final bots = [
      for (final p in m.players)
        if (p.level != null) p.id,
    ];
    return botLooks[max(0, bots.indexOf(id)) % botLooks.length];
  }

  static Color tokenOf(RushMatch m, String id) {
    if (id == RushState.you) return tokens.first;
    final others = [
      for (final p in m.players)
        if (p.id != RushState.you) p.id,
    ];
    final n = max(0, others.indexOf(id));
    return tokens[1 + n % (tokens.length - 1)];
  }

  /// The fill of each zone, in board order.
  static const zoneFills = [
    AppColors.sage50,
    AppColors.sky50,
    AppColors.talon50,
    AppColors.sprout50,
  ];

  static IconData iconOf(RushSpace space) => switch (space) {
    RushSpace.enrollment => AppIcons.school,
    RushSpace.study => AppIcons.bookOpen,
    RushSpace.examHall => AppIcons.clipboardCheck,
    RushSpace.duel => AppIcons.swords,
    RushSpace.popQuiz => AppIcons.zap,
    RushSpace.groupStudy => AppIcons.users,
    RushSpace.event => AppIcons.sparkles,
    RushSpace.shortcut => AppIcons.footprints,
    RushSpace.canteen => AppIcons.store,
  };

  static Color inkOf(RushSpace space) => switch (space) {
    RushSpace.enrollment => AppColors.sage700,
    RushSpace.study => AppColors.grey400,
    RushSpace.examHall => AppColors.talon700,
    RushSpace.duel => AppColors.ember500,
    RushSpace.popQuiz => AppColors.sky700,
    RushSpace.groupStudy => AppColors.sprout700,
    RushSpace.event => AppColors.plume500,
    RushSpace.shortcut => AppColors.sky700,
    RushSpace.canteen => AppColors.talon700,
  };

  static IconData iconOfItem(RushItem item) => switch (item) {
    RushItem.notes => AppIcons.notebookPen,
    RushItem.shield => AppIcons.shield,
    RushItem.extraDie => AppIcons.dices,
    RushItem.trap => AppIcons.triangleAlert,
    RushItem.swap => AppIcons.shuffle,
  };
}

/// A player's token (D-44): their owl in a circle ringed in their colour
/// in [match]. The user wears their own owl, a person theirs, and a
/// computer classmate one of [RushLook.botLooks]; the starter owl stands
/// in while a person's loads.
class RushToken extends ConsumerWidget {
  const RushToken({
    super.key,
    required this.match,
    required this.id,
    this.size = tokenSize,
  });

  final RushMatch match;
  final String id;
  final double size;

  static const tokenSize = 16.0;
  static const _ring = 1.5;
  static const _zoom = 1.4;
  static const _framing = Alignment(0, -0.5);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final player = match.players.where((p) => p.id == id).firstOrNull;
    final look = switch (player) {
      _ when id == RushState.you => ref.watch(myOwlLookProvider),
      RushPlayer(level: _?) => RushLook.botLookOf(match, id),
      _ => ref.watch(owlLookOfProvider(id)),
    };
    final ring = size < tokenSize * 2 ? _ring : _ring * 2;
    return Container(
      width: size,
      height: size,
      padding: EdgeInsets.all(ring),
      decoration: BoxDecoration(
        color: RushLook.tokenOf(match, id),
        shape: BoxShape.circle,
      ),
      child: ClipOval(
        child: ColoredBox(
          color: AppColors.white,
          // Close on the head, hat and neckwear: what tells owls apart.
          child: OverflowBox(
            maxWidth: (size - 2 * ring) * _zoom,
            maxHeight: (size - 2 * ring) * _zoom,
            alignment: _framing,
            child: OwlView(
              look: look,
              size: (size - 2 * ring) * _zoom,
              animate: false,
            ),
          ),
        ),
      ),
    );
  }
}

/// The board (D-34): the 24 spaces round the edge of a 7 × 7 square, from
/// Enrollment in the bottom right corner, along the bottom, up the left,
/// along the top and down the right; [center] fills the middle. Each space
/// shows its glyph on its zone's fill, a Trap's mark, and the tokens on
/// it; the active player's space has a Sage outline.
class RushBoardView extends StatelessWidget {
  const RushBoardView({
    super.key,
    required this.match,
    required this.center,
    this.maxExtent = maxSize,
  });

  final RushMatch match;
  final Widget center;

  /// The widest (and tallest) the board may be here.
  final double maxExtent;

  /// Spaces along each side, corners included.
  static const side = 7;

  /// The widest the board grows.
  static const maxSize = 440.0;

  static const _cellGap = 2.0;
  static const _glyphSize = 18.0;
  static const _trapSize = 10.0;
  static const _activeBorder = 2.0;

  /// The key of space [index], for tests.
  static Key cellKey(int index) => ValueKey('rush-space-$index');

  /// Row and column of space [index] on the square.
  static (int, int) cellOf(int index) {
    const last = side - 1;
    if (index <= last) return (last, last - index);
    if (index <= 2 * last) return (last - (index - last), 0);
    if (index <= 3 * last) return (0, index - 2 * last);
    return (index - 3 * last, last);
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final size = min(constraints.maxWidth, min(maxExtent, maxSize));
        final cell = size / side;
        return Center(
          child: SizedBox(
            width: size,
            height: size,
            child: Stack(
              children: [
                for (var i = 0; i < RushBoard.length; i++)
                  Positioned(
                    left: cellOf(i).$2 * cell,
                    top: cellOf(i).$1 * cell,
                    width: cell,
                    height: cell,
                    child: Padding(
                      padding: const EdgeInsets.all(_cellGap / 2),
                      child: _Space(key: cellKey(i), match: match, index: i),
                    ),
                  ),
                Positioned(
                  left: cell,
                  top: cell,
                  width: cell * (side - 2),
                  height: cell * (side - 2),
                  child: Padding(
                    padding: const EdgeInsets.all(AppSpacing.xxs),
                    child: center,
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _Space extends StatelessWidget {
  const _Space({super.key, required this.match, required this.index});

  final RushMatch match;
  final int index;

  @override
  Widget build(BuildContext context) {
    final space = RushBoard.spaceAt(index);
    final zone = (index % RushBoard.length) ~/ RushBoard.zoneLength;
    final here = [
      for (final p in match.players)
        if (p.position == index) p,
    ];
    final active = match.active.position == index && !match.finished;
    final trap = match.traps.containsKey(index);
    final names = [for (final p in here) RushCopy.who(match, p.id)];
    return Semantics(
      label: [
        '${space.label}, ${match.board.zoneAt(index).name}',
        if (trap) 'Trap',
        if (names.isNotEmpty) names.join(', '),
      ].join('. '),
      excludeSemantics: true,
      child: Container(
        decoration: BoxDecoration(
          color: RushLook.zoneFills[zone],
          borderRadius: BorderRadius.circular(AppRadii.xs),
          border: Border.all(
            color: active ? AppColors.sage500 : AppColors.white,
            width: active ? RushBoardView._activeBorder : 1,
          ),
        ),
        child: Stack(
          children: [
            Align(
              alignment: here.isEmpty ? Alignment.center : Alignment.topCenter,
              child: Padding(
                padding: EdgeInsets.only(
                  top: here.isEmpty ? 0 : AppSpacing.xxs,
                ),
                child: Icon(
                  RushLook.iconOf(space),
                  size: RushBoardView._glyphSize,
                  color: RushLook.inkOf(space),
                ),
              ),
            ),
            if (trap)
              const Positioned(
                right: RushLook.tight / 2,
                top: RushLook.tight / 2,
                child: Icon(
                  AppIcons.triangleAlert,
                  size: RushBoardView._trapSize,
                  color: AppColors.ember500,
                ),
              ),
            if (here.isNotEmpty)
              Align(
                alignment: Alignment.bottomCenter,
                child: Padding(
                  padding: const EdgeInsets.only(bottom: RushLook.tight / 2),
                  child: _Tokens(
                    match: match,
                    ids: [for (final p in here) p.id],
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// The tokens on one space, side by side, overlapping as much as the
/// space's width needs (a whole table at Enrollment).
class _Tokens extends StatelessWidget {
  const _Tokens({required this.match, required this.ids});

  final RushMatch match;
  final List<String> ids;

  @override
  Widget build(BuildContext context) {
    const size = RushToken.tokenSize;
    return LayoutBuilder(
      builder: (context, constraints) {
        final n = ids.length;
        final room = constraints.maxWidth - RushLook.tight;
        final step = n < 2
            ? 0.0
            : min(size - RushLook.tight, (room - size) / (n - 1));
        return SizedBox(
          width: size + step * (n - 1),
          height: size,
          child: Stack(
            children: [
              for (var i = 0; i < n; i++)
                Positioned(
                  left: step * i,
                  child: RushToken(match: match, id: ids[i]),
                ),
            ],
          ),
        );
      },
    );
  }
}

/// The middle of the board: the round, Finals week, and everyone's
/// Credits and Merits in standings order, the active player marked and the
/// Bounty holder crowned. It shrinks to fit the middle at large text.
class RushStandings extends StatelessWidget {
  const RushStandings({super.key, required this.match, this.tags = const {}});

  final RushMatch match;

  /// A tag after a player's name online (D-36): Away, Left, Computer.
  final Map<String, String> tags;

  static const _width = 220.0;
  static const _iconSize = 12.0;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final bounty = match.bountyHolder;
    return Container(
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(AppRadii.sm),
        border: Border.all(color: AppColors.grey200),
      ),
      padding: const EdgeInsets.all(AppSpacing.xs),
      child: FittedBox(
        fit: BoxFit.scaleDown,
        alignment: Alignment.topCenter,
        child: SizedBox(
          width: _width,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      RushCopy.roundOf(match),
                      style: AppTypography.b3.copyWith(
                        color: colors.textPrimary,
                      ),
                    ),
                  ),
                  if (match.isFinals)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.xs,
                        vertical: RushLook.tight,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.ember50,
                        borderRadius: BorderRadius.circular(AppRadii.xs),
                      ),
                      child: Text(
                        RushCopy.finalsWeek,
                        style: AppTypography.c3.copyWith(
                          color: AppColors.ember700,
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: AppSpacing.xs),
              for (final p in match.standings)
                _StandingRow(
                  match: match,
                  player: p,
                  active: !match.finished && match.active.id == p.id,
                  bounty: bounty == p.id,
                  tag: tags[p.id],
                  iconSize: _iconSize,
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _StandingRow extends StatelessWidget {
  const _StandingRow({
    required this.match,
    required this.player,
    required this.active,
    required this.bounty,
    required this.tag,
    required this.iconSize,
  });

  final RushMatch match;
  final RushPlayer player;
  final bool active;
  final bool bounty;
  final String? tag;
  final double iconSize;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final name = RushCopy.who(match, player.id);
    final tag = this.tag;
    return Semantics(
      label:
          '${RushCopy.placeOf(match.rankOf(player.id))}, $name, '
          '${tag == null ? '' : '$tag, '}'
          '${RushCopy.scoreOf(player)}'
          '${bounty ? ', Bounty' : ''}${active ? ', playing now' : ''}',
      excludeSemantics: true,
      child: Container(
        margin: const EdgeInsets.only(bottom: RushLook.tight),
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.xxs,
          vertical: RushLook.tight,
        ),
        decoration: BoxDecoration(
          color: active ? AppColors.sage50 : AppColors.white,
          borderRadius: BorderRadius.circular(AppRadii.xs),
        ),
        child: Row(
          children: [
            RushToken(match: match, id: player.id),
            const SizedBox(width: AppSpacing.xxs),
            // The name and its tag share the room left, each cut short
            // when there is not enough (large text).
            Expanded(
              child: Row(
                children: [
                  Flexible(
                    child: Text(
                      name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.c1.copyWith(
                        color: colors.textPrimary,
                      ),
                    ),
                  ),
                  if (tag != null) ...[
                    const SizedBox(width: RushLook.tight),
                    Flexible(
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.xxs,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.grey100,
                          borderRadius: BorderRadius.circular(AppRadii.xs),
                        ),
                        child: Text(
                          tag,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTypography.c3.copyWith(
                            color: colors.textSecondary,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: RushLook.tight),
                  ],
                ],
              ),
            ),
            if (bounty)
              Icon(AppIcons.crown, size: iconSize, color: AppColors.talon500),
            const SizedBox(width: AppSpacing.xxs),
            Icon(
              AppIcons.graduationCap,
              size: iconSize,
              color: AppColors.sage500,
            ),
            const SizedBox(width: RushLook.tight),
            Text(
              '${player.credits}',
              style: AppTypography.c1.copyWith(color: colors.textPrimary),
            ),
            const SizedBox(width: AppSpacing.xs),
            Icon(AppIcons.coins, size: iconSize, color: AppColors.talon500),
            const SizedBox(width: RushLook.tight),
            Text(
              '${player.merits}',
              style: AppTypography.c1.copyWith(color: colors.textPrimary),
            ),
          ],
        ),
      ),
    );
  }
}
