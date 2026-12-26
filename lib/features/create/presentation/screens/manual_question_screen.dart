import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/assets/app_icons.dart';
import '../../../../core/router/routes.dart';
import '../../../../core/theme/app_semantic_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/buttons/app_button.dart';
import '../../../../core/widgets/display/app_status_card.dart';
import '../../../../core/widgets/feedback/app_loader.dart';
import '../../../../core/widgets/feedback/empty_state.dart';
import '../../../../core/widgets/feedback/error_state.dart';
import '../../../../core/widgets/layout/status_scaffold.dart';
import '../../../../core/widgets/selection/app_chip.dart';
import '../../../../data/models/create.dart';
import '../../application/manual_quiz_controller.dart';
import '../widgets/code_entry_field.dart';
import '../widgets/manual_quiz_field_row.dart';

/// The page of one question of the manual quiz builder (D-41, no frame,
/// INC-113; `/create/manual/question/:number`, or under
/// `/create/manual/edit/:quizId`), from a question of the editor (CP1) or
/// "Add question".
///
/// A status page: a Sage card ("QUESTION 2 OF 5", the type, what to write,
/// the pen), "Question type" chips (multiple choice, true or false,
/// identification, fill in the blank), then the type's fields written in
/// place: the question (a statement, a sentence with ____), the correct
/// answer and up to three wrong choices, True/False chips, or the answer to
/// type; "Insert blank" for a fill-in sentence; an optional explanation.
/// "Add code" under the question (D-50, no frame) opens a code block
/// ([CodeEntryField]: the language and the code) the question asks about;
/// its remove button takes the code out again.
/// What is still missing shows under the fields. "Done" (back to the
/// editor) over "Remove question".
///
/// Every change goes to the builder at once, so the editor's list follows.
/// A question left blank is dropped as the page closes. A number with no
/// question (a stale link) says so, with "Back to quiz".
class ManualQuestionScreen extends ConsumerStatefulWidget {
  const ManualQuestionScreen({super.key, this.quizId, required this.number});

  /// The manual quiz being edited; null for a new one.
  final String? quizId;

  /// 1-based.
  final int number;

  static const title = 'Manual quiz question';
  static const typeLabel = 'Question type';
  static const doneLabel = 'Done';
  static const removeLabel = 'Remove question';
  static const insertBlankLabel = 'Insert blank';
  static const explanationLabel = 'Explanation (optional)';
  static const explanationHint = 'Why the answer is right';
  static const correctLabel = 'Correct answer';
  static const correctHint = 'The right answer';
  static const typedAnswerHint = 'A word or a few words';
  static const addCodeLabel = 'Add code';
  static const removeCodeLabel = 'Remove code';

  /// "Wrong choice 1", "Wrong choice 2 (optional)", …: the first is needed.
  static String wrongLabelOf(int index) =>
      index == 0 ? 'Wrong choice 1' : 'Wrong choice ${index + 1} (optional)';
  static const wrongHint = 'A believable wrong answer';

  /// Shown for a number with no question. Provisional.
  static const missingTitle = 'Question not found';
  static const missingMessage = 'It may have been removed from the quiz.';
  static const backLabel = 'Back to quiz';

  /// "QUESTION 2 OF 5".
  static String eyebrowOf(int number, int total) =>
      'QUESTION $number OF $total';

  /// What the card says to write for each type.
  static String guideOf(QuestionType type) => switch (type) {
    QuestionType.multipleChoice =>
      'Write the question, the correct answer and up to three wrong choices.',
    QuestionType.trueOrFalse =>
      'Write a statement, then mark whether it is true or false.',
    QuestionType.identification =>
      'Write the question. Players type the answer, so keep it short.',
    QuestionType.fillInTheBlanks =>
      'Write a sentence with ____ where the missing word goes.',
  };

  /// The label of the question's own field.
  static String promptLabelOf(QuestionType type) => switch (type) {
    QuestionType.multipleChoice || QuestionType.identification => 'Question',
    QuestionType.trueOrFalse => 'Statement',
    QuestionType.fillInTheBlanks => 'Sentence',
  };

  static String promptHintOf(QuestionType type) => switch (type) {
    QuestionType.multipleChoice ||
    QuestionType.identification => 'Write your question',
    QuestionType.trueOrFalse => 'A statement that is true or false',
    QuestionType.fillInTheBlanks => 'Binary uses the digits 0 and ____.',
  };

  /// The label of the answer to type.
  static String answerLabelOf(QuestionType type) =>
      type == QuestionType.fillInTheBlanks ? 'Missing word' : 'Answer';

  static const answerLabel = 'Answer';

  static const promptKey = ValueKey('manual-question-prompt');
  static const answerKey = ValueKey('manual-question-answer');
  static const explanationKey = ValueKey('manual-question-explanation');
  static const addCodeKey = ValueKey('manual-question-add-code');
  static const codeKey = ValueKey('manual-question-code');
  static const codeLanguageKey = ValueKey('manual-question-code-language');
  static const removeCodeKey = ValueKey('manual-question-remove-code');
  static ValueKey<String> wrongKeyOf(int index) =>
      ValueKey('manual-question-wrong-$index');

  @override
  ConsumerState<ManualQuestionScreen> createState() =>
      _ManualQuestionScreenState();
}

class _ManualQuestionScreenState extends ConsumerState<ManualQuestionScreen> {
  int get _index => widget.number - 1;

  /// The question as this page has it: set from the builder once loaded,
  /// then from each edit. The page draws this, so removing the question
  /// does not show the next one while the page closes.
  ManualQuestion? _question;
  int _total = 0;
  bool _removed = false;

  final _prompt = TextEditingController();
  final _answer = TextEditingController();
  final _explanation = TextEditingController();
  final _code = TextEditingController();
  final _codeFocus = FocusNode();

  /// The code block is open: the question has code, or "Add code" was
  /// tapped.
  var _codeOpen = false;
  final _wrong = List.generate(
    ManualQuestion.maxWrongChoices,
    (_) => TextEditingController(),
  );

  ManualQuizController get _controller =>
      ref.read(manualQuizControllerProvider(widget.quizId).notifier);

  @override
  void dispose() {
    for (final c in [_prompt, _answer, _explanation, _code, ..._wrong]) {
      c.dispose();
    }
    _codeFocus.dispose();
    super.dispose();
  }

  void _start(ManualQuestion question) {
    _question = question;
    _prompt.text = question.prompt;
    _answer.text = question.answer;
    _explanation.text = question.explanation;
    _code.text = question.code;
    _codeOpen = question.hasCode;
    for (final (i, c) in _wrong.indexed) {
      c.text = i < question.wrongChoices.length ? question.wrongChoices[i] : '';
    }
  }

  void _edit(ManualQuestion Function(ManualQuestion) change) {
    final question = _question;
    if (question == null || _removed) return;
    final next = change(question);
    setState(() => _question = next);
    _controller.updateQuestion(_index, next);
  }

  List<String> get _wrongTexts => [for (final c in _wrong) c.text];

  void _insertBlank() {
    final text = _prompt.text;
    final selection = _prompt.selection;
    final start = selection.isValid ? selection.start : text.length;
    final end = selection.isValid ? selection.end : text.length;
    final before = text.substring(0, start);
    final after = text.substring(end);
    final lead = before.isEmpty || before.endsWith(' ') ? '' : ' ';
    final trail = after.isEmpty || after.startsWith(RegExp(r'[\s.,!?;:]'))
        ? ''
        : ' ';
    final insert = '$lead${ManualQuestion.blank}$trail';
    _prompt.value = TextEditingValue(
      text: '$before$insert$after',
      selection: TextSelection.collapsed(offset: start + insert.length),
    );
    _edit((q) => q.copyWith(prompt: _prompt.text));
  }

  void _openCode() {
    setState(() => _codeOpen = true);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _codeFocus.requestFocus();
    });
  }

  void _removeCode() {
    FocusScope.of(context).unfocus();
    _code.clear();
    _codeOpen = false;
    _edit((q) => q.copyWith(code: '', codeLanguage: ''));
  }

  void _close() {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(Routes.manualQuizOf(widget.quizId));
    }
  }

  void _remove() {
    FocusScope.of(context).unfocus();
    _removed = true;
    _controller.removeQuestion(_index);
    _close();
  }

  @override
  Widget build(BuildContext context) {
    final async = ref.watch(manualQuizControllerProvider(widget.quizId));
    final state = async.value;
    if (_question == null && state != null) {
      _total = state.questions.length;
      if (_index >= 0 && _index < _total) _start(state.questions[_index]);
    }
    if (!_removed && state != null) _total = state.questions.length;

    final question = _question;
    if (question == null) {
      final Widget card;
      if (state != null) {
        card = const EmptyState(
          title: ManualQuestionScreen.missingTitle,
          message: ManualQuestionScreen.missingMessage,
        );
      } else if (async.hasError && !async.isLoading) {
        card = ErrorState(
          onRetry: () =>
              ref.invalidate(manualQuizControllerProvider(widget.quizId)),
        );
      } else {
        card = const Padding(
          padding: EdgeInsets.all(AppSpacing.xl),
          child: Center(child: AppLoader()),
        );
      }
      return StatusScaffold(
        title: ManualQuestionScreen.title,
        onBack: _close,
        card: card,
        primaryLabel: state == null ? null : ManualQuestionScreen.backLabel,
        onPrimary: state == null
            ? null
            : () => context.go(Routes.manualQuizOf(widget.quizId)),
      );
    }

    return PopScope(
      onPopInvokedWithResult: (didPop, _) {
        if (didPop && !_removed) _controller.dropIfBlank(_index);
      },
      child: Scaffold(
        backgroundColor: context.colors.surfaceWhite,
        body: StatusScaffold(
          title: ManualQuestionScreen.title,
          onBack: _close,
          card: AppStatusCard(
            eyebrow: ManualQuestionScreen.eyebrowOf(widget.number, _total),
            title: question.type.label,
            body: ManualQuestionScreen.guideOf(question.type),
            icon: AppIcons.penLine,
          ),
          primaryLabel: ManualQuestionScreen.doneLabel,
          onPrimary: _close,
          secondaryLabel: ManualQuestionScreen.removeLabel,
          onSecondary: _remove,
          children: _fields(question),
        ),
      ),
    );
  }

  List<Widget> _fields(ManualQuestion question) {
    final type = question.type;
    final issue = question.isBlank ? null : question.issue;
    return [
      _Choices(
        label: ManualQuestionScreen.typeLabel,
        children: [
          for (final t in QuestionType.values)
            AppChip.choice(
              key: ValueKey(t),
              label: t.label,
              selected: t == type,
              onSelected: (_) => _edit((q) => q.copyWith(type: t)),
            ),
        ],
      ),
      ManualQuizFieldRow(
        key: ManualQuestionScreen.promptKey,
        label: ManualQuestionScreen.promptLabelOf(type),
        hint: ManualQuestionScreen.promptHintOf(type),
        controller: _prompt,
        onChanged: (text) => _edit((q) => q.copyWith(prompt: text)),
      ),
      if (type == QuestionType.fillInTheBlanks)
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: AppButton(
            label: ManualQuestionScreen.insertBlankLabel,
            leadingIcon: AppIcons.plus,
            onPressed: _insertBlank,
            size: AppButtonSize.small,
            style: AppButtonStyle.outline,
          ),
        ),
      if (_codeOpen)
        CodeEntryField(
          key: ManualQuestionScreen.codeKey,
          controller: _code,
          focusNode: _codeFocus,
          language: question.codeLanguage,
          onCode: (code) => _edit((q) => q.copyWith(code: code)),
          onLanguage: (l) => _edit((q) => q.copyWith(codeLanguage: l)),
          languageKey: ManualQuestionScreen.codeLanguageKey,
          removeKey: ManualQuestionScreen.removeCodeKey,
          removeLabel: ManualQuestionScreen.removeCodeLabel,
          onRemove: _removeCode,
        )
      else
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: AppButton(
            key: ManualQuestionScreen.addCodeKey,
            label: ManualQuestionScreen.addCodeLabel,
            leadingIcon: AppIcons.codeXml,
            onPressed: _openCode,
            size: AppButtonSize.small,
            style: AppButtonStyle.outline,
          ),
        ),
      ...switch (type) {
        QuestionType.multipleChoice => [
          ManualQuizFieldRow(
            key: ManualQuestionScreen.answerKey,
            label: ManualQuestionScreen.correctLabel,
            hint: ManualQuestionScreen.correctHint,
            controller: _answer,
            onChanged: (text) => _edit((q) => q.copyWith(answer: text)),
          ),
          for (var i = 0; i < _wrong.length; i++)
            ManualQuizFieldRow(
              key: ManualQuestionScreen.wrongKeyOf(i),
              label: ManualQuestionScreen.wrongLabelOf(i),
              hint: ManualQuestionScreen.wrongHint,
              controller: _wrong[i],
              onChanged: (_) =>
                  _edit((q) => q.copyWith(wrongChoices: _wrongTexts)),
            ),
        ],
        QuestionType.trueOrFalse => [
          _Choices(
            label: ManualQuestionScreen.answerLabel,
            children: [
              for (final value in [true, false])
                AppChip.choice(
                  key: ValueKey('manual-question-$value'),
                  label: value
                      ? ManualQuestion.trueLabel
                      : ManualQuestion.falseLabel,
                  selected: question.isTrue == value,
                  onSelected: (_) => _edit((q) => q.copyWith(isTrue: value)),
                ),
            ],
          ),
        ],
        QuestionType.identification || QuestionType.fillInTheBlanks => [
          ManualQuizFieldRow(
            key: ManualQuestionScreen.answerKey,
            label: ManualQuestionScreen.answerLabelOf(type),
            hint: ManualQuestionScreen.typedAnswerHint,
            controller: _answer,
            onChanged: (text) => _edit((q) => q.copyWith(answer: text)),
          ),
        ],
      },
      ManualQuizFieldRow(
        key: ManualQuestionScreen.explanationKey,
        label: ManualQuestionScreen.explanationLabel,
        hint: ManualQuestionScreen.explanationHint,
        controller: _explanation,
        onChanged: (text) => _edit((q) => q.copyWith(explanation: text)),
        textInputAction: TextInputAction.done,
      ),
      if (issue != null) _Issue(issue.message),
    ];
  }
}

/// A label (S2) over a row of choice chips that wraps.
class _Choices extends StatelessWidget {
  const _Choices({required this.label, required this.children});

  final String label;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        label,
        style: AppTypography.s2.copyWith(color: context.colors.textPrimary),
      ),
      const SizedBox(height: AppSpacing.xs),
      Wrap(
        spacing: AppSpacing.xs,
        runSpacing: AppSpacing.xs,
        children: children,
      ),
    ],
  );
}

/// What the question still needs: the warning glyph and the message.
class _Issue extends StatelessWidget {
  const _Issue(this.message);

  final String message;

  static const _iconSize = 16.0;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Row(
      children: [
        Icon(
          AppIcons.triangleAlert,
          size: _iconSize,
          color: colors.iconWarning,
        ),
        const SizedBox(width: AppSpacing.xs),
        Expanded(
          child: Text(
            message,
            style: AppTypography.c1.copyWith(color: colors.textWarning),
          ),
        ),
      ],
    );
  }
}
