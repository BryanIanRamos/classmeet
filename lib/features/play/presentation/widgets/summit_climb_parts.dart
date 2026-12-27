import 'package:flutter/material.dart';

import '../../../../core/assets/app_icons.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radii.dart';
import '../../../../core/theme/app_semantic_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../data/models/mascot.dart';
import '../../../profile/presentation/widgets/owl_view.dart';
import 'summit_mountain.dart';

/// The parts of the Summit Climb screen (D-49), as in its mockup
/// (`design/renders/summit-climb/`).

/// A white box with a Grey-200 outline (radius 12).
class SummitBox extends StatelessWidget {
  const SummitBox({
    super.key,
    required this.child,
    this.fill = AppColors.white,
  });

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

/// A rounded pill: a small icon and a bold caption.
class SummitPill extends StatelessWidget {
  const SummitPill({
    super.key,
    required this.icon,
    required this.label,
    required this.fill,
    required this.ink,
  });

  final IconData icon;
  final String label;
  final Color fill;
  final Color ink;

  static const iconSize = 14.0;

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
        Icon(icon, size: iconSize, color: ink),
        const SizedBox(width: AppSpacing.xxs),
        Flexible(
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTypography.c1Bold.copyWith(color: ink),
          ),
        ),
      ],
    ),
  );
}

/// The game's window on the tall mountain: only the stretch around the
/// team, the camera following them, with a bar on the right that shows
/// where the view is on the whole mountain, and the storm's pill.
class SummitMountainPanel extends StatelessWidget {
  const SummitMountainPanel({
    super.key,
    required this.climbers,
    required this.storm,
    required this.stormLabel,
    this.stormNear = false,
  });

  final List<SummitClimber> climbers;

  /// The storm, as a route position.
  final double storm;
  final String stormLabel;

  /// The storm is close: its pill turns Ember.
  final bool stormNear;

  static const height = 300.0;

  @override
  Widget build(BuildContext context) {
    var leader = 0.0;
    var sum = 0.0;
    for (final c in climbers) {
      if (c.at > leader) leader = c.at;
      sum += c.at;
    }
    final mean = climbers.isEmpty ? 0.0 : sum / climbers.length;
    return ClipRRect(
      borderRadius: BorderRadius.circular(AppRadii.lg),
      child: SizedBox(
        height: height,
        child: Stack(
          children: [
            Positioned.fill(
              child: SummitMountain(climbers: climbers, storm: storm),
            ),
            Positioned(
              right: AppSpacing.xs,
              top: AppSpacing.sm,
              bottom: AppSpacing.sm,
              child: ExcludeSemantics(
                child: _Altitude(at: leader, mean: mean),
              ),
            ),
            Positioned(
              left: AppSpacing.sm,
              right: AppSpacing.xl,
              bottom: AppSpacing.sm,
              child: Align(
                alignment: Alignment.centerLeft,
                child: SummitPill(
                  icon: AppIcons.cloudLightning,
                  label: stormLabel,
                  fill: stormNear
                      ? AppColors.ember500
                      : AppColors.grey900.fixedLight,
                  ink: AppColors.onFill,
                ),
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

  static const width = 22.0;
  static const flagSize = 12.0;
  static const fillAlpha = 0.85;

  @override
  Widget build(BuildContext context) => Container(
    width: width,
    padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
    decoration: BoxDecoration(
      color: AppColors.white.withValues(alpha: fillAlpha),
      borderRadius: BorderRadius.circular(AppRadii.xl5),
    ),
    child: Column(
      children: [
        const Icon(
          AppIcons.flagTriangleRight,
          size: flagSize,
          color: AppColors.ember500,
        ),
        const SizedBox(height: AppSpacing.xxs),
        Expanded(
          child: CustomPaint(
            size: const Size(width, double.infinity),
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

  static const _line = 2.0;
  static const _inset = 3.0;
  static const _corner = Radius.circular(4);
  static const _stop = 3.0;
  static const _dotRing = 5.0;
  static const _dot = 3.5;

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
        ..strokeWidth = _line,
    );
    // The view's window, where the camera keeps the team.
    const view = SummitMountainPanel.height;
    final focus = SummitMountain.altitudeOf(legs, mean);
    final top = (focus - view * SummitMountain.cameraFocus).clamp(
      0.0,
      world - view,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTRB(_inset, y(top), size.width - _inset, y(top + view)),
        _corner,
      ),
      Paint()..color = AppColors.sage100,
    );
    for (var i = 0; i <= legs; i++) {
      canvas.drawCircle(
        Offset(x, y(SummitMountain.altitudeOf(legs, i.toDouble()))),
        _stop,
        Paint()
          ..color = i <= at.floor() ? AppColors.sprout500 : AppColors.grey400,
      );
    }
    final team = Offset(x, y(SummitMountain.altitudeOf(legs, at)));
    canvas
      ..drawCircle(team, _dotRing, Paint()..color = AppColors.onFill)
      ..drawCircle(team, _dot, Paint()..color = AppColors.sage500);
  }

  @override
  bool shouldRepaint(_AltitudePainter old) => old.at != at || old.mean != mean;
}

/// How a climber shows in the team strip.
enum SummitMood {
  thinking('Thinking…', AppColors.grey500),
  answered('Answered', AppColors.sprout700),
  right('Right', AppColors.sprout700),
  missed('Missed', AppColors.ember700),
  slipped('Slipped!', AppColors.ember700),
  pulling('Pulling', AppColors.sky700),
  clue('Has a clue', AppColors.plume500),
  voted('Voted', AppColors.sage700),
  ready('Your turn', AppColors.talon700),
  resting('Resting', AppColors.sprout700);

  const SummitMood(this.label, this.ink);

  final String label;
  final Color ink;
}

/// One climber in the team strip.
final class SummitTeamEntry {
  const SummitTeamEntry({
    required this.name,
    required this.look,
    required this.mood,
    this.note,
    this.isYou = false,
  });

  final String name;
  final OwlLook look;
  final SummitMood mood;

  /// Said in place of the mood's word ("Votes Rope").
  final String? note;
  final bool isYou;
}

/// The rope team side by side: each owl, name and what they are doing.
class SummitTeamStrip extends StatelessWidget {
  const SummitTeamStrip({super.key, required this.team});

  final List<SummitTeamEntry> team;

  static const owlSize = 36.0;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Row(
      children: [
        for (final (i, mate) in team.indexed) ...[
          if (i > 0) const SizedBox(width: AppSpacing.xs),
          Expanded(
            child: Semantics(
              container: true,
              label: '${mate.name}, ${mate.note ?? mate.mood.label}',
              excludeSemantics: true,
              child: SummitBox(
                fill: mate.mood == SummitMood.slipped
                    ? AppColors.ember50
                    : mate.isYou
                    ? AppColors.sage50
                    : AppColors.white,
                child: Column(
                  children: [
                    OwlView(look: mate.look, size: owlSize, animate: false),
                    Text(
                      mate.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.c1Bold.copyWith(
                        color: c.textPrimary,
                      ),
                    ),
                    Text(
                      mate.note ?? mate.mood.label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.c3.copyWith(color: mate.mood.ink),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }
}

/// "Team rope", a segment for each strand left, and "4/6".
class SummitRopeMeter extends StatelessWidget {
  const SummitRopeMeter({super.key, required this.left, required this.of});

  final int left;
  final int of;

  static const label = 'Team rope';
  static const iconSize = 18.0;
  static const segmentWidth = 22.0;
  static const segmentHeight = 8.0;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final low = left <= 2;
    return Semantics(
      label: '$label, $left of $of',
      excludeSemantics: true,
      child: Row(
        children: [
          Icon(
            AppIcons.cable,
            size: iconSize,
            color: low ? AppColors.ember500 : AppColors.talon700,
          ),
          const SizedBox(width: AppSpacing.xxs),
          Text(
            label,
            style: AppTypography.c1Bold.copyWith(color: c.textPrimary),
          ),
          const Spacer(),
          for (var i = 0; i < of; i++)
            Flexible(
              child: Container(
                width: segmentWidth,
                height: segmentHeight,
                margin: const EdgeInsets.only(left: AppSpacing.xxs),
                decoration: BoxDecoration(
                  color: i < left
                      ? (low ? AppColors.ember500 : AppColors.talon500)
                      : AppColors.grey200,
                  borderRadius: BorderRadius.circular(AppRadii.xs),
                ),
              ),
            ),
          const SizedBox(width: AppSpacing.xs),
          Text(
            '$left/$of',
            style: AppTypography.c1Bold.copyWith(color: c.textPrimary),
          ),
        ],
      ),
    );
  }
}

/// A classmate's suggestion: their owl, "Mika suggests CPU" and a line.
class SummitSuggestion extends StatelessWidget {
  const SummitSuggestion({
    super.key,
    required this.look,
    required this.title,
    required this.line,
  });

  final OwlLook look;
  final String title;
  final String line;

  static const owlSize = 40.0;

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
          OwlView(look: look, size: owlSize, animate: false),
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

/// A piece of the rope clue: whose it is and what it says, or dots while
/// they are still sharing it.
class SummitClue extends StatelessWidget {
  const SummitClue({
    super.key,
    required this.look,
    required this.who,
    required this.clue,
  });

  final OwlLook look;
  final String who;

  /// Null while it is still being shared.
  final String? clue;

  static const owlSize = 36.0;
  static const waitingText = '• • •';

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final waiting = clue == null;
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.xs),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          OwlView(look: look, size: owlSize, animate: false),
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
                    clue ?? waitingText,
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
