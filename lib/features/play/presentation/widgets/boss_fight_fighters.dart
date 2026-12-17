import 'dart:math';

import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radii.dart';
import '../../application/boss_fight_adventure.dart';

/// The player's fighter in a Boss Fight: a placeholder made of plain shapes
/// (D-31) until the owl art arrives. An Ember-500 square body with
/// Ember-700 rectangle arms and feet, and eyes that look at the boss.
///
/// [punch] (0 to 1) raises the front arm toward the boss, for the attack.
/// A Quiz Battle's rival (D-37) is the same fighter in [rivalBody] and
/// [rivalLimb].
class BossFightHero extends StatelessWidget {
  const BossFightHero({
    super.key,
    this.punch = 0,
    this.body = bodyColor,
    this.limb = limbColor,
  });

  final double punch;
  final Color body;
  final Color limb;

  static const bodySize = 56.0;
  static const armWidth = 12.0;
  static const armLength = 30.0;
  static const footWidth = 14.0;
  static const footHeight = 10.0;
  static const eyeSize = 14.0;
  static const pupilSize = 7.0;

  /// The eyes' distance from the top and from the body's sides.
  static const eyeTop = 14.0;
  static const eyeInset = 12.0;

  /// The feet's distance from the body's sides.
  static const footInset = 8.0;

  /// The whole fighter, arms and feet included.
  static const size = Size(bodySize + 2 * armWidth, bodySize + footHeight);

  static const bodyColor = AppColors.ember500;
  static const limbColor = AppColors.ember700;
  static const rivalBody = AppColors.sky500;
  static const rivalLimb = AppColors.sky700;

  @override
  Widget build(BuildContext context) {
    return SizedBox.fromSize(
      size: size,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          // Feet.
          for (final left in [
            armWidth + footInset,
            armWidth + bodySize - footInset - footWidth,
          ])
            Positioned(
              left: left,
              bottom: 0,
              child: _Block(width: footWidth, height: footHeight, color: limb),
            ),
          // Back arm.
          Positioned(
            left: 0,
            top: bodySize / 2 - armLength / 2,
            child: _Block(width: armWidth, height: armLength, color: limb),
          ),
          // Body.
          Positioned(
            left: armWidth,
            top: 0,
            child: _Block(
              width: bodySize,
              height: bodySize,
              color: body,
              radius: AppRadii.xs,
            ),
          ),
          // Eyes, looking right.
          for (final left in [
            armWidth + eyeInset,
            armWidth + bodySize - eyeInset - eyeSize,
          ])
            Positioned(
              left: left,
              top: eyeTop,
              child: const _Eye(
                size: eyeSize,
                pupil: pupilSize,
                look: Alignment.centerRight,
              ),
            ),
          // Front arm: swings up and forward on a punch.
          Positioned(
            left: armWidth + bodySize,
            top: bodySize / 2 - armLength / 2,
            child: Transform.rotate(
              angle: -punch * pi / 2,
              alignment: Alignment.topCenter,
              child: _Block(width: armWidth, height: armLength, color: limb),
            ),
          ),
        ],
      ),
    );
  }
}

/// An enemy of a Boss Fight adventure (D-32), drawn in plain shapes until
/// there is art: [BossFightSprite], [BossFightImp], [BossFightGolem], or
/// the boss, [BossFightBoss]. [punch] (0 to 1) swings its front arm toward
/// the player.
class BossFightFoe extends StatelessWidget {
  const BossFightFoe({super.key, required this.enemy, this.punch = 0});

  final BossFightEnemy enemy;
  final double punch;

  /// The whole enemy's size, arms included.
  static Size sizeOf(BossFightEnemy enemy) => switch (enemy) {
    BossFightEnemy.fibSprite => BossFightSprite.size,
    BossFightEnemy.muddleImp => BossFightImp.size,
    BossFightEnemy.blankGolem => BossFightGolem.size,
    BossFightEnemy.examWarden => BossFightBoss.size,
  };

  @override
  Widget build(BuildContext context) => switch (enemy) {
    BossFightEnemy.fibSprite => BossFightSprite(punch: punch),
    BossFightEnemy.muddleImp => BossFightImp(punch: punch),
    BossFightEnemy.blankGolem => BossFightGolem(punch: punch),
    BossFightEnemy.examWarden => BossFightBoss(punch: punch),
  };
}

/// Fib Sprite, the true-or-false enemy: a Sky-300 wisp floating over the
/// ground on a tail, one big eye on the player, short Sky-500 arms.
class BossFightSprite extends StatelessWidget {
  const BossFightSprite({super.key, this.punch = 0});

  final double punch;

  static const bodySize = 52.0;
  static const armWidth = 10.0;
  static const armLength = 24.0;
  static const eyeSize = 22.0;
  static const pupilSize = 11.0;
  static const eyeTop = 12.0;
  static const tailWidth = 26.0;
  static const tailHeight = 14.0;

  /// The gap under the tail: it floats.
  static const float = 8.0;

  static const size = Size(
    bodySize + 2 * armWidth,
    bodySize + tailHeight + float,
  );

  static const bodyColor = AppColors.sky300;
  static const limbColor = AppColors.sky500;

  @override
  Widget build(BuildContext context) {
    return SizedBox.fromSize(
      size: size,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          // The tail, pointing down.
          const Positioned(
            left: armWidth + (bodySize - tailWidth) / 2,
            top: bodySize - 2,
            child: RotatedBox(
              quarterTurns: 2,
              child: CustomPaint(
                size: Size(tailWidth, tailHeight),
                painter: _TrianglePainter(bodyColor),
              ),
            ),
          ),
          // Back arm (right).
          const Positioned(
            right: 0,
            top: bodySize / 2 - armLength / 2,
            child: _Block(width: armWidth, height: armLength, color: limbColor),
          ),
          const Positioned(
            left: armWidth,
            top: 0,
            child: _Block(
              width: bodySize,
              height: bodySize,
              color: bodyColor,
              radius: bodySize / 2,
            ),
          ),
          const Positioned(
            left: armWidth + (bodySize - eyeSize) / 2,
            top: eyeTop,
            child: _Eye(
              size: eyeSize,
              pupil: pupilSize,
              look: Alignment.centerLeft,
            ),
          ),
          // Front arm (left).
          Positioned(
            left: 0,
            top: bodySize / 2 - armLength / 2,
            child: Transform.rotate(
              angle: punch * pi / 2,
              alignment: Alignment.topCenter,
              child: const _Block(
                width: armWidth,
                height: armLength,
                color: limbColor,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Muddle Imp, the multiple-choice enemy: a Talon-500 square with two small
/// Talon-700 horns, a grin, Talon-700 arms and feet.
class BossFightImp extends StatelessWidget {
  const BossFightImp({super.key, this.punch = 0});

  final double punch;

  static const bodySize = 56.0;
  static const armWidth = 12.0;
  static const armLength = 28.0;
  static const hornSize = 12.0;
  static const hornInset = 8.0;
  static const footWidth = 14.0;
  static const footHeight = 10.0;
  static const footInset = 8.0;
  static const eyeSize = 14.0;
  static const pupilSize = 7.0;
  static const eyeTop = 14.0;
  static const eyeInset = 10.0;
  static const grinWidth = 26.0;
  static const grinHeight = 6.0;
  static const grinTop = 38.0;

  static const size = Size(
    bodySize + 2 * armWidth,
    hornSize + bodySize + footHeight,
  );

  static const bodyColor = AppColors.talon500;
  static const limbColor = AppColors.talon700;

  @override
  Widget build(BuildContext context) {
    const top = hornSize;
    return SizedBox.fromSize(
      size: size,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          for (final left in [
            armWidth + hornInset,
            armWidth + bodySize - hornInset - hornSize,
          ])
            Positioned(
              left: left,
              top: 0,
              child: const CustomPaint(
                size: Size(hornSize, hornSize),
                painter: _TrianglePainter(limbColor),
              ),
            ),
          for (final left in [
            armWidth + footInset,
            armWidth + bodySize - footInset - footWidth,
          ])
            Positioned(
              left: left,
              bottom: 0,
              child: const _Block(
                width: footWidth,
                height: footHeight,
                color: limbColor,
              ),
            ),
          const Positioned(
            right: 0,
            top: top + bodySize / 2 - armLength / 2,
            child: _Block(width: armWidth, height: armLength, color: limbColor),
          ),
          const Positioned(
            left: armWidth,
            top: top,
            child: _Block(
              width: bodySize,
              height: bodySize,
              color: bodyColor,
              radius: AppRadii.xs,
            ),
          ),
          for (final left in [
            armWidth + eyeInset,
            armWidth + bodySize - eyeInset - eyeSize,
          ])
            Positioned(
              left: left,
              top: top + eyeTop,
              child: const _Eye(
                size: eyeSize,
                pupil: pupilSize,
                look: Alignment.centerLeft,
              ),
            ),
          const Positioned(
            left: armWidth + (bodySize - grinWidth) / 2,
            top: top + grinTop,
            child: _Block(
              width: grinWidth,
              height: grinHeight,
              color: AppColors.grey900,
              radius: grinHeight / 2,
            ),
          ),
          Positioned(
            left: 0,
            top: top + bodySize / 2 - armLength / 2,
            child: Transform.rotate(
              angle: punch * pi / 2,
              alignment: Alignment.topCenter,
              child: const _Block(
                width: armWidth,
                height: armLength,
                color: limbColor,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Blank Golem, the fill-in-the-blanks enemy: Grey-400 blocks (a head on a
/// wide body) with three blank squares on its chest, Grey-600 arms and feet.
class BossFightGolem extends StatelessWidget {
  const BossFightGolem({super.key, this.punch = 0});

  final double punch;

  static const bodyWidth = 72.0;
  static const bodyHeight = 62.0;
  static const headWidth = 44.0;
  static const headHeight = 28.0;
  static const armWidth = 16.0;
  static const armLength = 40.0;
  static const footWidth = 20.0;
  static const footHeight = 12.0;
  static const footInset = 10.0;
  static const eyeSize = 12.0;
  static const pupilSize = 6.0;
  static const eyeInset = 8.0;
  static const blankSize = 14.0;
  static const blankTop = 30.0;
  static const blankBorder = 2.0;

  static const size = Size(
    bodyWidth + 2 * armWidth,
    headHeight + bodyHeight + footHeight,
  );

  static const bodyColor = AppColors.grey400;
  static const limbColor = AppColors.grey600;

  @override
  Widget build(BuildContext context) {
    const headLeft = armWidth + (bodyWidth - headWidth) / 2;
    const blankGap = (bodyWidth - 3 * blankSize) / 4;
    return SizedBox.fromSize(
      size: size,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          for (final left in [
            armWidth + footInset,
            armWidth + bodyWidth - footInset - footWidth,
          ])
            Positioned(
              left: left,
              bottom: 0,
              child: const _Block(
                width: footWidth,
                height: footHeight,
                color: limbColor,
              ),
            ),
          const Positioned(
            right: 0,
            top: headHeight + AppRadii.xs,
            child: _Block(width: armWidth, height: armLength, color: limbColor),
          ),
          const Positioned(
            left: headLeft,
            top: 0,
            child: _Block(
              width: headWidth,
              height: headHeight,
              color: bodyColor,
              radius: AppRadii.xs,
            ),
          ),
          for (final left in [
            headLeft + eyeInset,
            headLeft + headWidth - eyeInset - eyeSize,
          ])
            Positioned(
              left: left,
              top: (headHeight - eyeSize) / 2,
              child: const _Eye(
                size: eyeSize,
                pupil: pupilSize,
                look: Alignment.centerLeft,
              ),
            ),
          const Positioned(
            left: armWidth,
            top: headHeight,
            child: _Block(
              width: bodyWidth,
              height: bodyHeight,
              color: bodyColor,
              radius: AppRadii.xs,
            ),
          ),
          // Three blanks on the chest.
          for (var i = 0; i < 3; i++)
            Positioned(
              left: armWidth + blankGap + i * (blankSize + blankGap),
              top: headHeight + blankTop,
              child: Container(
                width: blankSize,
                height: blankSize,
                decoration: BoxDecoration(
                  color: AppColors.white,
                  border: Border.all(color: limbColor, width: blankBorder),
                ),
              ),
            ),
          Positioned(
            left: 0,
            top: headHeight + AppRadii.xs,
            child: Transform.rotate(
              angle: punch * pi / 2,
              alignment: Alignment.topCenter,
              child: const _Block(
                width: armWidth,
                height: armLength,
                color: limbColor,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// The boss of a Boss Fight, the Exam Warden: a placeholder made of plain
/// shapes (D-31). A larger Plume-500 square with Talon-500 triangle horns,
/// Plume-300 rectangle arms, a frown and eyes that look at the player.
///
/// [punch] (0 to 1) raises the front arm toward the player.
class BossFightBoss extends StatelessWidget {
  const BossFightBoss({super.key, this.punch = 0});

  final double punch;

  static const bodySize = 76.0;
  static const armWidth = 14.0;
  static const armLength = 38.0;
  static const hornWidth = 18.0;
  static const hornHeight = 18.0;
  static const footWidth = 18.0;
  static const footHeight = 10.0;
  static const eyeSize = 18.0;
  static const pupilSize = 9.0;
  static const browWidth = 22.0;
  static const browHeight = 5.0;
  static const mouthWidth = 30.0;
  static const mouthHeight = 8.0;

  /// Where the face sits on the body: eyes, brows and mouth from the top,
  /// eyes and horns from the sides.
  static const eyeTop = 22.0;
  static const eyeInset = 14.0;
  static const browTop = 14.0;
  static const mouthTop = 54.0;
  static const hornInset = 8.0;

  /// The feet's distance from the body's sides.
  static const footInset = 12.0;

  /// The brows' tilt, in radians: a frown.
  static const browTilt = 0.35;

  /// The whole boss, arms, horns and feet included.
  static const size = Size(
    bodySize + 2 * armWidth,
    hornHeight + bodySize + footHeight,
  );

  static const bodyColor = AppColors.plume500;
  static const limbColor = AppColors.plume300;
  static const hornColor = AppColors.talon500;

  @override
  Widget build(BuildContext context) {
    const top = hornHeight;
    return SizedBox.fromSize(
      size: size,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          // Horns.
          for (final left in [
            armWidth + hornInset,
            armWidth + bodySize - hornInset - hornWidth,
          ])
            Positioned(
              left: left,
              top: 0,
              child: const CustomPaint(
                size: Size(hornWidth, hornHeight),
                painter: _TrianglePainter(hornColor),
              ),
            ),
          // Feet.
          for (final left in [
            armWidth + footInset,
            armWidth + bodySize - footInset - footWidth,
          ])
            Positioned(
              left: left,
              bottom: 0,
              child: const _Block(
                width: footWidth,
                height: footHeight,
                color: limbColor,
              ),
            ),
          // Back arm (right).
          const Positioned(
            right: 0,
            top: top + bodySize / 2 - armLength / 2,
            child: _Block(width: armWidth, height: armLength, color: limbColor),
          ),
          // Body.
          const Positioned(
            left: armWidth,
            top: top,
            child: _Block(
              width: bodySize,
              height: bodySize,
              color: bodyColor,
              radius: AppRadii.xs,
            ),
          ),
          // Eyes, looking left, under a frown.
          for (final (left, tilt) in [
            (armWidth + eyeInset, browTilt),
            (armWidth + bodySize - eyeInset - eyeSize, -browTilt),
          ]) ...[
            Positioned(
              left: left,
              top: top + eyeTop,
              child: const _Eye(
                size: eyeSize,
                pupil: pupilSize,
                look: Alignment.centerLeft,
              ),
            ),
            Positioned(
              left: left - (browWidth - eyeSize) / 2,
              top: top + browTop,
              child: Transform.rotate(
                angle: tilt,
                child: const _Block(
                  width: browWidth,
                  height: browHeight,
                  color: AppColors.grey900,
                ),
              ),
            ),
          ],
          const Positioned(
            left: armWidth + (bodySize - mouthWidth) / 2,
            top: top + mouthTop,
            child: _Block(
              width: mouthWidth,
              height: mouthHeight,
              color: AppColors.grey900,
              radius: AppRadii.xs / 2,
            ),
          ),
          // Front arm (left): swings up and toward the player on a punch.
          Positioned(
            left: 0,
            top: top + bodySize / 2 - armLength / 2,
            child: Transform.rotate(
              angle: punch * pi / 2,
              alignment: Alignment.topCenter,
              child: const _Block(
                width: armWidth,
                height: armLength,
                color: limbColor,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Block extends StatelessWidget {
  const _Block({
    required this.width,
    required this.height,
    required this.color,
    this.radius = AppRadii.none,
  });

  final double width;
  final double height;
  final Color color;
  final double radius;

  @override
  Widget build(BuildContext context) => Container(
    width: width,
    height: height,
    decoration: BoxDecoration(
      color: color,
      borderRadius: BorderRadius.circular(radius),
    ),
  );
}

class _Eye extends StatelessWidget {
  const _Eye({required this.size, required this.pupil, required this.look});

  final double size;
  final double pupil;
  final Alignment look;

  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    padding: EdgeInsets.all((size - pupil) / 4),
    alignment: look,
    decoration: const BoxDecoration(
      color: AppColors.white,
      shape: BoxShape.circle,
    ),
    child: Container(
      width: pupil,
      height: pupil,
      decoration: const BoxDecoration(
        color: AppColors.grey900,
        shape: BoxShape.circle,
      ),
    ),
  );
}

/// An upward triangle filling its box.
class _TrianglePainter extends CustomPainter {
  const _TrianglePainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final path = Path()
      ..moveTo(size.width / 2, 0)
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();
    canvas.drawPath(path, Paint()..color = color);
  }

  @override
  bool shouldRepaint(_TrianglePainter old) => old.color != color;
}
