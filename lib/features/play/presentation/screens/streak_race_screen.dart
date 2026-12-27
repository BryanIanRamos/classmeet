import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/assets/app_icons.dart';
import '../../../../core/format/count_noun.dart';
import '../../../../core/router/routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radii.dart';
import '../../../../core/theme/app_semantic_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/buttons/app_button.dart';
import '../../../../core/widgets/display/section_header.dart';
import '../../../../core/widgets/feedback/app_alert.dart';
import '../../../../core/widgets/feedback/app_loader.dart';
import '../../../../core/widgets/feedback/empty_state.dart';
import '../../../../core/widgets/feedback/error_state.dart';
import '../../../planner/presentation/widgets/plan_row.dart';
import '../../application/missed_answer.dart';
import '../../application/streak_race_controller.dart';
import '../../application/streak_run_controller.dart';
import '../widgets/game_sound_hooks.dart';
import '../widgets/leave_game_sheet.dart';
import '../widgets/streak_run_parts.dart';
import '../widgets/streak_sounds.dart';
import 'streak_run_screen.dart';

/// A Streak Run race (D-37, `/play/streak-race/:code`; no Figma frame,
/// built from PP6 and PP7, INC-109), from a race room once its host
/// starts.
///
/// The race: a strip with everyone's name, score and lives (and, on the
/// question, who has answered; right or wrong once it closes), then the
/// user's run as in PP6 without power-ups, and "Waiting for Ara" while
/// others still answer. The question closes once everyone has answered or
/// the clock ran out, shows the answer for a moment and the next comes. A
/// user out of lives watches the others to the end.
///
/// The results: "You won the race!" (or the user's place), the standings,
/// the user's score, best combo and XP turned into study points, the
/// missed questions, "Play again" (back to the room) and "Review missed".
/// Leaving during the race asks first.
class StreakRaceScreen extends ConsumerStatefulWidget {
  const StreakRaceScreen({super.key, required this.code});

  final String code;

  static const title = 'Streak Run race';
  static const closeLabel = 'Leave race';
  static const leaveTitle = 'Leave the race?';
  static const leaveBody =
      "You'll be out of the race and won't get XP or study points for it.";
  static const watchingTitle = 'Out of lives';
  static const watchingBody =
      "You're watching the race. It ends when everyone is out of lives or "
      'the questions run out.';
  static const standingsTitle = 'Standings';
  static const answeringLabel = 'Answering…';
  static const answeredLabel = 'Answered';
  static const rightLabel = 'Right';
  static const wrongLabel = 'Wrong';
  static const timedOutLabel = 'No answer';
  static const outLabel = 'Out';
  static const leftLabel = 'Left';
  static const playAgainLabel = 'Play again';

  /// How long a closed question shows its answers before the next.
  static const revealDelay = Duration(milliseconds: 1200);

  /// A racer's card in the strip.
  static const racerWidth = 112.0;
  static const racerLifeSize = 8.0;

  static Key racerKeyOf(String id) => ValueKey('streak-racer-$id');
  static Key standingKeyOf(String id) => ValueKey('streak-standing-$id');

  /// "9 seconds left · 7 of 20".
  static String clockLineOf(StreakRaceState race) =>
      '${countNoun(race.secondsLeft, 'second')} left · '
      '${race.index + 1} of ${race.questions.length}';

  /// "Waiting for Ara", "Waiting for Ara and Joshua", "Waiting for 3
  /// players".
  static String waitingOf(List<StreakRacer> racers) {
    final names = [for (final r in racers) r.name.split(' ').first];
    return switch (names.length) {
      1 => 'Waiting for ${names.single}',
      2 => 'Waiting for ${names.first} and ${names.last}',
      _ => 'Waiting for ${countNoun(names.length, 'player')}',
    };
  }

  /// "1st", "2nd", "3rd", "4th".
  static String ordinalOf(int n) {
    final teen = n % 100 >= 11 && n % 100 <= 13;
    final suffix = teen
        ? 'th'
        : switch (n % 10) {
            1 => 'st',
            2 => 'nd',
            3 => 'rd',
            _ => 'th',
          };
    return '$n$suffix';
  }

  /// "You won the race!" or "You came 2nd".
  static String resultTitleOf(StreakRaceState race) {
    final place = race.placeOf(race.me);
    return place == 1 ? 'You won the race!' : 'You came ${ordinalOf(place)}';
  }

  /// "350 pts · best combo x4", or "Left the race".
  static String standingLineOf(StreakRacer racer) => racer.left
      ? 'Left the race'
      : '${StreakRunScreen.grouped(racer.score)} pts · '
            'best combo x${racer.bestCombo}';

  /// What the strip says about [racer] on the question.
  static String statusOf(StreakRaceState race, StreakRacer racer) {
    if (racer.left) return leftLabel;
    final mark = race.marks[racer.id];
    if (mark == null) return outLabel;
    if (mark == RaceMark.pending) return answeringLabel;
    if (!race.questionDone) return answeredLabel;
    return switch (mark) {
      RaceMark.right => rightLabel,
      RaceMark.wrong => wrongLabel,
      RaceMark.timedOut || RaceMark.pending => timedOutLabel,
    };
  }

  /// "35 XP converted to 3 study points".
  static String convertedOf(StreakRaceState race) =>
      '${race.xp} XP converted to '
      '${countNoun(race.studyPoints, 'study point')}';

  @override
  ConsumerState<StreakRaceScreen> createState() => _StreakRaceScreenState();
}

class _StreakRaceScreenState extends ConsumerState<StreakRaceScreen>
    with GameSoundHooks {
  Timer? _clock;
  Timer? _advance;

  StreakRaceController get _controller =>
      ref.read(streakRaceControllerProvider(widget.code).notifier);

  @override
  void initState() {
    super.initState();
    loadSounds(StreakSounds.all);
    if (ref.read(streakRunClockProvider)) {
      _clock = Timer.periodic(const Duration(seconds: 1), (_) {
        _controller.tick();
      });
    }
  }

  @override
  void dispose() {
    _clock?.cancel();
    _advance?.cancel();
    super.dispose();
  }

  void _close() {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(Routes.play);
    }
  }

  bool _asksToLeave(StreakRaceState? race) =>
      race != null && !race.finished && race.questions.isNotEmpty;

  Future<void> _leave() async {
    final race = ref.read(streakRaceControllerProvider(widget.code)).value;
    if (_asksToLeave(race)) {
      final leave = await showLeaveGameSheet(
        context,
        title: StreakRaceScreen.leaveTitle,
        body: StreakRaceScreen.leaveBody,
      );
      if (!leave || !mounted) return;
      await _controller.leave();
      if (!mounted) return;
    }
    _close();
  }

  /// Back to the room with everyone (it says so when it closed meanwhile).
  Future<void> _playAgain() async {
    await _controller.playAgain();
    if (!mounted) return;
    context.pushReplacement(Routes.rushRoom(widget.code));
  }

  void _showMissed(MissedQuestion miss) => showStreakMissedSheet(context, miss);

  @override
  Widget build(BuildContext context) {
    final provider = streakRaceControllerProvider(widget.code);
    keepSounds();
    ref.listen(provider, (before, after) {
      final was = before?.value;
      final now = after.value;
      playCues(StreakSounds.raceCues(was, now));
      if (now == null || now.finished || now.questions.isEmpty) return;
      final closed =
          now.questionDone &&
          (was == null || !was.questionDone || was.index != now.index);
      if (closed) {
        _advance?.cancel();
        _advance = Timer(StreakRaceScreen.revealDelay, () {
          unawaited(_controller.next());
        });
      }
    });
    final view = ref.watch(provider);
    final race = view.value;
    final colors = context.colors;

    final Widget body;
    if (race != null && race.questions.isEmpty) {
      body = const Center(
        child: SingleChildScrollView(
          padding: EdgeInsets.all(AppSpacing.lg),
          child: EmptyState(
            title: StreakRunScreen.noQuestionsTitle,
            message: StreakRunScreen.noQuestionsMessage,
          ),
        ),
      );
    } else if (race != null && race.finished) {
      body = _Results(
        race: race,
        onMissed: _showMissed,
        onPlayAgain: () => unawaited(_playAgain()),
        onReview: () => context.push(Routes.mistakeBank),
      );
    } else if (race != null) {
      body = _Race(race: race, onAnswer: _controller.answer);
    } else if (view.hasError && !view.isLoading) {
      body = Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: ErrorState(onRetry: () => ref.invalidate(provider)),
        ),
      );
    } else {
      body = const Center(child: AppLoader());
    }

    return PopScope(
      canPop: !_asksToLeave(race),
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) unawaited(_leave());
      },
      child: Scaffold(
        backgroundColor: colors.surfaceWhite,
        body: SafeArea(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xs),
                child: Row(
                  children: [
                    IconButton(
                      onPressed: () => unawaited(_leave()),
                      tooltip: StreakRaceScreen.closeLabel,
                      icon: Icon(AppIcons.x, color: colors.textSecondary),
                    ),
                    Expanded(
                      child: Semantics(
                        header: true,
                        child: Text(
                          StreakRaceScreen.title,
                          textAlign: TextAlign.center,
                          style: AppTypography.s1.copyWith(
                            color: colors.textPrimary,
                          ),
                        ),
                      ),
                    ),
                    // Balances the close button, so the title stays centred.
                    const SizedBox(width: kMinInteractiveDimension),
                  ],
                ),
              ),
              Expanded(child: body),
            ],
          ),
        ),
      ),
    );
  }
}

/// The race on a question.
class _Race extends StatelessWidget {
  const _Race({required this.race, required this.onAnswer});

  final StreakRaceState race;
  final ValueChanged<int> onAnswer;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final q = race.question;
    final me = race.me;
    final waiting = race.waitingFor;
    final mine = race.myMark;
    return ListView(
      padding: const EdgeInsets.only(bottom: AppSpacing.md),
      children: [
        _Strip(race: race),
        const SizedBox(height: AppSpacing.md),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (race.watching) ...[
                const AppAlert(
                  title: StreakRaceScreen.watchingTitle,
                  message: StreakRaceScreen.watchingBody,
                  tone: AppAlertTone.info,
                ),
                const SizedBox(height: AppSpacing.md),
              ] else
                Padding(
                  padding: const EdgeInsets.only(bottom: AppSpacing.md),
                  child: Row(
                    children: [
                      StreakLives(lives: me.lives),
                      Expanded(
                        child: Center(
                          child: me.combo >= 2
                              ? StreakComboBadge(combo: me.combo)
                              : const SizedBox.shrink(),
                        ),
                      ),
                      Text(
                        '${StreakRunScreen.grouped(me.score)} pts',
                        style: AppTypography.s2.copyWith(
                          color: colors.textPrimary,
                        ),
                      ),
                    ],
                  ),
                ),
              StreakClockBar(
                secondsLeft: race.secondsLeft,
                label: StreakRaceScreen.clockLineOf(race),
              ),
              const SizedBox(height: AppSpacing.md),
              ExcludeSemantics(
                child: Text(
                  StreakRaceScreen.clockLineOf(race),
                  style: AppTypography.b3.copyWith(color: colors.textSecondary),
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              StreakQuestionCard(prompt: q.prompt, question: q),
              const SizedBox(height: AppSpacing.md),
              StreakAnswerGrid(
                options: q.options,
                stateOf: (i) {
                  // The user's own answer shows at once; the right one,
                  // for a user watching, once the question closes.
                  final answered = mine != null && mine != RaceMark.pending;
                  if (!answered && !race.questionDone) {
                    return StreakAnswerState.idle;
                  }
                  if (i == q.correctIndex) return StreakAnswerState.correct;
                  if (i == race.picked) return StreakAnswerState.wrong;
                  return StreakAnswerState.idle;
                },
                onAnswer: mine == RaceMark.pending ? onAnswer : null,
              ),
              if (mine != null &&
                  mine != RaceMark.pending &&
                  waiting.isNotEmpty) ...[
                const SizedBox(height: AppSpacing.md),
                Text(
                  StreakRaceScreen.waitingOf(waiting),
                  textAlign: TextAlign.center,
                  style: AppTypography.b3.copyWith(color: colors.textSecondary),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

/// Everyone in the race, side by side; scrolls sideways past the screen.
class _Strip extends StatelessWidget {
  const _Strip({required this.race});

  final StreakRaceState race;

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    scrollDirection: Axis.horizontal,
    padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final racer in race.racers) ...[
          if (racer != race.racers.first) const SizedBox(width: AppSpacing.xs),
          _RacerCard(race: race, racer: racer),
        ],
      ],
    ),
  );
}

/// A racer's name, score, lives and how they did on the question.
class _RacerCard extends StatelessWidget {
  const _RacerCard({required this.race, required this.racer});

  final StreakRaceState race;
  final StreakRacer racer;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final status = StreakRaceScreen.statusOf(race, racer);
    final statusColor = switch (status) {
      StreakRaceScreen.rightLabel => AppColors.sprout500,
      StreakRaceScreen.wrongLabel ||
      StreakRaceScreen.timedOutLabel => AppColors.ember500,
      _ => colors.textSecondary,
    };
    final out = racer.isOut;
    return Semantics(
      key: StreakRaceScreen.racerKeyOf(racer.id),
      label:
          '${racer.name}, ${countNoun(racer.score, 'point')}, '
          '${countNoun(racer.lives, 'life', 'lives')} left, $status',
      excludeSemantics: true,
      child: Container(
        width: StreakRaceScreen.racerWidth,
        padding: const EdgeInsets.all(AppSpacing.xs),
        decoration: BoxDecoration(
          color: out ? AppColors.grey50 : AppColors.white,
          borderRadius: BorderRadius.circular(AppRadii.sm),
          border: Border.all(
            color: racer.isMe ? AppColors.sage500 : AppColors.grey300,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              racer.isMe ? racer.name : racer.name.split(' ').first,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTypography.c1.copyWith(
                color: out ? colors.textDisabled : colors.textPrimary,
                fontWeight: FontWeight.w600,
              ),
            ),
            Text(
              StreakRunScreen.grouped(racer.score),
              maxLines: 1,
              style: AppTypography.b4.copyWith(
                color: out ? colors.textDisabled : colors.textPrimary,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: AppSpacing.xxs),
            StreakLives(
              lives: racer.lives,
              size: StreakRaceScreen.racerLifeSize,
            ),
            const SizedBox(height: AppSpacing.xxs),
            Text(
              status,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTypography.c1.copyWith(color: statusColor),
            ),
          ],
        ),
      ),
    );
  }
}

/// The results: the standings, then the user's run (PP7).
class _Results extends StatelessWidget {
  const _Results({
    required this.race,
    required this.onMissed,
    required this.onPlayAgain,
    required this.onReview,
  });

  final StreakRaceState race;
  final ValueChanged<MissedQuestion> onMissed;
  final VoidCallback onPlayAgain;
  final VoidCallback onReview;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final me = race.me;
    final missed = race.missed;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          child: ListView(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
            children: [
              Semantics(
                header: true,
                child: Text(
                  StreakRaceScreen.resultTitleOf(race),
                  textAlign: TextAlign.center,
                  style: AppTypography.h5.copyWith(color: colors.textPrimary),
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              const SectionHeader(title: StreakRaceScreen.standingsTitle),
              const SizedBox(height: AppSpacing.xs),
              for (final racer in race.standings)
                _Standing(race: race, racer: racer),
              const SizedBox(height: AppSpacing.md),
              Row(
                children: [
                  Expanded(
                    child: StreakTile(
                      value: StreakRunScreen.grouped(me.score),
                      label: StreakRunScreen.scoreLabel,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: StreakTile(
                      value: 'x${me.bestCombo}',
                      label: StreakRunScreen.comboLabel,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: StreakTile(
                      value: '+${race.xp}',
                      label: StreakRunScreen.xpLabel,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.md),
              if (race.saveFailed)
                const AppAlert(
                  title: StreakRunScreen.saveFailed,
                  tone: AppAlertTone.error,
                )
              else
                Container(
                  padding: const EdgeInsets.all(AppSpacing.md),
                  decoration: BoxDecoration(
                    color: AppColors.talon50,
                    borderRadius: BorderRadius.circular(AppRadii.md),
                    border: Border.all(color: AppColors.grey300),
                  ),
                  child: Text(
                    StreakRaceScreen.convertedOf(race),
                    style: AppTypography.b4.copyWith(
                      color: colors.textPrimary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              const SizedBox(height: AppSpacing.md),
              SectionHeader(title: 'Missed (${missed.length})'),
              const SizedBox(height: AppSpacing.xs),
              if (missed.isEmpty)
                Text(
                  StreakRunScreen.noMissed,
                  style: AppTypography.b3.copyWith(color: colors.textSecondary),
                ),
              for (final miss in missed)
                PlanRow(
                  icon: AppIcons.bookOpen,
                  title: StreakRunScreen.missedTitleOf(miss.question),
                  subtitle: StreakRunScreen.missedLine,
                  onTap: () => onMissed(miss),
                ),
              const SizedBox(height: AppSpacing.md),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.lg,
            AppSpacing.xs,
            AppSpacing.lg,
            AppSpacing.md,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              AppButton(
                label: StreakRaceScreen.playAgainLabel,
                expand: true,
                onPressed: onPlayAgain,
              ),
              if (missed.isNotEmpty) ...[
                const SizedBox(height: AppSpacing.sm),
                AppButton(
                  label: StreakRunScreen.reviewLabel,
                  style: AppButtonStyle.outline,
                  expand: true,
                  onPressed: onReview,
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

/// A standings row: the place, the name, the score and best combo.
class _Standing extends StatelessWidget {
  const _Standing({required this.race, required this.racer});

  final StreakRaceState race;
  final StreakRacer racer;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Padding(
      key: StreakRaceScreen.standingKeyOf(racer.id),
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
      child: Row(
        children: [
          SizedBox(
            width: kMinInteractiveDimension,
            child: Text(
              StreakRaceScreen.ordinalOf(race.placeOf(racer)),
              style: AppTypography.s2.copyWith(
                color: racer.isMe ? AppColors.sage500 : colors.textPrimary,
              ),
            ),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  racer.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.b2.copyWith(
                    color: colors.textPrimary,
                    fontWeight: racer.isMe ? FontWeight.w700 : null,
                  ),
                ),
                Text(
                  StreakRaceScreen.standingLineOf(racer),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.c1.copyWith(color: colors.textSecondary),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
