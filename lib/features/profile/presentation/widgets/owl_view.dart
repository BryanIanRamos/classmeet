import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_motion.dart';
import '../../../../core/theme/owl_colors.dart';
import '../../../../data/models/mascot.dart';
import '../../../play/presentation/widgets/boss_fight_art.dart';
import '../../../play/presentation/widgets/boss_fight_fighters.dart';

/// Someone's owl mascot (D-44), breathing in its [look]: the Boss Fight's
/// Hero Owl from the Rive file. Without that file (tests, a device that
/// can't run Rive) it is the arena's plain fighter in the owl's feathers.
///
/// With reduced motion, or [animate] off (a small owl, where breathing
/// can't be seen), it stands still. [semanticLabel] describes it to a
/// screen reader; without one it is left out.
class OwlView extends ConsumerWidget {
  const OwlView({
    super.key,
    required this.look,
    this.size = defaultSize,
    this.semanticLabel,
    this.animate = true,
    this.climbing = false,
    this.slipping = false,
    this.hanging = false,
    this.victory = false,
    this.expression = OwlExpression.none,
  });

  final OwlLook look;

  /// The side of its square; the owl fills about four fifths of it.
  final double size;
  final String? semanticLabel;
  final bool animate;

  /// Poses and face of the Summit Climb (D-49); see [BossFightActor].
  final bool climbing;
  final bool slipping;
  final bool hanging;
  final OwlExpression expression;

  /// Cheers, as the Boss Fight's hero does after a win.
  final bool victory;

  static const defaultSize = 160.0;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final file = ref.watch(bossFightArtProvider).value;
    final moving =
        animate && AppMotion.of(context, AppMotion.standard) > Duration.zero;
    final feathers = OwlColors.feathers[look.feathers.name] ?? OwlColors.ocean;
    final owl = SizedBox.square(
      dimension: size,
      child: file != null
          ? IgnorePointer(
              child: BossFightActor(
                file: file,
                character: BossFightCharacter.hero,
                look: look,
                animate: moving,
                climbing: climbing,
                slipping: slipping,
                hanging: hanging,
                victory: victory,
                expression: expression,
              ),
            )
          : Padding(
              padding: EdgeInsets.all(size / 5),
              child: FittedBox(
                child: BossFightHero(body: feathers.base, limb: feathers.dark),
              ),
            ),
    );
    final label = semanticLabel;
    if (label == null) return ExcludeSemantics(child: owl);
    return Semantics(
      image: true,
      label: label,
      child: ExcludeSemantics(child: owl),
    );
  }
}
