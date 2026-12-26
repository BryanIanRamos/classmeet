import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/assets/app_icons.dart';
import '../../../profile/application/mascot_providers.dart';
import '../../application/boss_fight_adventure.dart';
import '../../application/power_cards.dart';
import 'boss_fight_art.dart';
import 'power_card.dart';
import 'power_card_scene.dart';

/// A power-up card's picture (D-47): a soft circle with confetti around it
/// as on a printed card, and on it the Boss Fight character doing the move
/// with a prop beside it ([PowerCardScene], from the Rive file). Without the
/// file (tests, a device that can't run Rive) the power-up's glyph stands
/// in the circle instead.
///
/// [solo] shows the prop alone, for the small strip. A card the rival
/// plays ([theirs]) shows it alone too, since the user's own owl isn't the
/// one playing it; an enemy's spell shows the enemy that casts it
/// ([caster]), or the one the spell belongs to when none is given.
class PowerCardArt extends ConsumerWidget {
  const PowerCardArt({
    super.key,
    required this.art,
    required this.tone,
    this.solo = false,
    this.theirs = false,
    this.caster,
  });

  final PlayArt art;
  final PowerCardTone tone;
  final bool solo;
  final bool theirs;
  final BossFightEnemy? caster;

  /// The glyph's share of the square.
  static const glyphShare = 0.38;

  /// The circle's share of the square.
  static const haloShare = 0.78;

  static IconData glyphOf(PlayArt art) => switch (art) {
    PlayArt.shield => AppIcons.shieldCheck,
    PlayArt.hint => AppIcons.lightbulb,
    PlayArt.heal => AppIcons.heartPlus,
    PlayArt.powerStrike => AppIcons.zap,
    PlayArt.anchor => AppIcons.anchor,
    PlayArt.freeze => AppIcons.snowflake,
    PlayArt.strike => AppIcons.swords,
    PlayArt.reverse => AppIcons.reply,
    PlayArt.armor => AppIcons.shield,
    PlayArt.regenerate => AppIcons.heartPulse,
    PlayArt.silence => AppIcons.volumeX,
    PlayArt.hourglass => AppIcons.hourglass,
    PlayArt.blind => AppIcons.eyeOff,
    PlayArt.attack => AppIcons.swords,
    PlayArt.charge => AppIcons.sparkles,
    PlayArt.warning => AppIcons.triangleAlert,
    PlayArt.camp => AppIcons.tent,
    PlayArt.cards => AppIcons.layers,
    PlayArt.trophy => AppIcons.trophy,
  };

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final file = ref.watch(bossFightArtProvider).value;
    final scene = PowerCardScene.of(art, by: caster);
    final alone =
        solo || (theirs && scene.character == BossFightCharacter.hero);
    final drawn = file != null && (scene.prop != null || !alone);
    return LayoutBuilder(
      builder: (context, box) {
        final side = box.biggest.shortestSide;
        return Stack(
          alignment: Alignment.center,
          children: [
            Positioned.fill(
              child: CustomPaint(
                painter: _Confetti(seed: art.index, color: tone.ink),
              ),
            ),
            Container(
              width: side * haloShare,
              height: side * haloShare,
              decoration: BoxDecoration(
                color: tone.halo,
                shape: BoxShape.circle,
              ),
            ),
            if (drawn)
              Positioned.fill(
                child: ExcludeSemantics(
                  child: PowerCardSceneView(
                    file: file,
                    scene: scene,
                    look: ref.watch(myOwlLookProvider),
                    solo: alone,
                    animate:
                        !(MediaQuery.maybeDisableAnimationsOf(context) ??
                            false),
                  ),
                ),
              )
            else
              Icon(glyphOf(art), size: side * glyphShare, color: tone.ink),
          ],
        );
      },
    );
  }
}

/// Small dots, squares and triangles scattered over the art, the same for
/// each art every time.
class _Confetti extends CustomPainter {
  const _Confetti({required this.seed, required this.color});

  final int seed;
  final Color color;

  static const pieces = 9;
  static const alpha = 0.45;

  /// A piece's size as a share of the square's side.
  static const pieceShare = 0.045;

  @override
  void paint(Canvas canvas, Size size) {
    final random = Random(seed * 7919 + 17);
    final paint = Paint()..color = color.withValues(alpha: alpha);
    final unit = size.shortestSide * pieceShare;
    for (var i = 0; i < pieces; i++) {
      // Around the edge, outside the circle in the middle.
      final angle = random.nextDouble() * 2 * pi;
      final reach = 0.40 + random.nextDouble() * 0.08;
      final at = Offset(
        size.width / 2 + cos(angle) * size.width * reach,
        size.height / 2 + sin(angle) * size.height * reach,
      );
      final s = unit * (0.6 + random.nextDouble() * 0.8);
      canvas
        ..save()
        ..translate(at.dx, at.dy)
        ..rotate(random.nextDouble() * pi);
      switch (i % 3) {
        case 0:
          canvas.drawCircle(Offset.zero, s / 2, paint);
        case 1:
          canvas.drawRect(
            Rect.fromCenter(center: Offset.zero, width: s, height: s * 0.6),
            paint,
          );
        default:
          canvas.drawPath(
            Path()
              ..moveTo(0, -s / 2)
              ..lineTo(s / 2, s / 2)
              ..lineTo(-s / 2, s / 2)
              ..close(),
            paint,
          );
      }
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(_Confetti old) => old.seed != seed || old.color != color;
}
