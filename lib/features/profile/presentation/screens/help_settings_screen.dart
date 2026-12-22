import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/assets/app_icons.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radii.dart';
import '../../../../core/theme/app_semantic_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/buttons/app_button.dart';
import '../../../../core/widgets/feedback/app_alert.dart';
import '../../../../core/widgets/layout/app_tap_target.dart';
import '../../../../core/widgets/selection/app_chip.dart';
import '../../../../data/models/support.dart';
import '../../../create/presentation/widgets/manual_quiz_field_row.dart';
import '../../application/help_controller.dart';
import '../widgets/settings_page.dart';

/// Settings → Help and feedback (GAP-74, `/profile/settings/help`, no
/// frame): common questions that open in place, how to report a wrong
/// answer, and a message to the team (a topic chip and the text, at least
/// ten characters). A sent message clears the field and shows a thank-you;
/// a failed one keeps the text and shows an alert.
class HelpSettingsScreen extends ConsumerStatefulWidget {
  const HelpSettingsScreen({super.key});

  static const title = 'Help and feedback';
  static const faqTitle = 'Common questions';
  static const reportTitle = 'Report a wrong answer';
  static const reportLine =
      'Pick "A wrong answer" below and name the quiz or deck, the question '
      'and what the right answer should be. We check it and fix it for '
      'everyone.';
  static const feedbackTitle = 'Send us a message';
  static const feedbackLine = 'We read every message.';
  static const messageLabel = 'Your message';
  static const messageHint = 'What happened, or what would help?';
  static const sendLabel = 'Send';
  static const sentTitle = 'Thanks! Your message is on its way.';
  static const maxMessageLength = 500;

  static const messageKey = Key('help-message');
  static const sendKey = Key('help-send');
  static Key topicKeyOf(FeedbackTopic topic) => ValueKey('help-topic-$topic');
  static Key faqKeyOf(int index) => ValueKey('help-faq-$index');

  /// The common questions and their answers.
  static const faqs = <(String, String)>[
    (
      'How do I join a class?',
      'On Home, tap Join a class and type the code your teacher gave you, '
          'or scan the class QR.',
    ),
    (
      'Where do the questions I miss go?',
      'Every question you miss lands in the Mistake Bank on Play. Practise '
          'the ones that are due until they stick.',
    ),
    (
      'What are Talons for?',
      'Talons pay for the AI tools, like turning your notes into a quiz. '
          'They come only with Premium or a purchase; games give study '
          'points instead.',
    ),
    (
      'Can I study without data?',
      'Yes. Download a class or reviewer from Study → Downloads and open it '
          'offline.',
    ),
    (
      'Why does my name look different on rankings?',
      'You choose how you show: your display name, a nickname or anonymous. '
          'Change it in Settings → Privacy and data.',
    ),
  ];

  @override
  ConsumerState<HelpSettingsScreen> createState() => _HelpSettingsState();
}

class _HelpSettingsState extends ConsumerState<HelpSettingsScreen> {
  final _message = TextEditingController();

  @override
  void dispose() {
    _message.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    FocusScope.of(context).unfocus();
    final sent = await ref.read(helpProvider.notifier).send();
    if (sent && mounted) _message.clear();
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(helpProvider);
    final help = ref.read(helpProvider.notifier);
    final colors = context.colors;
    final failure = state.failure;
    return SettingsPage<HelpState>(
      title: HelpSettingsScreen.title,
      view: AsyncData(state),
      onRetry: () {},
      content: (state) => [
        const SettingsGroupTitle(title: HelpSettingsScreen.faqTitle),
        for (final (i, (question, answer)) in HelpSettingsScreen.faqs.indexed)
          Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.xs),
            child: _FaqItem(
              key: HelpSettingsScreen.faqKeyOf(i),
              question: question,
              answer: answer,
            ),
          ),
        const SizedBox(height: AppSpacing.md),
        const SettingsGroupTitle(
          title: HelpSettingsScreen.reportTitle,
          line: HelpSettingsScreen.reportLine,
        ),
        const SizedBox(height: AppSpacing.md),
        const SettingsGroupTitle(
          title: HelpSettingsScreen.feedbackTitle,
          line: HelpSettingsScreen.feedbackLine,
        ),
        Wrap(
          spacing: AppSpacing.xs,
          runSpacing: AppSpacing.xs,
          children: [
            for (final topic in FeedbackTopic.values)
              AppChip.choice(
                key: HelpSettingsScreen.topicKeyOf(topic),
                label: topic.label,
                selected: topic == state.topic,
                onSelected: (_) => help.setTopic(topic),
                style: AppChipStyle.neutral,
              ),
          ],
        ),
        const SizedBox(height: AppSpacing.sm),
        ManualQuizFieldRow(
          key: HelpSettingsScreen.messageKey,
          label: HelpSettingsScreen.messageLabel,
          hint: HelpSettingsScreen.messageHint,
          controller: _message,
          onChanged: help.setMessage,
          multiline: true,
          minLines: 4,
          textStyle: AppTypography.b3.copyWith(color: colors.textPrimary),
          errorText: state.messageError,
          inputFormatters: [
            LengthLimitingTextInputFormatter(
              HelpSettingsScreen.maxMessageLength,
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.md),
        if (state.sent) ...[
          const AppAlert(
            title: HelpSettingsScreen.sentTitle,
            tone: AppAlertTone.success,
          ),
          const SizedBox(height: AppSpacing.md),
        ],
        if (failure != null) ...[
          AppAlert(
            title: failure,
            tone: AppAlertTone.error,
            onClose: help.dismissFailure,
          ),
          const SizedBox(height: AppSpacing.md),
        ],
        AppButton(
          key: HelpSettingsScreen.sendKey,
          label: HelpSettingsScreen.sendLabel,
          expand: true,
          onPressed: state.sending ? null : _send,
        ),
      ],
    );
  }
}

/// A common question on a Grey-50 card, radius 16; a tap shows or hides
/// its answer under it (no animation, so Reduce motion has nothing to stop).
class _FaqItem extends StatefulWidget {
  const _FaqItem({super.key, required this.question, required this.answer});

  final String question;
  final String answer;

  @override
  State<_FaqItem> createState() => _FaqItemState();
}

class _FaqItemState extends State<_FaqItem> {
  static const _iconSize = 20.0;

  bool _open = false;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    void toggle() => setState(() => _open = !_open);
    // One node: the question (and answer) as the label of an expandable
    // button.
    return MergeSemantics(
      child: Semantics(
        button: true,
        expanded: _open,
        onTap: toggle,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          excludeFromSemantics: true,
          onTap: toggle,
          child: DecoratedBox(
            decoration: const BoxDecoration(
              color: AppColors.grey50,
              borderRadius: BorderRadius.all(Radius.circular(AppRadii.md)),
            ),
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.sm),
              child: AppTapTarget(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            widget.question,
                            style: AppTypography.s2.copyWith(
                              color: colors.textPrimary,
                            ),
                          ),
                        ),
                        const SizedBox(width: AppSpacing.xs),
                        Icon(
                          _open ? AppIcons.chevronUp : AppIcons.chevronDown,
                          size: _iconSize,
                          color: colors.textSecondary,
                        ),
                      ],
                    ),
                    if (_open) ...[
                      const SizedBox(height: AppSpacing.xs),
                      Text(
                        widget.answer,
                        style: AppTypography.b4.copyWith(
                          color: colors.textSecondary,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
