import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:rive/rive.dart';

import '../../../../data/models/mascot.dart';
import '../../application/boss_fight_adventure.dart';
import '../../application/power_cards.dart';
import 'boss_fight_art.dart';

/// What a [PlayArt] shows when the Rive file is loaded (D-47): a character
/// of the Boss Fight doing the move, and a prop floating beside it, both
/// from `boss_fight.riv`. A part can be missing: the rival's 1v1 cards and
/// the small strip show the prop alone, and some enemy spells have no prop.
final class PowerCardScene {
  const PowerCardScene({
    this.character,
    this.move,
    this.guarded = false,
    this.victory = false,
    this.prop,
  });

  final BossFightCharacter? character;

  /// Played once when the card is up.
  final BossFightMove? move;
  final bool guarded;

  /// The hero cheers.
  final bool victory;

  /// The prop's artboard in the Rive file.
  final String? prop;

  static const _hero = BossFightCharacter.hero;

  /// The scene for [art]. An enemy's spell cast [by] another enemy than
  /// the one it is drawn with (the boss casts Armor, which Fib Sprite
  /// shows) puts the caster in; a move it doesn't know becomes its warning.
  static PowerCardScene of(PlayArt art, {BossFightEnemy? by}) {
    final scene = _of(art);
    final character = scene.character;
    if (by == null || character == null || character == _hero) return scene;
    final caster = BossFightCharacter.of(by);
    if (caster == character) return scene;
    final move = scene.move;
    return PowerCardScene(
      character: caster,
      move: move == null || caster.moves.contains(move)
          ? move
          : BossFightMove.warn,
      guarded: scene.guarded,
      victory: scene.victory,
      prop: scene.prop,
    );
  }

  @override
  bool operator ==(Object other) =>
      other is PowerCardScene &&
      other.character == character &&
      other.move == move &&
      other.guarded == guarded &&
      other.victory == victory &&
      other.prop == prop;

  @override
  int get hashCode => Object.hash(character, move, guarded, victory, prop);

  static PowerCardScene _of(PlayArt art) => switch (art) {
    PlayArt.shield => const PowerCardScene(
      character: _hero,
      guarded: true,
      prop: 'Prop Shield',
    ),
    PlayArt.hint => const PowerCardScene(
      character: _hero,
      move: BossFightMove.cast,
      prop: 'Prop Bulb',
    ),
    PlayArt.heal => const PowerCardScene(
      character: _hero,
      move: BossFightMove.cast,
      prop: 'Prop Heart',
    ),
    PlayArt.powerStrike => const PowerCardScene(
      character: _hero,
      move: BossFightMove.powerStrike,
      prop: 'Prop Bolt',
    ),
    PlayArt.anchor => const PowerCardScene(
      character: _hero,
      move: BossFightMove.cast,
      prop: 'Prop Anchor',
    ),
    PlayArt.freeze => const PowerCardScene(
      character: _hero,
      move: BossFightMove.cast,
      prop: 'Prop Snowflake',
    ),
    PlayArt.strike || PlayArt.attack => const PowerCardScene(
      character: _hero,
      move: BossFightMove.attack,
      prop: 'Prop Swords',
    ),
    PlayArt.reverse => const PowerCardScene(
      character: _hero,
      move: BossFightMove.cast,
      prop: 'Prop Reverse',
    ),
    PlayArt.charge => const PowerCardScene(
      character: _hero,
      move: BossFightMove.cast,
      prop: 'Prop Sparkles',
    ),
    PlayArt.trophy => const PowerCardScene(
      character: _hero,
      victory: true,
      prop: 'Prop Trophy',
    ),
    PlayArt.camp => const PowerCardScene(prop: 'Prop Tent'),
    PlayArt.cards => const PowerCardScene(prop: 'Prop Cards'),
    PlayArt.armor => const PowerCardScene(
      character: BossFightCharacter.fibSprite,
      guarded: true,
      prop: 'Prop Shield',
    ),
    PlayArt.regenerate => const PowerCardScene(
      character: BossFightCharacter.muddleImp,
      move: BossFightMove.regenerate,
      prop: 'Prop Heart',
    ),
    PlayArt.silence => const PowerCardScene(
      character: BossFightCharacter.blankGolem,
      move: BossFightMove.silence,
    ),
    PlayArt.hourglass => const PowerCardScene(
      character: BossFightCharacter.examWarden,
      move: BossFightMove.hourglass,
    ),
    PlayArt.blind => const PowerCardScene(
      character: BossFightCharacter.examWarden,
      move: BossFightMove.blind,
    ),
    PlayArt.warning => const PowerCardScene(
      character: BossFightCharacter.fibSprite,
      move: BossFightMove.warn,
    ),
  };
}

/// Draws a [PowerCardScene] from [file] in a square: the character at the
/// bottom left and the prop at the top right, or the prop alone in the
/// middle when [solo] is on or there is no character. The prop bobs and
/// the move plays once, both only when [animate] is on.
class PowerCardSceneView extends StatefulWidget {
  const PowerCardSceneView({
    super.key,
    required this.file,
    required this.scene,
    required this.look,
    this.solo = false,
    this.animate = true,
  });

  final File file;
  final PowerCardScene scene;
  final OwlLook look;
  final bool solo;
  final bool animate;

  /// The character's square, as a share of the art.
  static const characterShare = 0.92;

  /// The prop's square beside a character, and alone.
  static const propShare = 0.46;
  static const soloPropShare = 0.74;

  /// How long after the card shows its move plays: once the pop-up's flip
  /// has landed.
  static const moveDelay = Duration(milliseconds: 900);

  /// One bob of the prop, up and back.
  static const bobTime = Duration(milliseconds: 1800);

  /// How far the prop bobs, as a share of the art.
  static const bobShare = 0.03;

  /// How far it tilts, in turns.
  static const tiltTurns = 0.012;

  @override
  State<PowerCardSceneView> createState() => _PowerCardSceneViewState();
}

class _PowerCardSceneViewState extends State<PowerCardSceneView>
    with SingleTickerProviderStateMixin {
  final _actor = GlobalKey<BossFightActorState>();
  late final AnimationController _bob = AnimationController(
    vsync: this,
    duration: PowerCardSceneView.bobTime,
  );
  Timer? _move;

  @override
  void initState() {
    super.initState();
    _start();
  }

  @override
  void didUpdateWidget(PowerCardSceneView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.animate != oldWidget.animate ||
        widget.scene != oldWidget.scene) {
      _start();
    }
  }

  void _start() {
    _move?.cancel();
    if (!widget.animate) {
      _bob
        ..stop()
        ..value = 0;
      return;
    }
    _bob.repeat(reverse: true);
    if (widget.scene.move case final move?) {
      _move = Timer(
        PowerCardSceneView.moveDelay,
        () => _actor.currentState?.play(move),
      );
    }
  }

  @override
  void dispose() {
    _move?.cancel();
    _bob.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scene = widget.scene;
    final character = widget.solo ? null : scene.character;
    return LayoutBuilder(
      builder: (context, box) {
        final side = box.biggest.shortestSide;
        final prop = scene.prop;
        return Stack(
          clipBehavior: Clip.none,
          children: [
            if (character != null)
              Positioned(
                left: 0,
                bottom: 0,
                width: side * PowerCardSceneView.characterShare,
                height: side * PowerCardSceneView.characterShare,
                child: Transform.scale(
                  scale: character.scale,
                  alignment: Alignment(0, character.feet * 2 - 1),
                  child: BossFightActor(
                    key: _actor,
                    file: widget.file,
                    character: character,
                    guarded: scene.guarded,
                    victory: scene.victory,
                    animate: widget.animate,
                    look: widget.look,
                  ),
                ),
              ),
            if (prop != null)
              _bobbing(
                side: side,
                alone: character == null,
                child: PropView(file: widget.file, artboard: prop),
              ),
          ],
        );
      },
    );
  }

  Widget _bobbing({
    required double side,
    required bool alone,
    required Widget child,
  }) {
    final size =
        side *
        (alone
            ? PowerCardSceneView.soloPropShare
            : PowerCardSceneView.propShare);
    final at = alone
        ? Offset((side - size) / 2, (side - size) / 2)
        : Offset(side - size, 0);
    return Positioned(
      left: at.dx,
      top: at.dy,
      width: size,
      height: size,
      child: AnimatedBuilder(
        animation: _bob,
        builder: (context, child) {
          final t = Curves.easeInOut.transform(_bob.value);
          return Transform.translate(
            offset: Offset(0, -side * PowerCardSceneView.bobShare * t),
            child: Transform.rotate(
              angle: 2 * pi * PowerCardSceneView.tiltTurns * (t * 2 - 1),
              child: child,
            ),
          );
        },
        child: child,
      ),
    );
  }
}

/// One still prop artboard of the Rive file.
class PropView extends StatefulWidget {
  const PropView({super.key, required this.file, required this.artboard});

  final File file;
  final String artboard;

  @override
  State<PropView> createState() => _PropViewState();
}

class _PropViewState extends State<PropView> {
  late RiveWidgetController _controller = _create();

  /// Still: it is drawn once, and the bob moves it from outside.
  RiveWidgetController _create() => RiveWidgetController(
    widget.file,
    artboardSelector: ArtboardSelector.byName(widget.artboard),
  )..active = false;

  @override
  void didUpdateWidget(PropView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.file == oldWidget.file &&
        widget.artboard == oldWidget.artboard) {
      return;
    }
    final old = _controller;
    _controller = _create();
    // The old one is still on screen until this frame is built.
    WidgetsBinding.instance.addPostFrameCallback((_) => old.dispose());
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => IgnorePointer(
    child: RepaintBoundary(child: RiveWidget(controller: _controller)),
  );
}
