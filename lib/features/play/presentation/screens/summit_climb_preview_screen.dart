import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/assets/app_icons.dart';
import '../../../../core/router/routes.dart';
import '../../../../core/theme/app_semantic_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/buttons/app_button.dart';
import '../../../../core/widgets/navigation/app_navbar_top.dart';
import '../../../../data/models/mascot.dart';
import '../widgets/boss_fight_art.dart';
import '../widgets/summit_mountain.dart';

/// Debug only: the Summit Climb's mountain (D-49) with buttons that play
/// its moments (a right answer, a slip and the pull-up, the storm, a camp,
/// the summit), to tune the animation before the game is built.
class SummitClimbPreviewScreen extends StatefulWidget {
  const SummitClimbPreviewScreen({super.key});

  static const title = 'Summit Climb';

  /// A right answer climbs one switchback, a third of a leg.
  static const step = 1 / 3;

  /// The rope's spacing between two climbers, in legs.
  static const gap = 0.1;

  @override
  State<SummitClimbPreviewScreen> createState() =>
      _SummitClimbPreviewScreenState();
}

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

/// How long the team looks pleased after a rescue or a camp.
const _cheerTime = Duration(milliseconds: 1600);

class _SummitClimbPreviewScreenState extends State<SummitClimbPreviewScreen> {
  static const _legs = SummitMountain.defaultLegs;
  static const _start = 0.45;

  /// The storm stays this far below the leader, under the last climber.
  static const _stormGap = 0.4;

  double _team = _start;
  double _storm = 0;
  bool _junSlipped = false;
  bool _cheer = false;
  bool _summit = false;
  Timer? _calm;

  @override
  void dispose() {
    _calm?.cancel();
    super.dispose();
  }

  void _back() {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(Routes.play);
    }
  }

  void _cheerFor() {
    _calm?.cancel();
    _cheer = true;
    _calm = Timer(_cheerTime, () {
      if (mounted) setState(() => _cheer = false);
    });
  }

  void _climb(double to) => setState(() {
    _team = math.min(_legs.toDouble(), to);
    _summit = _team >= _legs;
    if (_summit || _team == _team.roundToDouble()) _cheerFor();
  });

  void _slip() => setState(() {
    _calm?.cancel();
    _cheer = false;
    _junSlipped = true;
  });

  void _pullUp() => setState(() {
    _junSlipped = false;
    _cheerFor();
  });

  void _reset() => setState(() {
    _calm?.cancel();
    _team = _start;
    _storm = 0;
    _junSlipped = false;
    _cheer = false;
    _summit = false;
  });

  OwlExpression _face(bool slipped) {
    if (slipped) return OwlExpression.scared;
    if (_junSlipped) return OwlExpression.worried;
    if (_cheer || _summit) return OwlExpression.happy;
    return OwlExpression.focused;
  }

  @override
  Widget build(BuildContext context) {
    final climbers = [
      for (final (i, (name, look, you)) in const [
        ('Mika', _mika, false),
        ('You', _you, true),
        ('Jun', _jun, false),
      ].indexed)
        SummitClimber(
          name: name,
          look: look,
          isYou: you,
          at: _summit
              ? _legs.toDouble()
              : math.max(0, _team - i * SummitClimbPreviewScreen.gap),
          slipped: name == 'Jun' && _junSlipped,
          expression: _face(name == 'Jun' && _junSlipped),
          cheering: _summit,
        ),
    ];
    final ready = !_junSlipped && !_summit;
    return Scaffold(
      backgroundColor: context.colors.surfaceWhite,
      body: SafeArea(
        child: Column(
          children: [
            AppNavbarTop(
              title: SummitClimbPreviewScreen.title,
              subtitle: 'Animation preview',
              onBack: _back,
            ),
            Expanded(
              child: SummitMountain(climbers: climbers, storm: _storm),
            ),
            Padding(
              padding: const EdgeInsets.all(AppSpacing.md),
              child: Wrap(
                spacing: AppSpacing.xs,
                runSpacing: AppSpacing.xs,
                alignment: WrapAlignment.center,
                children: [
                  AppButton(
                    label: 'Right answer',
                    size: AppButtonSize.small,
                    leadingIcon: AppIcons.mountainSnow,
                    onPressed: ready
                        ? () => _climb(_team + SummitClimbPreviewScreen.step)
                        : null,
                  ),
                  AppButton(
                    label: 'Jun slips',
                    size: AppButtonSize.small,
                    style: AppButtonStyle.outline,
                    leadingIcon: AppIcons.triangleAlert,
                    onPressed: ready ? _slip : null,
                  ),
                  AppButton(
                    label: 'Pull Jun up',
                    size: AppButtonSize.small,
                    style: AppButtonStyle.outline,
                    leadingIcon: AppIcons.handHelping,
                    onPressed: _junSlipped ? _pullUp : null,
                  ),
                  AppButton(
                    label: 'Storm closer',
                    size: AppButtonSize.small,
                    style: AppButtonStyle.outline,
                    leadingIcon: AppIcons.cloudLightning,
                    onPressed: _storm < _team - _stormGap
                        ? () => setState(
                            () => _storm = math.min(
                              _team - _stormGap,
                              _storm + 0.5,
                            ),
                          )
                        : null,
                  ),
                  AppButton(
                    label: 'Reach camp',
                    size: AppButtonSize.small,
                    style: AppButtonStyle.outline,
                    leadingIcon: AppIcons.tent,
                    onPressed: ready
                        ? () => _climb((_team + 0.01).ceilToDouble())
                        : null,
                  ),
                  AppButton(
                    label: 'Summit',
                    size: AppButtonSize.small,
                    style: AppButtonStyle.outline,
                    leadingIcon: AppIcons.flagTriangleRight,
                    onPressed: ready ? () => _climb(_legs.toDouble()) : null,
                  ),
                  AppButton(
                    label: 'Reset',
                    size: AppButtonSize.small,
                    style: AppButtonStyle.clear,
                    onPressed: _reset,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
