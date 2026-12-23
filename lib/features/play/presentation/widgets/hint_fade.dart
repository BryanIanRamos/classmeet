import 'package:flutter/widgets.dart';

import '../../../../core/theme/app_motion.dart';

/// An answer option a Hint can take away. When [gone] turns on, the option
/// fades and shrinks a little, then its space folds shut, so the player sees
/// which answers left. With reduced motion it goes at once. An option that is
/// already gone when first built never shows.
///
/// Put the gap above the option inside [child] so it folds with it.
class HintFade extends StatefulWidget {
  const HintFade({super.key, required this.gone, required this.child});

  final bool gone;
  final Widget child;

  /// The fade, then the fold; they overlap a little.
  static const time = Duration(milliseconds: 650);

  /// The share of [time] the fade takes, and where the fold starts.
  static const fadeEnd = 0.6;
  static const foldStart = 0.45;

  /// How small the option gets as it fades.
  static const endScale = 0.94;

  @override
  State<HintFade> createState() => _HintFadeState();
}

class _HintFadeState extends State<HintFade>
    with SingleTickerProviderStateMixin {
  late final AnimationController _out = AnimationController(
    vsync: this,
    duration: HintFade.time,
    value: widget.gone ? 1 : 0,
  );
  late final Animation<double> _fade = CurvedAnimation(
    parent: _out,
    curve: const Interval(0, HintFade.fadeEnd, curve: Curves.easeOut),
  );
  late final Animation<double> _fold = CurvedAnimation(
    parent: _out,
    curve: const Interval(HintFade.foldStart, 1, curve: Curves.easeInOut),
  );

  @override
  void didUpdateWidget(HintFade oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.gone == oldWidget.gone) return;
    if (!widget.gone) {
      // A new question: it is back.
      _out.value = 0;
    } else if (AppMotion.of(context, HintFade.time) == Duration.zero) {
      _out.value = 1;
    } else {
      _out.forward();
    }
  }

  @override
  void dispose() {
    _out.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _out,
      builder: (context, child) {
        if (_out.value >= 1) return const SizedBox.shrink();
        if (_out.value <= 0) return child!;
        return IgnorePointer(
          child: ExcludeSemantics(
            child: ClipRect(
              child: Align(
                alignment: Alignment.topCenter,
                heightFactor: 1 - _fold.value,
                child: Opacity(
                  opacity: 1 - _fade.value,
                  child: Transform.scale(
                    scale: 1 - (1 - HintFade.endScale) * _fade.value,
                    child: child,
                  ),
                ),
              ),
            ),
          ),
        );
      },
      child: widget.child,
    );
  }
}
