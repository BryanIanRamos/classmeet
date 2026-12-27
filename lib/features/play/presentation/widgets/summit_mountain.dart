import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/assets/app_icons.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radii.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../data/models/mascot.dart';
import '../../../profile/presentation/widgets/owl_view.dart';
import 'boss_fight_art.dart';
import 'summit_backdrop.dart';

/// One climber on the Summit Climb's rope (D-49).
final class SummitClimber {
  const SummitClimber({
    required this.name,
    required this.look,
    required this.at,
    this.slipped = false,
    this.expression = OwlExpression.none,
    this.cheering = false,
    this.isYou = false,
  });

  final String name;
  final OwlLook look;

  /// Where the climber is on the route: 0 = Base, 1 = Camp 1, …, the
  /// mountain's legs = the summit. Fractions are between two stops.
  final double at;

  /// Fell off the path: they hang from the rope and swing until pulled up.
  final bool slipped;
  final OwlExpression expression;

  /// The victory cheer, on the summit.
  final bool cheering;

  /// Marks the player's own owl.
  final bool isYou;
}

/// The Summit Climb's mountain (D-49): a tall world, far taller than the
/// screen, that the view scrolls through. The camera follows the team; the
/// player can drag to look around and it comes back to the team a moment
/// after they let go.
///
/// The route climbs in switchbacks from Base past one camp per leg to the
/// summit. A climber walks to a new [SummitClimber.at] in the climbing
/// pose. One who has [SummitClimber.slipped] drops to the end of the rope
/// and swings there, easing to a slow sway, until they are pulled up and
/// reeled back to the path. The storm climbs from below to [storm].
///
/// With reduced motion everything jumps to where it ends.
class SummitMountain extends StatefulWidget {
  const SummitMountain({
    super.key,
    required this.climbers,
    this.legs = defaultLegs,
    this.storm = 0,
    this.stops,
  }) : assert(legs > 0);

  /// The rope team, leader first.
  final List<SummitClimber> climbers;

  /// The legs of the route: the camps are the stops between them.
  final int legs;

  /// How high the storm has climbed, as a route position like
  /// [SummitClimber.at]; 0 keeps it below Base.
  final double storm;

  /// The stops' names, Base to summit ([legs] + 1 of them). Without them
  /// they are Base, Camp 1, … and Summit.
  final List<String>? stops;

  static const defaultLegs = 4;

  /// The height of one leg in the world.
  static const legHeight = 300.0;

  /// The side of a climber's owl.
  static const owlSize = 64.0;

  /// The world's height for [legs].
  static double worldHeight(int legs) =>
      _topMargin + legs * legHeight + _bottomMargin;

  /// The world height of route position [at] on a mountain of [legs].
  static double altitudeOf(int legs, double at) =>
      worldHeight(legs) - _bottomMargin - at.clamp(0, legs) * legHeight;

  /// Where the camera keeps the team in the view, from the top.
  static const cameraFocus = 0.58;

  @override
  State<SummitMountain> createState() => _SummitMountainState();
}

// Sizes of the world, in logical pixels.
const _topMargin = 150.0;
const _bottomMargin = 110.0;
const _ropeLength = 70.0;
const _dotOuter = 7.0;
const _dotInner = 5.0;
const _routeWidth = 3.0;
const _ropeWidth = 2.5;
const _tagOffset = 6.0;
const _badgeSize = 16.0;
const _badgeIcon = 9.0;
const _tentSize = 22.0;
const _labelGap = 12.0;
const _tentGap = SummitMountain.owlSize / 2 + 4;
const _labelPad = EdgeInsets.symmetric(horizontal: 6, vertical: 2);

// Where the owl's feet and waist are in its square, from the top.
const _feet = 0.78;
const _waist = 0.52;

// Motion.
const _walkSpeed = 0.32; // legs per second
const _fallTime = 0.45; // seconds to the end of the rope, the Rive Slip
const _reelTime = 0.9; // seconds back to the path
const _swingStart = 0.85; // radians
const _swingOmega = 3.3; // rad/s, about a 1.9 s period
const _swingDamping = 0.3;
const _swaySize = 0.07;
const _cameraRate = 4.0;
const _cameraRest = 2.5; // seconds after a drag before the camera follows
const _stormRate = 1.2;

/// The route's shape for a world [width] wide.
final class _Route {
  _Route(this.width, this.legs) {
    final n = legs * 3;
    for (var k = 0; k <= n; k++) {
      final f = k / n;
      final side = k.isEven ? -1.0 : 1.0;
      final x = k == n ? 0.5 : 0.5 + side * _amp(f);
      nodes.add(Offset(x * width, baseY - f * legs * SummitMountain.legHeight));
    }
    for (var k = 0; k < n; k++) {
      lengths.add((nodes[k + 1] - nodes[k]).distance);
    }
  }

  final double width;
  final int legs;
  final nodes = <Offset>[];
  final lengths = <double>[];

  double get height => SummitMountain.worldHeight(legs);
  double get baseY => height - _bottomMargin;
  double get summitY => _topMargin;

  /// How far the switchbacks swing from the centre at height [f] (0 at
  /// Base, 1 at the summit), in parts of the width.
  static double _amp(double f) => 0.27 - 0.16 * f;

  /// The mountain's half width at height [f].
  static double halfWidth(double f) =>
      math.max(0, _amp(f) + 0.12) * _peakFade(f);

  static double _peakFade(double f) => f < 0.86 ? 1 : 1 - (f - 0.86) / 0.24;

  Offset stop(int i) => nodes[i * 3];

  /// Each leg is walked at an even pace along its three traverses.
  (int, double) _segment(double t) {
    final c = t.clamp(0.0, legs.toDouble());
    final leg = math.min(c.floor(), legs - 1);
    final f = c - leg;
    final segs = [for (var s = 0; s < 3; s++) lengths[leg * 3 + s]];
    var d = f * (segs[0] + segs[1] + segs[2]);
    for (var s = 0; s < 3; s++) {
      if (d <= segs[s] || s == 2) {
        return (leg * 3 + s, segs[s] == 0 ? 0 : (d / segs[s]).clamp(0, 1));
      }
      d -= segs[s];
    }
    return (leg * 3 + 2, 1);
  }

  Offset at(double t) {
    final (k, u) = _segment(t);
    return Offset.lerp(nodes[k], nodes[k + 1], u)!;
  }

  /// Which way the path runs at [t]: 1 to the right, -1 to the left.
  double heading(double t) {
    final (k, _) = _segment(t);
    return nodes[k + 1].dx >= nodes[k].dx ? 1 : -1;
  }

  /// The world height of route position [t], for the storm line.
  double yAt(double t) =>
      baseY - t.clamp(0, legs.toDouble()) * SummitMountain.legHeight;
}

/// What the climbers are doing on screen; the ticker moves it toward the
/// widget's values.
final class _Live {
  _Live(this.at, this.facing);
  double at;
  double facing;
  bool climbing = false;

  /// The rope paid out below the path, 0 when on it.
  double rope = 0;
  bool falling = false;
  bool reeling = false;
  double swingClock = 0;
  double swingSign = 1;
  double angle = 0;

  bool get hanging => rope > 0.5;
}

class _SummitMountainState extends State<SummitMountain>
    with SingleTickerProviderStateMixin {
  late final Ticker _ticker = createTicker(_tick);
  final _scroll = ScrollController();
  final _frame = ValueNotifier(0);
  late List<_Live> _live;
  late double _storm = widget.storm;
  Duration _last = Duration.zero;
  double _clock = 0;
  double _viewport = 0;
  bool _placed = false;
  bool _userHold = false;
  double _resumeAt = 0;
  _Route? _route;

  bool get _reduced => MediaQuery.maybeDisableAnimationsOf(context) ?? false;

  @override
  void initState() {
    super.initState();
    _live = [for (final c in widget.climbers) _Live(c.at, 1)];
    for (final (i, c) in widget.climbers.indexed) {
      if (c.slipped) _live[i].rope = _ropeLength;
    }
  }

  @override
  void didUpdateWidget(SummitMountain old) {
    super.didUpdateWidget(old);
    final next = [
      for (final (i, c) in widget.climbers.indexed)
        i < _live.length ? _live[i] : _Live(c.at, 1),
    ];
    for (final (i, c) in widget.climbers.indexed) {
      final was = i < old.climbers.length && old.climbers[i].slipped;
      final live = next[i];
      if (c.slipped && !was) {
        live
          ..falling = true
          ..reeling = false
          ..swingClock = 0
          ..swingSign = -live.facing;
      } else if (!c.slipped && was) {
        live
          ..falling = false
          ..reeling = true;
      }
    }
    _live = next;
    _wake();
  }

  @override
  void dispose() {
    _ticker.dispose();
    _scroll.dispose();
    _frame.dispose();
    super.dispose();
  }

  void _wake() {
    if (!_ticker.isActive) {
      _last = Duration.zero;
      _ticker.start();
    }
  }

  void _tick(Duration elapsed) {
    final dt = _last == Duration.zero
        ? 1 / 60
        : math.min(0.05, (elapsed - _last).inMicroseconds / 1e6);
    _last = elapsed;
    _clock += dt;
    final route = _route;
    if (route == null) return;
    final reduced = _reduced;
    var busy = false;

    for (final (i, c) in widget.climbers.indexed) {
      final live = _live[i];
      final target = c.at.clamp(0.0, widget.legs.toDouble());
      final gap = target - live.at;
      if (reduced || gap.abs() < 0.002) {
        live.at = target;
        live.climbing = false;
      } else {
        final step = math.min(gap.abs(), _walkSpeed * dt) * gap.sign;
        live
          ..at += step
          ..climbing = !live.hanging;
        busy = true;
      }
      if (live.at > 0 && live.at < widget.legs) {
        live.facing = route.heading(live.at) * (gap < 0 ? -1 : 1);
      }

      if (c.slipped) {
        if (reduced) {
          live
            ..rope = _ropeLength
            ..falling = false
            ..angle = 0;
        } else {
          if (live.falling) {
            // A drop that speeds up, as a fall does.
            final f = math.min(1, (live.swingClock + dt) / _fallTime);
            live.rope = _ropeLength * f * f;
            if (f >= 1) {
              live
                ..rope = _ropeLength
                ..falling = false;
            }
          }
          live.swingClock += dt;
          final s = live.swingClock;
          live.angle =
              live.swingSign *
                  _swingStart *
                  math.exp(-_swingDamping * s) *
                  math.cos(_swingOmega * s) +
              _swaySize * math.sin(1.6 * s);
          busy = true; // the sway keeps going while they hang
        }
      } else if (live.rope > 0) {
        if (reduced) {
          live.rope = 0;
        } else {
          live.rope = math.max(0, live.rope - _ropeLength / _reelTime * dt);
          live.angle *= math.exp(-5 * dt);
          busy = true;
        }
        if (live.rope == 0) {
          live
            ..reeling = false
            ..angle = 0;
        }
      }
    }

    final stormGap = widget.storm - _storm;
    if (reduced || stormGap.abs() < 0.002) {
      _storm = widget.storm;
    } else {
      _storm += stormGap * (1 - math.exp(-_stormRate * dt));
      busy = true;
    }

    if (_scroll.hasClients && !_userHold && _clock >= _resumeAt) {
      final goal = _cameraGoal(route);
      final now = _scroll.offset;
      final gap = goal - now;
      if (gap.abs() > 0.5) {
        _scroll.jumpTo(
          reduced || !_placed
              ? goal
              : now + gap * (1 - math.exp(-_cameraRate * dt)),
        );
        busy = true;
      }
      _placed = true;
    }

    _frame.value++;
    if (!busy) _ticker.stop();
  }

  double _cameraGoal(_Route route) {
    if (_live.isEmpty) return 0;
    var y = 0.0;
    for (final live in _live) {
      y += route.at(live.at).dy + live.rope;
    }
    y /= _live.length;
    final max = math.max(0.0, route.height - _viewport);
    return (y - _viewport * SummitMountain.cameraFocus).clamp(0.0, max);
  }

  bool _onScroll(ScrollNotification n) {
    if (n is ScrollStartNotification && n.dragDetails != null) {
      _userHold = true;
    } else if (n is ScrollEndNotification && _userHold) {
      _userHold = false;
      _resumeAt = _clock + _cameraRest;
      _wake();
    }
    return false;
  }

  List<String> get _stopNames =>
      widget.stops ??
      ['Base', for (var i = 1; i < widget.legs; i++) 'Camp $i', 'Summit'];

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, box) {
        final width = box.maxWidth;
        if (_route?.width != width || _route?.legs != widget.legs) {
          _route = _Route(width, widget.legs);
        }
        final route = _route!;
        _viewport = box.maxHeight;
        _wake();
        return NotificationListener<ScrollNotification>(
          onNotification: _onScroll,
          child: SingleChildScrollView(
            controller: _scroll,
            physics: const ClampingScrollPhysics(),
            child: SizedBox(
              width: width,
              height: route.height,
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  Positioned.fill(child: RepaintBoundary(child: _scene(route))),
                  ..._stopsLayer(route),
                  Positioned.fill(
                    child: ListenableBuilder(
                      listenable: _frame,
                      builder: (context, _) => _liveLayer(route),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  /// The mountain behind the route: the Rive scene when the file has it
  /// and the route is the one it is drawn for, else the painted one.
  Widget _scene(_Route route) {
    final painted = CustomPaint(painter: _ScenePainter(route));
    if (widget.legs != SummitBackdropArt.legs) return painted;
    return Consumer(
      builder: (context, ref, _) {
        final file = ref.watch(bossFightArtProvider).value;
        if (file == null) return painted;
        return SummitBackdropArt(
          file: file,
          animate: !(MediaQuery.maybeDisableAnimationsOf(context) ?? false),
          fallback: painted,
        );
      },
    );
  }

  /// A tent at every camp.
  List<Widget> _stopsLayer(_Route route) {
    return [
      for (var i = 1; i < widget.legs; i++)
        Positioned(
          left: route.stop(i).dx < route.width / 2
              ? route.stop(i).dx - _tentSize - _tentGap
              : route.stop(i).dx + _tentGap,
          top: route.stop(i).dy - _tentSize - _dotOuter,
          child: const Icon(
            AppIcons.tent,
            size: _tentSize,
            color: AppColors.talon700,
          ),
        ),
    ];
  }

  Widget _liveLayer(_Route route) {
    final legs = widget.legs.toDouble();
    final reached = _live.isEmpty
        ? 0
        : _live.map((l) => l.at).reduce(math.min).floor();
    // Who stands where; climbers bunched at Base or on top spread out.
    final spots = <Offset>[];
    final ends = <int>[];
    final starts = <int>[];
    for (final (i, live) in _live.indexed) {
      if (live.at >= legs - 0.001) ends.add(i);
      if (live.at <= 0.001) starts.add(i);
    }
    for (final (i, live) in _live.indexed) {
      var p = route.at(live.at);
      for (final group in [ends, starts]) {
        final rank = group.indexOf(i);
        if (rank >= 0 && group.length > 1) {
          const spread = SummitMountain.owlSize * 0.82;
          p += Offset((rank - (group.length - 1) / 2) * spread, 0);
        }
      }
      spots.add(p);
    }
    // The waist of each climber, where the rope is tied.
    final waists = [
      for (final (i, live) in _live.indexed)
        live.hanging
            ? _hangPoint(spots[i], live)
            : spots[i] -
                  const Offset(0, SummitMountain.owlSize * (_feet - _waist)),
    ];
    final names = _stopNames;
    final stormY = _storm <= 0 ? route.height + 40 : route.yAt(_storm);

    return Stack(
      clipBehavior: Clip.none,
      children: [
        Positioned.fill(
          child: CustomPaint(
            painter: _PathPainter(
              route: route,
              reached: reached,
              rope: waists,
              anchors: [
                for (final (i, live) in _live.indexed)
                  live.hanging ? spots[i] - const Offset(0, 6) : null,
              ],
            ),
          ),
        ),
        for (var i = 0; i <= widget.legs; i++)
          if (!(i == widget.legs && ends.length > 1))
            _StopLabel(
              at: route.stop(i),
              label: i < names.length ? names[i] : '',
              summit: i == widget.legs,
              done: i <= reached,
              next: i == reached + 1,
              width: route.width,
            ),
        for (final (i, c) in widget.climbers.indexed)
          _owl(c, _live[i], spots[i]),
        Positioned.fill(
          child: IgnorePointer(
            child: CustomPaint(painter: _StormPainter(stormY, _clock)),
          ),
        ),
      ],
    );
  }

  Offset _hangPoint(Offset anchor, _Live live) =>
      anchor + Offset(math.sin(live.angle), math.cos(live.angle)) * live.rope;

  Widget _owl(SummitClimber c, _Live live, Offset spot) {
    const size = SummitMountain.owlSize;
    final hanging = live.hanging;
    // A hanging owl's waist sits at the rope's end and turns with it.
    final top = hanging
        ? _hangPoint(spot, live).dy - size * _waist
        : spot.dy - size * _feet;
    final left = hanging
        ? _hangPoint(spot, live).dx - size / 2
        : spot.dx - size / 2;
    Widget owl = OwlView(
      look: c.look,
      size: size,
      animate: !_reduced,
      climbing: live.climbing && !hanging && !live.falling,
      slipping: live.falling,
      hanging: hanging && !live.falling,
      victory: c.cheering && !hanging && !live.climbing,
      expression: c.expression,
    );
    if (live.facing < 0) {
      owl = Transform.flip(flipX: true, child: owl);
    }
    if (hanging) {
      owl = Transform.rotate(
        angle: -live.angle,
        alignment: const Alignment(0, _waist * 2 - 1),
        child: owl,
      );
    }
    return Positioned(
      left: left,
      top: top,
      width: size,
      height: size,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned.fill(child: owl),
          Positioned(
            left: 0,
            right: 0,
            top: -_tagOffset * 2,
            child: Center(child: _NameTag(c.name, you: c.isYou)),
          ),
          if (c.slipped)
            const Positioned(
              right: 0,
              top: _tagOffset * 2,
              child: _Badge(AppIcons.triangleAlert, AppColors.ember500),
            ),
        ],
      ),
    );
  }
}

class _NameTag extends StatelessWidget {
  const _NameTag(this.name, {required this.you});
  final String name;
  final bool you;

  @override
  Widget build(BuildContext context) => Container(
    padding: _labelPad,
    decoration: BoxDecoration(
      color: you ? AppColors.sage500 : AppColors.white,
      borderRadius: BorderRadius.circular(AppRadii.xl5),
      border: Border.all(color: you ? AppColors.sage500 : AppColors.grey300),
    ),
    child: Text(
      you ? 'You' : name,
      style: AppTypography.c3Bold.copyWith(
        color: you ? AppColors.onFill : AppColors.grey900,
      ),
    ),
  );
}

class _Badge extends StatelessWidget {
  const _Badge(this.icon, this.fill);
  final IconData icon;
  final Color fill;

  @override
  Widget build(BuildContext context) => Container(
    width: _badgeSize,
    height: _badgeSize,
    decoration: BoxDecoration(
      color: fill,
      shape: BoxShape.circle,
      border: Border.all(color: AppColors.onFill, width: 1.5),
    ),
    child: Icon(icon, size: _badgeIcon, color: AppColors.onFill),
  );
}

class _StopLabel extends StatelessWidget {
  const _StopLabel({
    required this.at,
    required this.label,
    required this.summit,
    required this.done,
    required this.next,
    required this.width,
  });

  final Offset at;
  final String label;
  final bool summit;
  final bool done;
  final bool next;
  final double width;

  @override
  Widget build(BuildContext context) {
    final fill = done
        ? AppColors.sprout500
        : next
        ? AppColors.sage500
        : AppColors.onFill;
    final ink = done || next ? AppColors.onFill : AppColors.grey600;
    final pill = Container(
      padding: _labelPad,
      decoration: BoxDecoration(
        color: fill,
        borderRadius: BorderRadius.circular(AppRadii.xl5),
        border: Border.all(color: done || next ? fill : AppColors.grey300),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (summit) ...[
            Icon(AppIcons.flagTriangleRight, size: 11, color: ink),
            const SizedBox(width: 2),
          ],
          Text(label, style: AppTypography.c3Bold.copyWith(color: ink)),
        ],
      ),
    );
    // The summit's label sits above its flag; the others on the open side,
    // away from where the path turns.
    if (summit) {
      return Positioned(
        left: 0,
        right: 0,
        top: at.dy - 64,
        child: Center(child: pill),
      );
    }
    final onLeft = at.dx < width / 2;
    return Positioned(
      left: onLeft ? null : at.dx + _labelGap,
      right: onLeft ? width - at.dx + _labelGap : null,
      top: at.dy + AppSpacing.xs,
      child: pill,
    );
  }
}

/// The mountain itself: sky, far ranges, rock, snow, trees, clouds and the
/// summit flag. It never changes while the route stays the same.
class _ScenePainter extends CustomPainter {
  _ScenePainter(this.route);
  final _Route route;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.clipRect(Offset.zero & size);
    final w = size.width;
    final base = route.baseY;
    final top = route.summitY;
    final span = base - top;
    double yOf(double f) => base - f * span;

    // Sky, deeper towards the top.
    canvas.drawRect(
      Offset.zero & size,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [AppColors.sky300, AppColors.sky100, AppColors.sky50],
          stops: [0, 0.35, 1],
        ).createShader(Offset.zero & size),
    );

    // Clouds drifting past the slopes.
    final cloud = Paint()..color = AppColors.onFill.withValues(alpha: 0.85);
    final rnd = math.Random(11);
    for (var y = top - 60; y < base - 100; y += 210 + rnd.nextDouble() * 80) {
      final x = rnd.nextDouble() * w;
      for (var k = 0; k < 3; k++) {
        canvas.drawOval(
          Rect.fromCenter(
            center: Offset(x + k * 22 - 22, y + (k == 1 ? -8 : 0)),
            width: 46 + (k == 1 ? 14 : 0),
            height: 26 + (k == 1 ? 8 : 0),
          ),
          cloud,
        );
      }
    }

    // Far ranges on both sides, fading into the sky.
    for (final (shade, rise, seed) in [
      (AppColors.sage100.withValues(alpha: 0.7), 0.55, 3),
      (AppColors.sage300.withValues(alpha: 0.45), 0.32, 5),
    ]) {
      final r = math.Random(seed);
      final path = Path()..moveTo(0, size.height);
      for (var x = 0.0; x <= w + 40; x += 40) {
        final f =
            rise * (0.5 + 0.5 * math.cos(x / w * math.pi * 2)) +
            r.nextDouble() * 0.06;
        path.lineTo(x, yOf(f));
      }
      path
        ..lineTo(w, size.height)
        ..close();
      canvas.drawPath(path, Paint()..color = shade);
    }

    // The mountain: a jagged outline from the foot to the peak.
    final r = math.Random(7);
    final left = <Offset>[];
    final right = <Offset>[];
    const steps = 40;
    for (var s = 0; s <= steps; s++) {
      final f = s / steps * 1.06;
      final hw = _Route.halfWidth(f) * w;
      final jag = s == steps ? 0 : (r.nextDouble() - 0.5) * 18;
      left.add(Offset(w / 2 - hw + jag, yOf(f)));
      right.add(Offset(w / 2 + hw + (r.nextDouble() - 0.5) * 18, yOf(f)));
    }
    final peak = Offset(w / 2, yOf(1.1));
    final body = Path()..moveTo(-20, size.height);
    for (final p in left) {
      body.lineTo(p.dx, p.dy);
    }
    body.lineTo(peak.dx, peak.dy);
    for (final p in right.reversed) {
      body.lineTo(p.dx, p.dy);
    }
    body
      ..lineTo(w + 20, size.height)
      ..close();
    canvas
      ..drawPath(body, Paint()..color = AppColors.grey300)
      ..drawPath(
        body,
        Paint()
          ..color = AppColors.grey500
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2
          ..strokeJoin = StrokeJoin.round,
      );

    // The shadow side, right of a ragged ridge line.
    final shade = Path()..moveTo(peak.dx, peak.dy);
    for (var s = steps; s >= 0; s--) {
      final f = s / steps;
      final ridge = w / 2 + (r.nextDouble() - 0.3) * 30 * (1 - f) + 6;
      shade.lineTo(ridge + w * 0.05 * (1 - f), yOf(f));
    }
    shade
      ..lineTo(w + 20, size.height)
      ..lineTo(w + 20, right.first.dy);
    for (final p in right) {
      shade.lineTo(p.dx, p.dy);
    }
    shade.close();
    canvas.drawPath(
      shade,
      Paint()..color = AppColors.grey400.withValues(alpha: 0.5),
    );

    // Rock bands and boulders.
    final band = Paint()
      ..color = AppColors.grey400.withValues(alpha: 0.6)
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round;
    for (var k = 0; k < 26; k++) {
      final f = r.nextDouble() * 0.85;
      final hw = _Route.halfWidth(f) * w;
      final x = w / 2 + (r.nextDouble() * 2 - 1) * hw * 0.9;
      final y = yOf(f);
      canvas.drawLine(Offset(x - 14, y), Offset(x + 10, y - 5), band);
    }

    // The snow cap above the last camp.
    final snow = Path();
    const cap = 0.8;
    snow.moveTo(peak.dx, peak.dy);
    final rs = math.Random(13);
    for (var s = steps; s >= 0; s--) {
      final f = s / steps * 1.06;
      if (f < cap) break;
      final hw = _Route.halfWidth(f) * w;
      snow.lineTo(w / 2 + hw, yOf(f));
    }
    final hwCap = _Route.halfWidth(cap) * w;
    for (var k = 0; k <= 8; k++) {
      final x = w / 2 + hwCap - k * hwCap / 4;
      final drip = k.isEven ? 0.0 : 14 + rs.nextDouble() * 14;
      snow.lineTo(x, yOf(cap) + drip);
    }
    for (var s = 0; s <= steps; s++) {
      final f = s / steps * 1.06;
      if (f < cap) continue;
      snow.lineTo(w / 2 - _Route.halfWidth(f) * w, yOf(f));
    }
    snow.close();
    canvas.drawPath(snow, Paint()..color = AppColors.onFill);

    // Camp ledges.
    final ledge = Paint()..color = AppColors.grey200;
    for (var i = 0; i <= route.legs; i++) {
      final c = route.stop(i);
      canvas.drawOval(
        Rect.fromCenter(center: c + const Offset(0, 4), width: 70, height: 16),
        ledge,
      );
    }

    // Pines along the foot.
    final r2 = math.Random(17);
    for (var x = -10.0; x < w + 20; x += 18 + r2.nextDouble() * 10) {
      final h = 26 + r2.nextDouble() * 22;
      final y = base + 40 + r2.nextDouble() * 50;
      final tree = Path()
        ..moveTo(x, y - h)
        ..lineTo(x + h * 0.36, y)
        ..lineTo(x - h * 0.36, y)
        ..close();
      canvas.drawPath(
        tree,
        Paint()
          ..color = r2.nextBool() ? AppColors.sprout700 : AppColors.sprout500,
      );
    }
    // The meadow at the bottom.
    canvas.drawRect(
      Rect.fromLTRB(0, base + 70, w, size.height),
      Paint()..color = AppColors.sprout300,
    );

    // The summit flag.
    final s = route.stop(route.legs);
    final pole = Paint()
      ..color = AppColors.grey600
      ..strokeWidth = 2.5
      ..strokeCap = StrokeCap.round;
    canvas
      ..drawLine(s, s - const Offset(0, 44), pole)
      ..drawPath(
        Path()
          ..moveTo(s.dx + 1, s.dy - 44)
          ..lineTo(s.dx + 26, s.dy - 36)
          ..lineTo(s.dx + 1, s.dy - 28)
          ..close(),
        Paint()..color = AppColors.ember500,
      );
  }

  @override
  bool shouldRepaint(_ScenePainter old) =>
      old.route.width != route.width || old.route.legs != route.legs;
}

/// The route (walked part solid, the rest dashed), its stops and the rope.
class _PathPainter extends CustomPainter {
  _PathPainter({
    required this.route,
    required this.reached,
    required this.rope,
    required this.anchors,
  });

  final _Route route;
  final int reached;

  /// The rope's tie points, leader first.
  final List<Offset> rope;

  /// Where each hanging climber's rope goes over the edge (null for one on
  /// the path).
  final List<Offset?> anchors;

  @override
  void paint(Canvas canvas, Size size) {
    final walked = Paint()
      ..color = AppColors.sprout500
      ..strokeWidth = _routeWidth
      ..strokeCap = StrokeCap.round;
    final ahead = Paint()
      ..color = AppColors.onFill
      ..strokeWidth = _routeWidth
      ..strokeCap = StrokeCap.round;
    final nodes = route.nodes;
    for (var k = 0; k < nodes.length - 1; k++) {
      final a = nodes[k];
      final b = nodes[k + 1];
      if (k < reached * 3) {
        canvas.drawLine(a, b, walked);
      } else {
        final n = ((b - a).distance / 9).floor();
        for (var d = 0; d < n; d += 2) {
          canvas.drawLine(
            Offset.lerp(a, b, d / n)!,
            Offset.lerp(a, b, math.min(1, (d + 1) / n))!,
            ahead,
          );
        }
      }
    }
    for (var i = 0; i <= route.legs; i++) {
      final c = route.stop(i);
      canvas
        ..drawCircle(c, _dotOuter, Paint()..color = AppColors.onFill)
        ..drawCircle(
          c,
          _dotInner,
          Paint()
            ..color = i <= reached
                ? AppColors.sprout500
                : i == reached + 1
                ? AppColors.sage500
                : AppColors.grey400,
        );
    }

    final line = Paint()
      ..color = AppColors.talon700
      ..strokeWidth = _ropeWidth
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;
    // Between climbers on the path the rope sags; to a hanging one it runs
    // over the edge and straight down, taut.
    for (var i = 0; i < rope.length - 1; i++) {
      final a = anchors[i] ?? rope[i];
      final b = anchors[i + 1] ?? rope[i + 1];
      final taut = anchors[i] != null || anchors[i + 1] != null;
      final mid = Offset.lerp(a, b, 0.5)! + Offset(0, taut ? 0 : 10);
      canvas.drawPath(
        Path()
          ..moveTo(a.dx, a.dy)
          ..quadraticBezierTo(mid.dx, mid.dy, b.dx, b.dy),
        line,
      );
    }
    for (final (i, anchor) in anchors.indexed) {
      if (anchor != null) canvas.drawLine(anchor, rope[i], line);
    }
  }

  @override
  bool shouldRepaint(_PathPainter old) => true;
}

/// The storm: dark cloud rolling up from below, its top at [top].
class _StormPainter extends CustomPainter {
  _StormPainter(this.top, this.clock);
  final double top;
  final double clock;

  @override
  void paint(Canvas canvas, Size size) {
    if (top >= size.height) return;
    canvas.clipRect(Offset.zero & size);
    final rect = Rect.fromLTRB(0, top - 20, size.width, size.height);
    canvas.drawRect(
      rect,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            AppColors.grey600.withValues(alpha: 0),
            AppColors.grey600.withValues(alpha: 0.7),
            AppColors.grey900.withValues(alpha: 0.85),
          ],
          stops: const [0, 0.08, 1],
        ).createShader(rect),
    );
    final cloud = Paint()..color = AppColors.grey500.withValues(alpha: 0.9);
    final drift = (clock * 8) % 36;
    for (var x = -40.0 + drift; x < size.width + 40; x += 36) {
      canvas
        ..drawCircle(Offset(x, top + 6), 20, cloud)
        ..drawCircle(Offset(x + 18, top + 14), 15, cloud);
    }
  }

  @override
  bool shouldRepaint(_StormPainter old) => old.top != top || old.clock != clock;
}
