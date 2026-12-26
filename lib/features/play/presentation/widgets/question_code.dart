import 'package:flutter/material.dart';

import '../../../../core/code/code_language.dart';
import '../../../../core/widgets/display/app_code_block.dart';
import '../../../../data/models/quiz.dart';

/// The code a question asks about (D-50), as an [AppCodeBlock] under its
/// prompt; nothing when the question has none.
///
/// [compact] is for the game modes, where room is short: the small code
/// size, at most [compactMaxHeight] tall (about 8 lines), scrolling inside
/// beyond that. Otherwise the regular size, as tall as the code.
class QuestionCode extends StatelessWidget {
  const QuestionCode({super.key, required this.question, this.compact = false});

  final Question question;
  final bool compact;

  /// Marks the block, for tests.
  static const blockKey = ValueKey('question-code');

  /// The tallest the code of a compact block grows: 8 lines of Code/Small
  /// (18) and its padding (8 above and below).
  static const compactMaxHeight = 8 * 18.0 + 2 * 8.0;

  /// Whether [question] has code to show.
  static bool has(Question question) =>
      question.code?.trim().isNotEmpty ?? false;

  @override
  Widget build(BuildContext context) {
    if (!has(question)) return const SizedBox.shrink();
    return AppCodeBlock(
      key: blockKey,
      code: question.code!,
      language: CodeLanguage.fromName(question.codeLanguage),
      size: compact ? AppCodeBlockSize.compact : AppCodeBlockSize.regular,
      maxHeight: compact ? compactMaxHeight : null,
    );
  }
}
