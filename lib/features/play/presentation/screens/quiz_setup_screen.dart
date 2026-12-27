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
import '../../../../core/widgets/feedback/app_alert.dart';
import '../../../../core/widgets/feedback/app_loader.dart';
import '../../../../core/widgets/feedback/error_state.dart';
import '../../../../core/widgets/navigation/app_navbar_item.dart';
import '../../../../core/widgets/navigation/app_navbar_top.dart';
import '../../../../core/widgets/selection/app_chip.dart';
import '../../../../core/widgets/selection/app_toggle_row.dart';
import '../../../../data/models/create.dart';
import '../../../../data/models/quiz.dart';
import '../../../friends/application/sharing_providers.dart';
import '../../../friends/presentation/widgets/share_sheet.dart';
import '../../application/boss_fight_adventure.dart';
import '../../application/boss_fight_controller.dart';
import '../../application/play_providers.dart';
import '../../application/quiz_setup_controller.dart';
import '../../application/semester_rush_rules.dart';
import '../widgets/quiz_mode_row.dart';
import '../widgets/quiz_pill.dart';

/// Quiz setup (frame 123): the quiz, the game mode, three game settings and
/// "Start playing".
///
/// Starting makes a new attempt and replaces this screen with its first
/// question (124), so Back from the run goes to where the setup was opened.
/// Quiz Battle has no run yet (GAP-15): it opens its coming-soon page. The
/// note about chapters belongs to Reviewer Quest, so it shows with that mode
/// only. A quiz the student made has insights and share actions in the
/// bar ("Quiz insights", CF16; "Share quiz", CF14). A quiz that fails to load (or an unknown id) shows an [ErrorState];
/// a failed start a notice above the button (provisional, GAP-21).
///
/// The design titles the modes "Source material / Choose the material you
/// want to use", left over from 114; the app says "Game mode / Choose how you
/// want to play" (INC-25). The modes come in the Play hub's groups (D-37),
/// each under its label, 8 between the rows (the design's 12 between
/// ungrouped rows).
class QuizSetupScreen extends ConsumerWidget {
  const QuizSetupScreen({
    super.key,
    required this.quizId,
    this.mode = GameMode.standard,
    this.format,
  });

  final String quizId;

  /// The mode chosen at first.
  final GameMode mode;

  /// The question type a Standard game starts with (D-37); null: All.
  final QuizFormat? format;

  /// Space around the page and between its parts (spec 123, "Frame 1147").
  static const gap = AppSpacing.md;

  /// Inner inset of the modes and the button.
  static const _inset = AppSpacing.sm;

  static const modeHeading = 'Game mode';

  /// The label over a group's modes (D-37).
  static Key groupKey(GameGroup group) => ValueKey('mode-group-${group.name}');
  static const modeSubheading = 'Choose how you want to play';
  static const questNote =
      'Complete chapters and earn progress toward a boss challenge.';
  static const bossNote =
      'An adventure through this quiz: beat an enemy for each question '
      'type, then the boss. Their hearts follow the number of questions and '
      'the level, and right answers charge your spells.';

  /// Boss Fight's level (D-37): chips, and the enemies' hearts in all
  /// ("Enemies have 20 hearts in all").
  static const bossLevelHeading = 'Level';
  static Key bossLevelKey(BossFightLevel level) =>
      ValueKey('boss-level-${level.name}');
  static String bossHeartsOf(int hearts) =>
      'Enemies have ${countNoun(hearts, 'heart')} in all';
  static const rushNote =
      'A board game on this quiz for up to 6 players. Create a room, invite '
      'friends or share its code, and fill empty seats with computer '
      'classmates. Games earn XP and study points.';
  static const rushPracticeNote =
      'Practice the board game against computer classmates. Games earn XP '
      'and study points.';
  static const rushHeading = 'Match settings';
  static const rushPlayWithLabel = 'Play with';
  static const rushOnlineLabel = 'Friends online';
  static const rushPracticeLabel = 'Computer classmates';
  static Key rushOnlineKey({required bool online}) =>
      ValueKey('rush-online-$online');
  static const streakRaceNote =
      'Race up to 5 friends on this quiz: everyone answers the same '
      'questions at once, with 3 lives each. Create a room and invite '
      'friends or share its code. The best score when everyone is out or the '
      'questions end wins.';
  static const streakSoloNote =
      'A timed run of up to 20 questions with 3 lives. Right answers in a '
      'row build a combo for bonus points.';
  static const streakSoloLabel = 'Solo run';
  static const battleNote =
      'A boss fight against a friend: you both answer the same questions, '
      "and the faster right answer takes one of the other's 5 hearts. "
      'Create a room and invite a friend or share its code.';
  static Key streakOnlineKey({required bool online}) =>
      ValueKey('streak-online-$online');
  static const summitRoomNote =
      'Climb a mountain on this quiz with 2 friends on one rope: right '
      'answers climb, and you pull each other up when someone slips. Create '
      'a room and invite friends or share its code; computer classmates '
      'fill empty places.';
  static const summitPracticeNote =
      'Climb with Mika and Jun, two computer classmates, on one rope: right '
      'answers climb, and you pull each other up when someone slips.';
  static Key summitOnlineKey({required bool online}) =>
      ValueKey('summit-online-$online');
  static const startLabel = 'Start playing';
  static const createRoomLabel = 'Create room';
  static const roomFailedTitle = "Couldn't open a room";
  static const rushLengthLabel = 'Length';
  static const rushClassmatesLabel = 'Classmates';
  static const rushLevelLabel = 'Their level';
  static String rushLengthOf(RushLength length) =>
      '${length.label} · ${length.rounds} rounds';
  static Key rushLengthKey(RushLength length) =>
      ValueKey('rush-length-${length.name}');
  static Key rushClassmatesKey(int count) => ValueKey('rush-classmates-$count');
  static Key rushLevelKey(RushLevel level) =>
      ValueKey('rush-level-${level.name}');

  /// Standard's question types (D-37): "True or false · 12"; without a
  /// count while the questions load or when they fail.
  static const formatHeading = 'Question type';
  static String formatLabelOf(QuizFormat format, int? count) =>
      count == null ? format.label : '${format.label} · $count';
  static Key formatKey(QuizFormat format) =>
      ValueKey('quiz-format-${format.name}');

  /// "Edit quiz" on a quiz the student wrote by hand (D-41).
  static const editLabel = 'Edit quiz';
  static const editKey = ValueKey('quiz-setup-edit');
  static const shareLabel = 'Share quiz';
  static const shareKey = ValueKey('quiz-setup-share');
  static const insightsLabel = 'Quiz insights';
  static const insightsKey = ValueKey('quiz-setup-insights');

  void _back(BuildContext context) {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(Routes.play);
    }
  }

  Future<void> _start(
    BuildContext context,
    WidgetRef ref,
    QuizSetupArgs args,
  ) async {
    final provider = quizSetupControllerProvider(args);
    // Every mode is playable (GAP-15 closed); a mode added later without a
    // game starts nothing (the controller turns it away).
    if (!ref.read(provider).mode.isDesigned) return;
    // Games with friends online open a room first (D-36, D-37).
    if (ref.read(provider).opensRoom) {
      final title = ref.read(quizProvider(args.quizId)).value?.title ?? '';
      final room = await ref.read(provider.notifier).createRoom(title);
      if (room == null || !context.mounted) return;
      context.pushReplacement(Routes.rushRoom(room.code));
      return;
    }
    // Streak Run plays the quiz's questions itself (PP6), with no attempt.
    if (ref.read(provider).mode == GameMode.streakRun) {
      context.pushReplacement(Routes.streakRun(args.quizId));
      return;
    }
    // So does Summit Climb (D-49), with its computer classmates.
    if (ref.read(provider).mode == GameMode.summitClimb) {
      context.pushReplacement(Routes.summitClimb(args.quizId));
      return;
    }
    // And Boss Fight (D-31), at its level (D-37).
    if (ref.read(provider).mode == GameMode.bossFight) {
      final level = ref.read(provider).bossLevel;
      context.pushReplacement(
        Routes.bossFight(
          args.quizId,
          level: level == BossFightLevel.normal ? null : level.name,
        ),
      );
      return;
    }
    // And Semester Rush (D-34) in practice, with its setup in the link.
    if (ref.read(provider).mode == GameMode.semesterRush) {
      final setup = ref.read(provider).rushSetup(args.quizId);
      context.pushReplacement(
        Routes.semesterRush(args.quizId, setup.toQuery()),
      );
      return;
    }
    final attempt = await ref.read(provider.notifier).start();
    if (attempt == null || !context.mounted) return;
    context.pushReplacement(Routes.question(attempt.id));
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final quiz = ref.watch(quizProvider(quizId));
    // Only the student's own quizzes have share settings (CF14).
    final canShare = ref.watch(shareSettingsProvider(quizId)).hasValue;
    final Widget body;
    if (quiz.hasError && !quiz.isLoading) {
      body = Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(gap),
          child: ErrorState(
            onRetry: () => ref.invalidate(quizProvider(quizId)),
          ),
        ),
      );
    } else if (quiz.value case final value?) {
      body = _content(context, ref, value);
    } else {
      body = const Center(child: AppLoader());
    }
    return Scaffold(
      backgroundColor: context.colors.surfaceWhite,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            AppNavbarTop(
              title: quiz.value?.title,
              onBack: () => _back(context),
              trailing: [
                if (quiz.value?.isManual ?? false)
                  AppNavbarItem.icon(
                    key: editKey,
                    icon: AppIcons.squarePen,
                    semanticLabel: editLabel,
                    onTap: () => context.push(Routes.manualQuizEdit(quizId)),
                  ),
                if (canShare)
                  AppNavbarItem.icon(
                    key: insightsKey,
                    icon: AppIcons.chartNoAxesColumnIncreasing,
                    semanticLabel: insightsLabel,
                    onTap: () => context.push(Routes.quizInsights(quizId)),
                  ),
                if (canShare)
                  AppNavbarItem.icon(
                    key: shareKey,
                    icon: AppIcons.share2,
                    semanticLabel: shareLabel,
                    onTap: () => showShareSheet(context, quizId),
                  ),
              ],
            ),
            Expanded(child: body),
          ],
        ),
      ),
    );
  }

  Widget _content(BuildContext context, WidgetRef ref, Quiz quiz) {
    final colors = context.colors;
    final args = (quizId: quizId, mode: mode, format: format);
    final setup = ref.watch(quizSetupControllerProvider(args));
    final controller = ref.read(quizSetupControllerProvider(args).notifier);
    final settings = setup.settings;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(gap),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _QuizCard(quiz: quiz),
                const SizedBox(height: gap),
                Padding(
                  padding: const EdgeInsets.all(_inset),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Semantics(
                        header: true,
                        child: Text(
                          modeHeading,
                          style: AppTypography.s1.copyWith(
                            color: colors.textPrimary,
                          ),
                        ),
                      ),
                      const SizedBox(height: AppSpacing.xxs),
                      Text(
                        modeSubheading,
                        style: AppTypography.b3.copyWith(
                          color: colors.textSecondary,
                        ),
                      ),
                      // In the Play hub's groups (D-37): Classic, Solo, With
                      // friends.
                      for (final group in GameGroup.values) ...[
                        const SizedBox(height: gap),
                        Text(
                          group.label,
                          key: groupKey(group),
                          style: AppTypography.b3.copyWith(
                            color: colors.textSecondary,
                          ),
                        ),
                        for (final mode in group.modes) ...[
                          const SizedBox(height: AppSpacing.xs),
                          QuizModeRow(
                            key: ValueKey('mode-${mode.name}'),
                            mode: mode,
                            selected: mode == setup.mode,
                            onTap: () => controller.selectMode(mode),
                          ),
                        ],
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: gap),
                if (setup.mode == GameMode.bossFight) ...[
                  _BossLevel(
                    quizId: quizId,
                    selected: setup.bossLevel,
                    onSelect: controller.setBossLevel,
                  ),
                  const SizedBox(height: gap),
                ],
                if (setup.mode == GameMode.streakRun) ...[
                  _PlayWith(
                    online: setup.streakOnline,
                    offLabel: streakSoloLabel,
                    keyOf: streakOnlineKey,
                    onSelect: controller.setStreakOnline,
                  ),
                  const SizedBox(height: gap),
                ],
                if (setup.mode == GameMode.summitClimb) ...[
                  _PlayWith(
                    online: setup.summitOnline,
                    offLabel: rushPracticeLabel,
                    keyOf: summitOnlineKey,
                    onSelect: controller.setSummitOnline,
                  ),
                  const SizedBox(height: gap),
                ],
                if (setup.mode == GameMode.standard) ...[
                  _FormatChips(
                    quizId: quizId,
                    selected: setup.format,
                    onSelect: controller.selectFormat,
                  ),
                  const SizedBox(height: gap),
                ],
                if (setup.mode == GameMode.semesterRush)
                  _RushSettings(setup: setup, controller: controller)
                else ...[
                  Semantics(
                    header: true,
                    child: Text(
                      'Game settings',
                      style: AppTypography.b2.copyWith(
                        color: colors.textPrimary,
                      ),
                    ),
                  ),
                  const SizedBox(height: gap),
                  AppToggleRow(
                    title: 'Ask before revealing answers',
                    caption: 'Try again before seeing the solution',
                    value: settings.askBeforeReveal,
                    onChanged: controller.setAskBeforeReveal,
                  ),
                  const SizedBox(height: gap),
                  AppToggleRow(
                    title: 'Student comments',
                    caption: 'Show class discussion after answering',
                    value: settings.showComments,
                    onChanged: controller.setShowComments,
                  ),
                  const SizedBox(height: gap),
                  AppToggleRow(
                    title: 'Timed practice',
                    caption: 'Add a timer to each question',
                    value: settings.timed,
                    onChanged: controller.setTimed,
                  ),
                ],
                if (setup.mode == GameMode.reviewerQuest) ...[
                  const SizedBox(height: gap),
                  const _Note(text: questNote),
                ],
                if (setup.mode == GameMode.bossFight) ...[
                  const SizedBox(height: gap),
                  const _Note(text: bossNote),
                ],
                if (setup.mode == GameMode.streakRun) ...[
                  const SizedBox(height: gap),
                  _Note(
                    text: setup.streakOnline ? streakRaceNote : streakSoloNote,
                  ),
                ],
                if (setup.mode == GameMode.summitClimb) ...[
                  const SizedBox(height: gap),
                  _Note(
                    text: setup.summitOnline
                        ? summitRoomNote
                        : summitPracticeNote,
                  ),
                ],
                if (setup.mode == GameMode.quizBattle) ...[
                  const SizedBox(height: gap),
                  const _Note(text: battleNote),
                ],
                if (setup.mode == GameMode.semesterRush) ...[
                  const SizedBox(height: gap),
                  _Note(text: setup.rushOnline ? rushNote : rushPracticeNote),
                ],
                if (setup.failed) ...[
                  const SizedBox(height: gap),
                  AppAlert(
                    title: setup.opensRoom
                        ? roomFailedTitle
                        : "Couldn't start the quiz",
                    message: 'Please check your connection and try again.',
                    tone: AppAlertTone.error,
                    icon: AppIcons.circleX,
                  ),
                ],
              ],
            ),
          ),
        ),
        Padding(
          padding: EdgeInsets.fromLTRB(
            gap + _inset,
            _inset,
            gap + _inset,
            _inset + gap + MediaQuery.paddingOf(context).bottom,
          ),
          child: AppButton(
            label: setup.opensRoom ? createRoomLabel : startLabel,
            expand: true,
            onPressed: setup.starting ? null : () => _start(context, ref, args),
          ),
        ),
      ],
    );
  }
}

/// The quiz at the top (frame 123, "Frame 1149"): a Sage tile, the title,
/// "ITE13 · 20 items · Mixed difficulty" and a pill per question type, on
/// Sage-50 (radius 16, padding 16).
class _QuizCard extends StatelessWidget {
  const _QuizCard({required this.quiz});

  final Quiz quiz;

  static const _tileSize = 40.0;
  static const _iconSize = 24.0;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final types = [
      for (final type in QuestionType.values)
        if (quiz.types.contains(type)) type,
    ];
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: const BoxDecoration(
        color: AppColors.sage50,
        borderRadius: BorderRadius.all(Radius.circular(AppRadii.md)),
      ),
      child: Row(
        children: [
          Container(
            width: _tileSize,
            height: _tileSize,
            alignment: Alignment.center,
            decoration: const BoxDecoration(
              color: AppColors.sage100,
              borderRadius: BorderRadius.all(Radius.circular(AppRadii.xs)),
            ),
            child: Icon(
              AppIcons.clipboardCheck,
              size: _iconSize,
              color: colors.iconSecondaryAccent,
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  quiz.title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.s1.copyWith(color: colors.textPrimary),
                ),
                Text(
                  '${quiz.classCode} · ${countNoun(quiz.questionCount, 'item')}'
                  ' · ${quiz.difficulty.label} difficulty',
                  style: AppTypography.c1.copyWith(
                    color: colors.textSecondaryAccent,
                  ),
                ),
                if (types.isNotEmpty) ...[
                  const SizedBox(height: AppSpacing.xs),
                  Wrap(
                    spacing: AppSpacing.sm,
                    runSpacing: AppSpacing.xxs,
                    children: [
                      for (final type in types) QuizPill(label: type.label),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Standard's question types (D-37): a choice chip per [QuizFormat] with
/// how many questions it asks; a type the quiz can't ask is greyed out.
class _FormatChips extends ConsumerWidget {
  const _FormatChips({
    required this.quizId,
    required this.selected,
    required this.onSelect,
  });

  final String quizId;
  final QuizFormat selected;
  final ValueChanged<QuizFormat> onSelect;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.colors;
    final counts = ref.watch(quizFormatCountsProvider(quizId)).value;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          header: true,
          child: Text(
            QuizSetupScreen.formatHeading,
            style: AppTypography.b2.copyWith(color: colors.textPrimary),
          ),
        ),
        const SizedBox(height: QuizSetupScreen.gap),
        Wrap(
          spacing: AppSpacing.xs,
          runSpacing: AppSpacing.xs,
          children: [
            for (final format in QuizFormat.values)
              AppChip.choice(
                key: QuizSetupScreen.formatKey(format),
                label: QuizSetupScreen.formatLabelOf(format, counts?[format]),
                selected: selected == format,
                onSelected: counts?[format] == 0
                    ? null
                    : (_) => onSelect(format),
              ),
          ],
        ),
      ],
    );
  }
}

/// Boss Fight's level (D-37): Easy, Normal and Hard chips, and the
/// Streak Run's "Play with" (D-37): a race with friends online, or a
/// solo run.
/// "Play with": friends online, or [offLabel] (a solo run, computer
/// classmates).
class _PlayWith extends StatelessWidget {
  const _PlayWith({
    required this.online,
    required this.offLabel,
    required this.keyOf,
    required this.onSelect,
  });

  final bool online;
  final String offLabel;
  final Key Function({required bool online}) keyOf;
  final ValueChanged<bool> onSelect;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Padding(
        padding: const EdgeInsets.only(bottom: AppSpacing.xs),
        child: Text(
          QuizSetupScreen.rushPlayWithLabel,
          style: AppTypography.b3.copyWith(color: context.colors.textSecondary),
        ),
      ),
      Wrap(
        spacing: AppSpacing.xs,
        runSpacing: AppSpacing.xs,
        children: [
          for (final choice in const [true, false])
            AppChip.choice(
              key: keyOf(online: choice),
              label: choice ? QuizSetupScreen.rushOnlineLabel : offLabel,
              selected: online == choice,
              onSelected: (_) => onSelect(choice),
            ),
        ],
      ),
    ],
  );
}

/// enemies' hearts in all at the chosen one once the questions are in.
class _BossLevel extends ConsumerWidget {
  const _BossLevel({
    required this.quizId,
    required this.selected,
    required this.onSelect,
  });

  final String quizId;
  final BossFightLevel selected;
  final ValueChanged<BossFightLevel> onSelect;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.colors;
    final hearts = ref.watch(bossFightHeartsProvider(quizId)).value?[selected];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          header: true,
          child: Text(
            QuizSetupScreen.bossLevelHeading,
            style: AppTypography.b2.copyWith(color: colors.textPrimary),
          ),
        ),
        const SizedBox(height: QuizSetupScreen.gap),
        Wrap(
          spacing: AppSpacing.xs,
          runSpacing: AppSpacing.xs,
          children: [
            for (final level in BossFightLevel.values)
              AppChip.choice(
                key: QuizSetupScreen.bossLevelKey(level),
                label: level.label,
                selected: selected == level,
                onSelected: (_) => onSelect(level),
              ),
          ],
        ),
        if (hearts != null && hearts > 0) ...[
          const SizedBox(height: AppSpacing.xs),
          Text(
            QuizSetupScreen.bossHeartsOf(hearts),
            style: AppTypography.b3.copyWith(color: colors.textSecondary),
          ),
        ],
      ],
    );
  }
}

/// Semester Rush's match settings (D-34): the length, how many computer
/// classmates play, and their level, each a row of choice chips.
class _RushSettings extends StatelessWidget {
  const _RushSettings({required this.setup, required this.controller});

  final QuizSetupState setup;
  final QuizSetupController controller;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    Widget label(String text) => Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.xs),
      child: Text(
        text,
        style: AppTypography.b3.copyWith(color: colors.textSecondary),
      ),
    );
    Widget chips(List<Widget> children) => Wrap(
      spacing: AppSpacing.xs,
      runSpacing: AppSpacing.xs,
      children: children,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          header: true,
          child: Text(
            QuizSetupScreen.rushHeading,
            style: AppTypography.b2.copyWith(color: colors.textPrimary),
          ),
        ),
        const SizedBox(height: QuizSetupScreen.gap),
        label(QuizSetupScreen.rushPlayWithLabel),
        chips([
          for (final online in const [true, false])
            AppChip.choice(
              key: QuizSetupScreen.rushOnlineKey(online: online),
              label: online
                  ? QuizSetupScreen.rushOnlineLabel
                  : QuizSetupScreen.rushPracticeLabel,
              selected: setup.rushOnline == online,
              onSelected: (_) => controller.setRushOnline(online),
            ),
        ]),
        const SizedBox(height: QuizSetupScreen.gap),
        label(QuizSetupScreen.rushLengthLabel),
        chips([
          for (final length in RushLength.values)
            AppChip.choice(
              key: QuizSetupScreen.rushLengthKey(length),
              label: QuizSetupScreen.rushLengthOf(length),
              selected: setup.rushLength == length,
              onSelected: (_) => controller.setRushLength(length),
            ),
        ]),
        if (!setup.rushOnline) ...[
          const SizedBox(height: QuizSetupScreen.gap),
          label(QuizSetupScreen.rushClassmatesLabel),
          chips([
            for (
              var n = RushRules.minPlayers - 1;
              n <= RushRules.maxPlayers - 1;
              n++
            )
              AppChip.choice(
                key: QuizSetupScreen.rushClassmatesKey(n),
                label: '$n',
                selected: setup.rushClassmates == n,
                onSelected: (_) => controller.setRushClassmates(n),
              ),
          ]),
          const SizedBox(height: QuizSetupScreen.gap),
          label(QuizSetupScreen.rushLevelLabel),
          chips([
            for (final level in RushLevel.values)
              AppChip.choice(
                key: QuizSetupScreen.rushLevelKey(level),
                label: level.label,
                selected: setup.rushLevel == level,
                onSelected: (_) => controller.setRushLevel(level),
              ),
          ]),
        ],
      ],
    );
  }
}

/// The note under the settings (frame 123, "Frame 1173"): an info icon and C3
/// text on Sage-50 (radius 16, padding 12).
class _Note extends StatelessWidget {
  const _Note({required this.text});

  final String text;

  static const _iconSize = 16.0;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.sm),
      decoration: const BoxDecoration(
        color: AppColors.sage50,
        borderRadius: BorderRadius.all(Radius.circular(AppRadii.md)),
      ),
      child: Row(
        children: [
          const Icon(AppIcons.info, size: _iconSize, color: AppColors.sage300),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Text(
              text,
              style: AppTypography.c3.copyWith(color: AppColors.sage900),
            ),
          ),
        ],
      ),
    );
  }
}
