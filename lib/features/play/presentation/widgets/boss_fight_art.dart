import 'package:flutter/foundation.dart' show listEquals;
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:rive/rive.dart';

import '../../../../core/assets/app_animations.dart';
import '../../../../core/theme/owl_colors.dart';
import '../../../../data/models/mascot.dart';
import '../../application/boss_fight_adventure.dart';

/// The Rive file with the Boss Fight characters (D-38), or null to draw the
/// plain-shape fighters instead.
///
/// Null by default, so tests and tools need no native Rive library;
/// `main.dart` turns the real file on with [loadBossFightArt].
final bossFightArtProvider = FutureProvider<File?>((_) => null);

/// Loads the characters for [bossFightArtProvider]. A device that can't run
/// Rive gets null, and with it the plain shapes: the game never waits on
/// its art.
///
/// Flutter's own renderer draws them: they are small, and this keeps them
/// in the arena's canvas, under its clip and beside its other layers.
Future<File?> loadBossFightArt(Ref ref) async {
  try {
    final init = await RiveNative.init();
    if (init is RiveNativeInitFailed) {
      debugPrint('Boss Fight art not loaded: $init');
      return null;
    }
    final file = await File.asset(
      AppAnimations.bossFight,
      riveFactory: Factory.flutter,
    );
    if (file != null) ref.onDispose(file.dispose);
    return file;
  } catch (error) {
    debugPrint('Boss Fight art not loaded: $error');
    return null;
  }
}

/// A character of the Rive file: its artboard, and the switch that puts up
/// its guard.
enum BossFightCharacter {
  hero('Hero Owl', feetAt: 965, guard: 'shielded'),

  /// Drawn larger in its artboard than the others: at full size the first
  /// enemy stood a quarter taller than the owl and taller than the boss.
  fibSprite('Fib Bot', feetAt: 950, guard: 'armored', scale: 0.8),
  muddleImp('Muddle Imp', feetAt: 788),
  blankGolem('Blank Golem', feetAt: 925),
  examWarden('Exam Warden', feetAt: 990, guard: 'armored');

  const BossFightCharacter(
    this.artboard, {
    required this.feetAt,
    this.guard,
    this.scale = 1,
  });

  final String artboard;

  /// Where its feet stand, in the artboard's units from the top.
  final double feetAt;

  /// [feetAt] as a share of the artboard.
  double get feet => feetAt / BossFightActor.artboardSize;

  /// How large it is drawn, as a share of the arena's square; it shrinks
  /// towards its feet, so it still stands on the ground.
  final double scale;

  /// How far its drawing stands in from each side of the square.
  double insetIn(double square) => square * (1 - scale) / 2;

  /// How far its head drops from where it would be at full size.
  double dropIn(double square) => square * feet * (1 - scale);

  /// The boolean of its View Model for a shield or armor; null for a
  /// character that never has one.
  final String? guard;

  static BossFightCharacter of(BossFightEnemy enemy) => switch (enemy) {
    BossFightEnemy.fibSprite => fibSprite,
    BossFightEnemy.muddleImp => muddleImp,
    BossFightEnemy.blankGolem => blankGolem,
    BossFightEnemy.examWarden => examWarden,
  };

  /// The moves its state machine knows.
  Set<BossFightMove> get moves => switch (this) {
    hero => const {
      BossFightMove.attack,
      BossFightMove.hurt,
      BossFightMove.cast,
      BossFightMove.powerStrike,
    },
    fibSprite => const {
      BossFightMove.attack,
      BossFightMove.hurt,
      BossFightMove.warn,
    },
    muddleImp => const {
      BossFightMove.attack,
      BossFightMove.hurt,
      BossFightMove.warn,
      BossFightMove.regenerate,
    },
    blankGolem => const {
      BossFightMove.attack,
      BossFightMove.hurt,
      BossFightMove.warn,
      BossFightMove.silence,
    },
    examWarden => const {
      BossFightMove.attack,
      BossFightMove.hurt,
      BossFightMove.warn,
      BossFightMove.blind,
      BossFightMove.hourglass,
      BossFightMove.switchType,
    },
  };
}

/// A one-shot animation. Its name is the trigger's name in the Rive file.
enum BossFightMove {
  attack,
  hurt,

  /// The hero casts a spell.
  cast,
  powerStrike,

  /// An enemy shows that it casts on the next question.
  warn,
  regenerate,
  silence,
  blind,
  hourglass,
  switchType,
}

/// The hero owl's face (D-49), its Rive `expression` number by [index]:
/// [none] leaves the face to the pose (it blinks, or cheers in a victory).
enum OwlExpression { none, focused, worried, scared, happy }

/// One animated character: breathes while it waits, plays a [BossFightMove]
/// when told to ([BossFightActorState.play]), and holds its shield, fall or
/// cheer as long as [guarded], [defeated] or [victory] is on.
///
/// With [animate] off (reduced motion) it stands still: moves are skipped
/// and a change of pose shows at once.
///
/// The hero wears [look] (D-44): its feathers, accent and the pieces the
/// Rive file switches with its `hat`, `glasses` and `neckwear` numbers.
class BossFightActor extends StatefulWidget {
  const BossFightActor({
    super.key,
    required this.file,
    required this.character,
    this.guarded = false,
    this.defeated = false,
    this.victory = false,
    this.animate = true,
    this.look = OwlLook.starter,
    this.climbing = false,
    this.slipping = false,
    this.hanging = false,
    this.expression = OwlExpression.none,
  });

  final File file;
  final BossFightCharacter character;
  final bool guarded;
  final bool defeated;

  /// Cheers; only the hero does.
  final bool victory;
  final bool animate;

  /// How the hero owl is dressed; other characters ignore it.
  final OwlLook look;

  /// The hero climbs hand over hand (Summit Climb, D-49); the others
  /// ignore it, like [hanging] and [expression].
  final bool climbing;

  /// The hero loses its footing: feet fly up, body tips back, wings thrown
  /// up. Held while it drops to the rope's end, then [hanging] takes over.
  final bool slipping;

  /// The hero hangs from the rope after a slip, wings up, feet kicking.
  final bool hanging;

  /// The hero's face, over whatever pose it is in.
  final OwlExpression expression;

  /// The artboards are squares of this many units.
  static const artboardSize = 1024.0;

  /// How long the longest pose takes to settle, and the step it is run in.
  static const _settleTime = Duration(seconds: 2);
  static const _settleStep = Duration(microseconds: 16667);

  @override
  State<BossFightActor> createState() => BossFightActorState();
}

class BossFightActorState extends State<BossFightActor> {
  late RiveWidgetController _controller;
  late ViewModelInstance _model;

  @override
  void initState() {
    super.initState();
    _create();
  }

  void _create() {
    _controller = RiveWidgetController(
      widget.file,
      artboardSelector: ArtboardSelector.byName(widget.character.artboard),
      main: DataBind.auto(),
    );
    // The controller made this instance, so it disposes it too.
    _model = _controller.viewModelInstance!;
    _dress();
    _pose();
    // One that is down already when the arena opens doesn't fall again.
    if (widget.defeated) _settle();
    _controller.active = widget.animate;
  }

  void _disposeRive() {
    _controller.dispose();
  }

  @override
  void didUpdateWidget(BossFightActor oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.file != oldWidget.file ||
        widget.character != oldWidget.character) {
      final (controller, model) = (_controller, _model);
      _create();
      // The old one is still on screen until this frame is built.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        controller.dispose();
        model.dispose();
      });
      return;
    }
    if (!listEquals(widget.look.pieces, oldWidget.look.pieces)) _dress();
    _pose();
    if (widget.animate != oldWidget.animate) {
      _controller.active = widget.animate;
    }
  }

  @override
  void dispose() {
    _disposeRive();
    super.dispose();
  }

  /// Plays [move] once; nothing for a move the character doesn't know, or
  /// with [BossFightActor.animate] off.
  void play(BossFightMove move) {
    if (!widget.animate || !widget.character.moves.contains(move)) return;
    _model.trigger(move.name)?.trigger();
    _controller.scheduleRepaint();
  }

  /// Puts the hero in [BossFightActor.look].
  void _dress() {
    if (widget.character != BossFightCharacter.hero) return;
    final look = widget.look;
    final feathers = OwlColors.feathers[look.feathers.name] ?? OwlColors.ocean;
    void paint(String name, Color color) => _model.color(name)?.value = color;
    void wear(String name, Enum piece) =>
        _model.number(name)?.value = piece.index.toDouble();
    paint('featherBase', feathers.base);
    paint('featherLight', feathers.light);
    paint('featherMid', feathers.mid);
    paint('featherDark', feathers.dark);
    paint('accent', OwlColors.accents[look.accent.name] ?? OwlColors.ink);
    wear('hat', look.hat);
    wear('glasses', look.glasses);
    wear('neckwear', look.neckwear);
    _controller.scheduleRepaint();
  }

  /// Sets the poses that hold.
  void _pose() {
    var changed = false;
    void set(String name, bool value) {
      final property = _model.boolean(name);
      if (property == null || property.value == value) return;
      property.value = value;
      changed = true;
    }

    set('defeated', widget.defeated);
    if (widget.character == BossFightCharacter.hero) {
      set('victory', widget.victory);
      set('climbing', widget.climbing);
      set('slipping', widget.slipping);
      set('hanging', widget.hanging);
      final face = _model.number('expression');
      final value = widget.expression.index.toDouble();
      if (face != null && face.value != value) {
        face.value = value;
        changed = true;
      }
    }
    if (widget.character.guard case final guard?) set(guard, widget.guarded);
    if (!changed) return;
    if (!widget.animate) _settle();
    _controller.scheduleRepaint();
  }

  /// Runs the change of pose to its end without showing it.
  void _settle() {
    const step = BossFightActor._settleStep;
    final seconds = step.inMicroseconds / Duration.microsecondsPerSecond;
    final steps =
        BossFightActor._settleTime.inMicroseconds ~/ step.inMicroseconds;
    for (var i = 0; i < steps; i++) {
      _controller.stateMachine.advanceAndApply(seconds);
    }
  }

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: RepaintBoundary(child: RiveWidget(controller: _controller)),
    );
  }
}
