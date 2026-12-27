import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/assets/app_icons.dart';
import '../../../../core/assets/app_sounds.dart';
import '../../../../core/format/count_noun.dart';
import '../../../../core/router/routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_semantic_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/buttons/app_button.dart';
import '../../../../core/widgets/display/section_header.dart';
import '../../../../core/widgets/feedback/app_alert.dart';
import '../../../../core/widgets/feedback/app_loader.dart';
import '../../../../core/widgets/feedback/empty_state.dart';
import '../../../../core/widgets/feedback/error_state.dart';
import '../../../../core/widgets/selection/app_answer_option.dart';
import '../../../../data/models/mascot.dart';
import '../../../planner/presentation/widgets/plan_row.dart';
import '../../../profile/application/mascot_providers.dart';
import '../../../profile/presentation/widgets/owl_view.dart';
import '../../application/game_guides.dart';
import '../../application/missed_answer.dart';
import '../../application/play_intro_controller.dart';
import '../../application/power_cards.dart';
import '../../application/summit_climb_controller.dart';
import '../widgets/boss_fight_art.dart';
import '../widgets/game_sound_hooks.dart';
import '../widgets/leave_game_sheet.dart';
import '../widgets/play_intro_layer.dart';
import '../widgets/power_card.dart';
import '../widgets/question_code.dart';
import '../widgets/streak_run_parts.dart';
import '../widgets/summit_climb_parts.dart';
import '../widgets/summit_climb_sounds.dart';
import '../widgets/summit_mountain.dart';

/// Summit Climb (D-49, `/play/summit-climb/:quizId`): the co-op mountain
/// quiz, from the quiz setup in the Summit Climb mode.
///
/// You and two computer classmates (Mika and Jun) share one rope. The top
/// of the page is the tall mountain, seen through a window that follows the
/// team, with the storm's pill and a bar for where the view is on the
/// whole mountain; under it, the team strip and the rope meter. Then the
/// question: a right answer climbs a switchback, a wrong one is a slip and
/// the next question a quick pull. Once a leg the team can be asked, and
/// once a leg a rope clue shares out pieces that rule wrong answers out. At
/// each camp the team votes for one piece of gear. The climb ends on the
/// summit, when the rope snaps or when the storm catches the team; the
/// results list the team, the study points and the missed questions.
///
/// The close button or Back asks "Leave the climb?" first; the ? opens the
/// guide (shown by itself the first time).
class SummitClimbScreen extends ConsumerStatefulWidget {
  const SummitClimbScreen({super.key, required this.quizId}) : code = null;

  /// The climb of room [code], with its people (D-52).
  const SummitClimbScreen.room({super.key, required String this.code})
    : quizId = '';

  final String quizId;

  /// The room the climb is played in; null with computer classmates.
  final String? code;

  static const title = 'Summit Climb';
  static const closeLabel = 'Leave climb';
  static const guideLabel = 'How to play';
  static const leaveTitle = 'Leave the climb?';
  static const leaveBody =
      "The team turns back, and you won't get study points for this climb.";
  static const leaveRoomBody =
      'A computer classmate climbs your place for the others, and you '
      "won't get study points for this climb.";
  static const leaveLabel = 'Leave';
  static const askLabel = 'Ask the team';
  static const climbOnLabel = 'Climb on';
  static const voteLabel = 'Vote';
  static const climbAgainLabel = 'Climb again';
  static const reviewLabel = 'Review missed';
  static const backLabel = 'Back to Play';
  static const summitTitle = 'The team made the summit!';
  static const snappedTitle = 'The rope snapped';
  static const stormedTitle = 'The storm caught the team';
  static const teamTitle = 'The rope team';
  static const missedLine = 'Tap to see the explanation';
  static const noMissed = 'You missed nothing. Clean climb!';
  static const saveFailed =
      "Couldn't save this climb. Your points weren't added.";
  static const clueTitle = 'Rope clue: everyone holds a piece';
  static const clueBody = 'Each piece rules out a wrong answer.';
  static const gearKicker = 'Team gear';
  static const noQuestionsTitle = 'No questions to climb with';
  static const noQuestionsMessage =
      'This quiz has no questions yet. Pick another quiz.';

  /// How long an answer shows before the climb moves on.
  static const feedbackDelay = Duration(milliseconds: 900);

  /// How long the team looks pleased after a rescue.
  static const cheerTime = Duration(milliseconds: 1600);

  /// The rope's spacing on the mountain, in legs.
  static const ropeGap = 0.1;

  static const _you = SummitClimbState.you;

  /// Base, Camp 1, … Summit.
  static String stopOf(int i) => i <= 0
      ? 'Base'
      : i >= SummitClimbRules.legs
      ? 'Summit'
      : 'Camp $i';

  /// The line under the title: the leg, the camp or the end.
  static String subtitleOf(SummitClimbState s) {
    const legs = SummitClimbRules.legs;
    if (s.won) return stopOf(legs);
    if (s.finished) return 'Reached ${stopOf(s.leg)}';
    if (s.phase == SummitPhase.camp) {
      return '${stopOf(s.leg)} · rest before Leg ${s.leg + 1}';
    }
    return 'Leg ${s.leg + 1} of $legs · ${stopOf(s.leg)} → '
        '${stopOf(s.leg + 1)}';
  }

  /// "Storm · 3 questions behind".
  static String stormOf(SummitClimbState s) {
    if (s.won) return 'Storm left behind';
    if (s.phase == SummitPhase.stormed) return 'The storm is here';
    return 'Storm · ${countNoun(s.stormQuestions, 'question')} behind';
  }

  /// "Question 7 · Rope clue".
  static String kickerOf(SummitClimbState s) {
    final kind = switch (s.ask) {
      SummitAsk.climb =>
        'Switchback ${s.step % SummitClimbRules.stepsPerLeg + 1} of '
            '${SummitClimbRules.stepsPerLeg}',
      SummitAsk.clue => 'Rope clue',
      SummitAsk.pull => 'Quick pull',
    };
    return 'Question ${s.drawn} · $kind';
  }

  /// The slip's warning.
  static String slipTitleOf(SummitSlip slip) => slip.isYou
      ? 'You slipped! Pull yourself up'
      : '${slip.label} slipped! Pull them up';

  /// In a room the others pull you up too ([online]).
  static String slipBodyOf(SummitSlip slip, {bool online = false}) =>
      'Answer one quick question in ${SummitClimbRules.pullSeconds} '
      'seconds. ${slip.isYou && !online ? 'Miss it' : 'If nobody pulls'}, '
      'the rope loses 1.';

  /// The one sentence about what just happened, or null.
  static String? newsOf(SummitClimbState s) {
    final who = s.newsWho;
    final about = s.newsAbout;
    final whoName = who == null ? '' : s.nameOf(who);
    final aboutName = about == null ? '' : s.nameOf(about);
    return switch (s.news) {
      SummitNews.pulledUp when about == _you && who == _you =>
        'You climbed back up.',
      SummitNews.pulledUp when about == _you => '$whoName pulled you up!',
      SummitNews.pulledUp when who == _you => 'You pulled $aboutName up!',
      SummitNews.pulledUp => '$whoName pulled $aboutName up.',
      SummitNews.ropeFrayed when about == _you =>
        'The team hauled you up, but the rope frayed.',
      SummitNews.ropeFrayed =>
        'Nobody reached $aboutName in time. The rope '
            'frayed.',
      _ => null,
    };
  }

  /// "Asked the team · next call at Camp 2".
  static String askedOf(SummitClimbState s) =>
      s.leg + 1 >= SummitClimbRules.legs
      ? 'Asked the team this leg'
      : 'Asked the team · next call at ${stopOf(s.leg + 1)}';

  static String suggestionOf(SummitClimbState s) {
    final (who, option) = s.suggestion!;
    return '${s.nameOf(who)} suggests ${s.question.options[option]}';
  }

  /// "Mika got 4 of 5 right on this climb".
  static String recordOf(SummitClimbState s, String id) {
    final name = s.nameOf(id);
    final right = s.mateRightCount[id] ?? 0;
    return s.asked == 0
        ? "$name's first call on this climb"
        : '$name got $right of ${s.asked} right on this climb';
  }

  /// "Asking Ara…": a person of the room is asked, the answer to come.
  static String askingOf(String name) => 'Asking $name…';

  /// "Waiting for Ara · 12 s", once you answered (or voted) in a room.
  static String waitingOf(SummitClimbState s) {
    final names = [
      for (final m in s.team)
        if (s.pending.contains(m.id)) m.name,
    ];
    final camp = s.phase == SummitPhase.camp;
    final who = names.length == 1
        ? (camp ? "${names.single}'s vote" : names.single)
        : (camp ? '${names.join(' and ')}\'s votes' : names.join(' and '));
    return 'Waiting for $who · ${s.secondsLeft} s';
  }

  /// A person of the room away, or gone: a computer climbs for them.
  static const awayNote = 'Away · computer climbs';
  static const leftNote = 'Left · computer climbs';

  /// "Jun is pulling too", "Ara and Mika are pulling too".
  static String pullingOf(List<String> names) =>
      '${names.join(' and ')} ${names.length == 1 ? 'is' : 'are'} pulling '
      'too. One right answer is enough.';

  /// "Your piece", "Mika shared", "Jun is sharing…".
  static String clueWhoOf(String name, {required bool shared}) {
    if (name == 'You') return 'Your piece';
    return shared ? '$name shared' : '$name is sharing…';
  }

  static String clueOf(String option) => "It's not $option";

  static String campTitleOf(SummitClimbState s) => '${stopOf(s.leg)} reached!';

  static const campBody =
      'The team rests: the rope is mended by '
      '${SummitClimbRules.campRope} and the storm drops back. Vote for the '
      'team gear.';

  static String gearTitleOf(SummitGear gear) =>
      'The team takes the '
      '${gear.label}';

  /// "4 legs · 22 questions", and who was left behind.
  static String resultLineOf(SummitClimbState s) =>
      '${countNoun(s.won ? SummitClimbRules.legs : s.leg, 'leg')} · '
      '${countNoun(s.asked, 'question')}'
      '${s.won ? ' · nobody left behind' : ''}';

  static String pointsOf(SummitClimbState s) =>
      '+${countNoun(s.studyPoints, 'study point')}';

  static String missedNoteOf(SummitClimbState s) => s.missed.isEmpty
      ? noMissed
      : 'Your ${countNoun(s.missed.length, 'missed question')} '
            '${s.missed.length == 1 ? 'is' : 'are'} in the Mistake Bank.';

  @override
  ConsumerState<SummitClimbScreen> createState() => _SummitClimbScreenState();
}

class _SummitClimbScreenState extends ConsumerState<SummitClimbScreen>
    with GameSoundHooks {
  Timer? _clock;
  Timer? _advance;
  Timer? _calm;

  /// "Leave the climb?" is open: the clock waits.
  bool _asking = false;

  /// The team looks pleased for a moment after a rescue.
  bool _cheer = false;

  late final PlayIntroHost _intro;

  /// The climb, with computer classmates or in a room.
  AsyncNotifierProvider<SummitClimbController, SummitClimbState>
  get _provider => switch (widget.code) {
    final code? => summitRoomClimbControllerProvider(code),
    null => summitClimbControllerProvider(widget.quizId),
  };

  SummitClimbController get _controller => ref.read(_provider.notifier);

  @override
  void initState() {
    super.initState();
    loadSounds([...SummitClimbSounds.all, AppSound.cardPop]);
    final intro = ref.read(playIntroProvider.notifier);
    _intro = PlayIntroHost(
      guide: GameGuide.summitClimb,
      enabled: ref.read(playIntrosProvider),
      sawGuide: ref.read(playIntroProvider).sawGuide(GameGuide.summitClimb),
      isCardSeen: (id) => ref.read(playIntroProvider).sawCard(id),
      onSawGuide: () => unawaited(intro.sawGuide(GameGuide.summitClimb)),
      onSawCard: (id) => unawaited(intro.sawCard(id)),
    )..addListener(_onIntro);
    if (ref.read(summitClimbClockProvider)) {
      // In a room the others climb on, so the clock never waits.
      _clock = Timer.periodic(const Duration(seconds: 1), (_) {
        if (widget.code != null || (!_asking && !_intro.paused)) {
          _controller.tick();
        }
      });
    }
  }

  void _onIntro() {
    if (!mounted) return;
    hearCard(_intro);
    setState(() {});
  }

  @override
  void dispose() {
    _clock?.cancel();
    _advance?.cancel();
    _calm?.cancel();
    _intro
      ..removeListener(_onIntro)
      ..dispose();
    super.dispose();
  }

  void _close() {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(Routes.play);
    }
  }

  bool _asksToLeave(SummitClimbState? s) =>
      s != null && !s.finished && s.deck.isNotEmpty;

  Future<void> _leave() async {
    if (_asking) return;
    final s = ref.read(_provider).value;
    if (_asksToLeave(s)) {
      _asking = true;
      final leave = await showLeaveGameSheet(
        context,
        title: SummitClimbScreen.leaveTitle,
        body: widget.code == null
            ? SummitClimbScreen.leaveBody
            : SummitClimbScreen.leaveRoomBody,
      );
      _asking = false;
      if (!leave || !mounted) return;
      await _controller.leave();
      if (!mounted) return;
    }
    _close();
  }

  /// Climbs again: from Base with computer classmates, or back in the room
  /// with everyone (it says so when it closed meanwhile).
  Future<void> _climbAgain() async {
    final code = widget.code;
    if (code == null) {
      _controller.restart();
      return;
    }
    await _controller.playAgain();
    if (!mounted) return;
    context.pushReplacement(Routes.rushRoom(code));
  }

  void _cheerFor() {
    _calm?.cancel();
    setState(() => _cheer = true);
    _calm = Timer(SummitClimbScreen.cheerTime, () {
      if (mounted) setState(() => _cheer = false);
    });
  }

  void _onClimb(SummitClimbState? was, SummitClimbState? now) {
    playCues(SummitClimbSounds.cuesOf(was, now));
    if (now == null || now.finished) return;
    // The question is over (everyone of the room answered too): show the
    // answer a moment, then climb on.
    final over =
        now.phase == SummitPhase.question &&
        now.done &&
        (was == null || !was.done || was.drawn != now.drawn);
    if (over) {
      _advance?.cancel();
      _advance = Timer(SummitClimbScreen.feedbackDelay, () {
        unawaited(_controller.next());
      });
    }
    final rescued =
        now.news == SummitNews.pulledUp &&
        (was?.news != SummitNews.pulledUp || was?.drawn != now.drawn);
    if (rescued) _cheerFor();
  }

  @override
  Widget build(BuildContext context) {
    final provider = _provider;
    keepSounds();
    ref.listen(
      provider,
      (before, after) => _onClimb(before?.value, after.value),
    );
    final view = ref.watch(provider);
    final s = view.value;
    final colors = context.colors;

    final Widget body;
    if (s != null && s.deck.isEmpty) {
      body = const Center(
        child: SingleChildScrollView(
          padding: EdgeInsets.all(AppSpacing.lg),
          child: EmptyState(
            title: SummitClimbScreen.noQuestionsTitle,
            message: SummitClimbScreen.noQuestionsMessage,
          ),
        ),
      );
    } else if (s != null) {
      body = _Climb(
        climb: s,
        you: ref.watch(myOwlLookProvider),
        looks: {
          for (final m in s.team)
            if (m.isPerson) m.id: ref.watch(owlLookOfProvider(m.id)),
        },
        cheer: _cheer,
        onAnswer: _controller.answer,
        onAsk: _controller.askTeam,
        onVote: _controller.vote,
        onLeaveCamp: _controller.leaveCamp,
        onMissed: (miss) => showStreakMissedSheet(context, miss),
        onClimbAgain: () => unawaited(_climbAgain()),
        onReview: () => context.push(Routes.mistakeBank),
        onBack: _close,
      );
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
      canPop: !_asksToLeave(s) && !_intro.paused,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop || _intro.closeTop()) return;
        unawaited(_leave());
      },
      child: PlayIntroLayer(
        host: _intro,
        child: Scaffold(
          backgroundColor: colors.surfaceWhite,
          body: SafeArea(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.xs,
                    vertical: AppSpacing.xxs,
                  ),
                  child: Row(
                    children: [
                      IconButton(
                        onPressed: () => unawaited(_leave()),
                        tooltip: SummitClimbScreen.closeLabel,
                        icon: Icon(AppIcons.x, color: colors.iconBlack),
                      ),
                      Expanded(
                        child: Column(
                          children: [
                            Semantics(
                              header: true,
                              child: Text(
                                SummitClimbScreen.title,
                                style: AppTypography.h5.copyWith(
                                  color: colors.textPrimary,
                                ),
                              ),
                            ),
                            if (s != null && s.deck.isNotEmpty)
                              Text(
                                SummitClimbScreen.subtitleOf(s),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: AppTypography.c2.copyWith(
                                  color: colors.textGrey,
                                ),
                              ),
                          ],
                        ),
                      ),
                      IconButton(
                        onPressed: _intro.openGuide,
                        tooltip: SummitClimbScreen.guideLabel,
                        icon: Icon(
                          AppIcons.circleHelp,
                          color: colors.iconBlack,
                        ),
                      ),
                    ],
                  ),
                ),
                Expanded(child: body),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// The climb: the mountain, the team, the rope, then the question, the
/// camp or the results.
class _Climb extends StatelessWidget {
  const _Climb({
    required this.climb,
    required this.you,
    this.looks = const {},
    required this.cheer,
    required this.onAnswer,
    required this.onAsk,
    required this.onVote,
    required this.onLeaveCamp,
    required this.onMissed,
    required this.onClimbAgain,
    required this.onReview,
    required this.onBack,
  });

  final SummitClimbState climb;
  final OwlLook you;

  /// The owls of the room's people, by id.
  final Map<String, OwlLook> looks;
  final bool cheer;
  final ValueChanged<int> onAnswer;
  final VoidCallback onAsk;
  final ValueChanged<SummitGear> onVote;
  final VoidCallback onLeaveCamp;
  final ValueChanged<MissedQuestion> onMissed;
  final VoidCallback onClimbAgain;
  final VoidCallback onReview;
  final VoidCallback onBack;

  /// Your owl, a person's own, or the computer classmate's.
  OwlLook _lookOf(String id) => id == SummitClimbState.you
      ? you
      : looks[id] ?? climb.mateOf(id)?.look ?? OwlLook.starter;

  /// Under a person of the room who is away or gone.
  String? _noteOf(String id) => climb.left.contains(id)
      ? SummitClimbScreen.leftNote
      : climb.away.contains(id)
      ? SummitClimbScreen.awayNote
      : null;

  /// Left to right on the rope: the first teammate, you, the second.
  List<String> get _order => [
    if (climb.team.isNotEmpty) climb.team.first.id,
    SummitClimbState.you,
    for (final mate in climb.team.skip(1)) mate.id,
  ];

  OwlExpression _faceOf(String id) {
    final s = climb;
    if (s.phase == SummitPhase.stormed) return OwlExpression.scared;
    if (s.phase == SummitPhase.snapped) return OwlExpression.worried;
    if (s.slip case final slip?) {
      return slip.id == id ? OwlExpression.scared : OwlExpression.worried;
    }
    if (cheer || s.won || s.phase == SummitPhase.camp) {
      return OwlExpression.happy;
    }
    return OwlExpression.focused;
  }

  List<SummitClimber> get _climbers {
    final s = climb;
    const legs = SummitClimbRules.legs;
    const gap = SummitClimbScreen.ropeGap;
    final center = math.max(s.height, gap);
    return [
      for (final (i, id) in _order.indexed)
        SummitClimber(
          name: s.nameOf(id),
          look: _lookOf(id),
          isYou: id == SummitClimbState.you,
          at: s.won
              ? legs.toDouble()
              : (center + (1 - i) * gap).clamp(0.0, legs.toDouble()),
          slipped: s.slip?.id == id,
          expression: _faceOf(id),
          cheering: s.won,
        ),
    ];
  }

  List<SummitTeamEntry> get _team {
    final s = climb;
    SummitMood moodOf(String id) {
      final isYou = id == SummitClimbState.you;
      if (s.slip?.id == id) return SummitMood.slipped;
      if (s.answered) {
        if (s.pending.contains(id)) return SummitMood.thinking;
        final right = isYou ? s.youRight : (s.mateRight[id] ?? false);
        return right ? SummitMood.right : SummitMood.missed;
      }
      if (s.ask == SummitAsk.pull) {
        return isYou ? SummitMood.ready : SummitMood.pulling;
      }
      if (s.ask == SummitAsk.clue) return SummitMood.clue;
      if (isYou) return SummitMood.ready;
      return s.mateAnswered(id) ? SummitMood.answered : SummitMood.thinking;
    }

    final camp = s.phase == SummitPhase.camp;
    return [
      for (final id in _order)
        if (camp)
          SummitTeamEntry(
            name: s.nameOf(id),
            look: _lookOf(id),
            isYou: id == SummitClimbState.you,
            mood: s.votes[id] == null ? SummitMood.ready : SummitMood.voted,
            note: switch (s.votes[id]) {
              final gear? => 'Votes ${gear.label}',
              null => 'Deciding vote',
            },
          )
        else
          SummitTeamEntry(
            name: s.nameOf(id),
            look: _lookOf(id),
            isYou: id == SummitClimbState.you,
            mood: moodOf(id),
            note: _noteOf(id),
          ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final s = climb;
    final news = SummitClimbScreen.newsOf(s);
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.xxs,
        AppSpacing.lg,
        AppSpacing.xl,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SummitMountainPanel(
            climbers: _climbers,
            storm: math.max(0, s.stormHeight),
            stormLabel: SummitClimbScreen.stormOf(s),
            stormNear: !s.won && s.stormQuestions <= 2,
          ),
          const SizedBox(height: AppSpacing.sm),
          if (!s.finished) ...[
            SummitTeamStrip(team: _team),
            const SizedBox(height: AppSpacing.sm),
          ],
          SummitRopeMeter(left: s.rope, of: SummitClimbRules.rope),
          if (news != null && s.phase == SummitPhase.question) ...[
            const SizedBox(height: AppSpacing.xs),
            _News(news, good: s.news == SummitNews.pulledUp),
          ],
          const SizedBox(height: AppSpacing.md),
          ...switch (s.phase) {
            SummitPhase.question => _question(context),
            SummitPhase.camp => _camp(context),
            _ => _results(context),
          },
        ],
      ),
    );
  }

  List<Widget> _question(BuildContext context) {
    final c = context.colors;
    final s = climb;
    final q = s.question;
    final slip = s.slip;
    final shared = s.sharedClues;
    // Who pulls with you; in a room the others pull you up too.
    final helpers = [
      if (slip?.mate case final hanging?)
        for (final mate in s.team)
          if (mate.id != hanging.id) mate.name,
      if (slip != null && slip.isYou && s.online)
        for (final mate in s.team) mate.name,
    ];
    final low = s.secondsLeft <= 5;
    return [
      if (slip != null) ...[
        AppAlert(
          title: SummitClimbScreen.slipTitleOf(slip),
          message: SummitClimbScreen.slipBodyOf(slip, online: s.online),
          tone: AppAlertTone.warning,
          icon: AppIcons.handHelping,
        ),
        const SizedBox(height: AppSpacing.md),
      ],
      if (s.ask == SummitAsk.clue) ...[
        const AppAlert(
          title: SummitClimbScreen.clueTitle,
          message: SummitClimbScreen.clueBody,
          tone: AppAlertTone.info,
          icon: AppIcons.puzzle,
        ),
        const SizedBox(height: AppSpacing.sm),
        for (final (who, option) in s.clues)
          SummitClue(
            look: _lookOf(who),
            who: SummitClimbScreen.clueWhoOf(
              s.nameOf(who),
              shared: shared.contains((who, option)),
            ),
            clue: shared.contains((who, option))
                ? SummitClimbScreen.clueOf(q.options[option])
                : null,
          ),
        const SizedBox(height: AppSpacing.xs),
      ],
      Row(
        children: [
          Expanded(
            child: Text(
              SummitClimbScreen.kickerOf(s),
              style: AppTypography.c1Bold.copyWith(color: c.textGrey),
            ),
          ),
          SummitPill(
            icon: AppIcons.timer,
            label: '${s.secondsLeft} s',
            fill: low ? AppColors.ember50 : AppColors.talon50,
            ink: low ? AppColors.ember700 : AppColors.talon700,
          ),
        ],
      ),
      const SizedBox(height: AppSpacing.xxs),
      Text(q.prompt, style: AppTypography.s1.copyWith(color: c.textPrimary)),
      const SizedBox(height: AppSpacing.sm),
      if (QuestionCode.has(q)) ...[
        QuestionCode(question: q, compact: true),
        const SizedBox(height: AppSpacing.sm),
      ],
      if (s.suggestion case (final who, _)) ...[
        SummitSuggestion(
          look: _lookOf(who),
          title: SummitClimbScreen.suggestionOf(s),
          line: SummitClimbScreen.recordOf(s, who),
        ),
        const SizedBox(height: AppSpacing.sm),
      ] else if (s.asking case final who?) ...[
        SummitSuggestion(
          look: _lookOf(who),
          title: SummitClimbScreen.askingOf(s.nameOf(who)),
          line: SummitClimbScreen.recordOf(s, who),
        ),
        const SizedBox(height: AppSpacing.sm),
      ],
      for (final (i, option) in q.options.indexed)
        if (!s.hidden.contains(i))
          Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.sm),
            child: AppAnswerOption(
              label: option,
              state: _stateOf(i),
              onTap: s.answered ? null : () => onAnswer(i),
            ),
          ),
      if (s.ask == SummitAsk.climb)
        AppButton(
          label: s.askedLeg == s.leg
              ? SummitClimbScreen.askedOf(s)
              : SummitClimbScreen.askLabel,
          leadingIcon: AppIcons.messageCircleQuestion,
          style: AppButtonStyle.outline,
          size: AppButtonSize.medium,
          expand: true,
          onPressed: s.canAsk ? onAsk : null,
        ),
      if (helpers.isNotEmpty)
        Text(
          SummitClimbScreen.pullingOf(helpers),
          style: AppTypography.c2.copyWith(color: c.textGrey),
        ),
      if (s.answered && s.waiting) ...[
        const SizedBox(height: AppSpacing.xs),
        _Waiting(SummitClimbScreen.waitingOf(s)),
      ],
    ];
  }

  AppAnswerOptionState _stateOf(int i) {
    final s = climb;
    if (!s.answered) return AppAnswerOptionState.idle;
    if (i == s.question.correctIndex) {
      return s.youRight
          ? AppAnswerOptionState.correct
          : AppAnswerOptionState.revealed;
    }
    if (i == s.picked) return AppAnswerOptionState.wrong;
    return AppAnswerOptionState.idle;
  }

  List<Widget> _camp(BuildContext context) {
    final c = context.colors;
    final s = climb;
    final chosen = s.gear;
    return [
      Text(
        SummitClimbScreen.campTitleOf(s),
        style: AppTypography.h5.copyWith(color: c.textPrimary),
      ),
      const SizedBox(height: AppSpacing.xxs),
      Text(
        SummitClimbScreen.campBody,
        style: AppTypography.b3.copyWith(color: c.textSecondary),
      ),
      const SizedBox(height: AppSpacing.md),
      IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final (i, gear) in SummitGear.values.indexed) ...[
              if (i > 0) const SizedBox(width: AppSpacing.xs),
              Expanded(
                child: _GearChoice(
                  gear: gear,
                  voters: [
                    for (final MapEntry(:key, :value) in s.votes.entries)
                      if (value == gear) s.nameOf(key),
                  ],
                  chosen: chosen == gear,
                  onVote:
                      chosen == null &&
                          !s.votes.containsKey(SummitClimbState.you)
                      ? () => onVote(gear)
                      : null,
                ),
              ),
            ],
          ],
        ),
      ),
      if (chosen == null &&
          s.votes.containsKey(SummitClimbState.you) &&
          s.waiting) ...[
        const SizedBox(height: AppSpacing.md),
        _Waiting(SummitClimbScreen.waitingOf(s)),
      ],
      if (chosen != null) ...[
        const SizedBox(height: AppSpacing.md),
        AppAlert(
          title: SummitClimbScreen.gearTitleOf(chosen),
          message: chosen.line,
          tone: AppAlertTone.success,
          icon: AppIcons.tent,
        ),
        const SizedBox(height: AppSpacing.md),
        AppButton(
          label: SummitClimbScreen.climbOnLabel,
          leadingIcon: AppIcons.mountainSnow,
          expand: true,
          onPressed: onLeaveCamp,
        ),
      ],
    ];
  }

  List<Widget> _results(BuildContext context) {
    final c = context.colors;
    final s = climb;
    final rows = [
      (SummitClimbState.you, s.right, s.rescues),
      for (final mate in s.team)
        (mate.id, s.mateRightCount[mate.id] ?? 0, s.mateRescues[mate.id] ?? 0),
    ];
    return [
      Semantics(
        header: true,
        child: Text(
          switch (s.phase) {
            SummitPhase.summit => SummitClimbScreen.summitTitle,
            SummitPhase.snapped => SummitClimbScreen.snappedTitle,
            _ => SummitClimbScreen.stormedTitle,
          },
          textAlign: TextAlign.center,
          style: AppTypography.h3.copyWith(color: c.textPrimary),
        ),
      ),
      const SizedBox(height: AppSpacing.xxs),
      Text(
        SummitClimbScreen.resultLineOf(s),
        textAlign: TextAlign.center,
        style: AppTypography.b3.copyWith(color: c.textSecondary),
      ),
      const SizedBox(height: AppSpacing.md),
      Text(
        SummitClimbScreen.teamTitle,
        style: AppTypography.c1Bold.copyWith(color: c.textGrey),
      ),
      const SizedBox(height: AppSpacing.xs),
      for (final (id, right, rescues) in rows)
        Padding(
          padding: const EdgeInsets.only(bottom: AppSpacing.xs),
          child: _TeamRow(
            name: s.nameOf(id),
            look: _lookOf(id),
            line: '$right of ${s.asked} right',
            rescues: rescues,
          ),
        ),
      const SizedBox(height: AppSpacing.xs),
      if (s.saveFailed)
        const AppAlert(
          title: SummitClimbScreen.saveFailed,
          tone: AppAlertTone.error,
        )
      else
        AppAlert(
          title: SummitClimbScreen.pointsOf(s),
          message: SummitClimbScreen.missedNoteOf(s),
          tone: s.won ? AppAlertTone.success : AppAlertTone.normal,
          icon: AppIcons.mountainSnow,
        ),
      const SizedBox(height: AppSpacing.md),
      if (s.missed.isNotEmpty) ...[
        SectionHeader(title: 'Missed (${s.missed.length})'),
        const SizedBox(height: AppSpacing.xs),
        for (final miss in s.missed)
          PlanRow(
            icon: AppIcons.bookOpen,
            title: miss.question.topic ?? miss.question.prompt,
            subtitle: SummitClimbScreen.missedLine,
            onTap: () => onMissed(miss),
          ),
        const SizedBox(height: AppSpacing.md),
      ],
      AppButton(
        label: SummitClimbScreen.climbAgainLabel,
        expand: true,
        onPressed: onClimbAgain,
      ),
      if (s.missed.isNotEmpty) ...[
        const SizedBox(height: AppSpacing.xs),
        AppButton(
          label: SummitClimbScreen.reviewLabel,
          style: AppButtonStyle.outline,
          expand: true,
          onPressed: onReview,
        ),
      ],
      const SizedBox(height: AppSpacing.xs),
      AppButton(
        label: SummitClimbScreen.backLabel,
        style: AppButtonStyle.clear,
        expand: true,
        onPressed: onBack,
      ),
    ];
  }
}

/// Who of the room is still answering (or voting), and the time left.
class _Waiting extends StatelessWidget {
  const _Waiting(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Row(
      children: [
        Icon(AppIcons.hourglass, size: _waitingIcon, color: c.iconGrey),
        const SizedBox(width: AppSpacing.xxs),
        Expanded(
          child: Text(
            text,
            style: AppTypography.c1.copyWith(color: c.textSecondary),
          ),
        ),
      ],
    );
  }
}

const double _waitingIcon = 16;

/// What just happened, in one line with an icon.
class _News extends StatelessWidget {
  const _News(this.text, {required this.good});

  final String text;
  final bool good;

  static const iconSize = 16.0;

  @override
  Widget build(BuildContext context) {
    final ink = good ? AppColors.sprout700 : AppColors.ember700;
    return Row(
      children: [
        Icon(
          good ? AppIcons.handHelping : AppIcons.cable,
          size: iconSize,
          color: ink,
        ),
        const SizedBox(width: AppSpacing.xxs),
        Expanded(
          child: Text(text, style: AppTypography.c2.copyWith(color: ink)),
        ),
      ],
    );
  }
}

/// A gear card at camp, who voted for it and its Vote button.
class _GearChoice extends StatelessWidget {
  const _GearChoice({
    required this.gear,
    required this.voters,
    required this.chosen,
    required this.onVote,
  });

  final SummitGear gear;
  final List<String> voters;
  final bool chosen;
  final VoidCallback? onVote;

  static const votesHeight = 18.0;

  PowerCard get _card => PowerCard(
    id: 'gear.${gear.name}',
    title: gear.label,
    line: gear.line,
    art: switch (gear) {
      SummitGear.rope => PlayArt.anchor,
      SummitGear.lantern => PlayArt.hint,
      SummitGear.tent => PlayArt.camp,
    },
    kicker: SummitClimbScreen.gearKicker,
  );

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          child: PowerCardView(
            card: _card,
            size: PowerCardSize.medium,
            selected: chosen,
            onTap: onVote,
          ),
        ),
        const SizedBox(height: AppSpacing.xs),
        SizedBox(
          height: votesHeight,
          child: Center(
            child: Text(
              voters.isEmpty ? 'No votes' : voters.join(', '),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTypography.c3.copyWith(
                color: voters.isEmpty ? c.textLightGrey : AppColors.sage700,
              ),
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.xs),
        AppButton(
          label: SummitClimbScreen.voteLabel,
          size: AppButtonSize.small,
          expand: true,
          onPressed: onVote,
        ),
      ],
    );
  }
}

/// A climber on the results: owl, name, right answers and rescues.
class _TeamRow extends StatelessWidget {
  const _TeamRow({
    required this.name,
    required this.look,
    required this.line,
    required this.rescues,
  });

  final String name;
  final OwlLook look;
  final String line;
  final int rescues;

  static const owlSize = 44.0;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return SummitBox(
      child: Row(
        children: [
          OwlView(look: look, size: owlSize, animate: false),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name,
                  style: AppTypography.s2.copyWith(color: c.textPrimary),
                ),
                Text(line, style: AppTypography.c2.copyWith(color: c.textGrey)),
              ],
            ),
          ),
          SummitPill(
            icon: AppIcons.handHelping,
            label: 'Rescues $rescues',
            fill: AppColors.sprout50,
            ink: AppColors.sprout700,
          ),
        ],
      ),
    );
  }
}
