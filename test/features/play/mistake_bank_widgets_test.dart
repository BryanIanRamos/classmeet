import 'package:classmeet/core/assets/app_icons.dart';
import 'package:classmeet/core/theme/app_colors.dart';
import 'package:classmeet/core/theme/app_radii.dart';
import 'package:classmeet/core/theme/app_theme.dart';
import 'package:classmeet/core/theme/app_typography.dart';
import 'package:classmeet/core/widgets/display/app_card.dart';
import 'package:classmeet/core/widgets/feedback/app_progress_bar.dart';
import 'package:classmeet/core/widgets/selection/app_chip.dart';
import 'package:classmeet/data/models/mistake.dart';
import 'package:classmeet/features/play/presentation/widgets/mistake_class_filter.dart';
import 'package:classmeet/features/play/presentation/widgets/mistake_row.dart';
import 'package:classmeet/features/play/presentation/widgets/mistake_summary_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart' show RenderParagraph;
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/app_fonts.dart';
import 'mistake_bank_test_helpers.dart';

/// Puts [child] at the top left of a page [width] wide, under the real theme.
Future<void> _pump(
  WidgetTester tester,
  Widget child, {
  double width = 396,
  double textScale = 1,
}) async {
  if (textScale != 1) setTextScale(tester, textScale);
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.light,
      home: Scaffold(
        body: Align(
          alignment: Alignment.topLeft,
          child: SizedBox(width: width, child: child),
        ),
      ),
    ),
  );
}

/// The style of the one text [text] on screen.
TextStyle _style(WidgetTester tester, String text) =>
    tester.widget<Text>(find.text(text)).style!;

/// Expects [style] to be [token] in size, line height, weight and family, in
/// [color].
void _expectToken(TextStyle style, TextStyle token, Color color) {
  expect(style.fontSize, token.fontSize);
  expect(style.height, token.height);
  expect(style.fontWeight, token.fontWeight);
  expect(style.fontFamily, token.fontFamily);
  expect(style.color, color);
}

MistakeClassFilter _filter({
  List<String> classCodes = sampleClassCodes,
  String? selected,
  ValueChanged<String?>? onSelected,
}) => MistakeClassFilter(
  classCodes: classCodes,
  selected: selected,
  onSelected: onSelected ?? (_) {},
);

Finder _chip(String? code) => find.byKey(MistakeClassFilter.chipKey(code));

bool _scrolls() => find
    .descendant(
      of: find.byType(MistakeClassFilter),
      matching: find.byType(SingleChildScrollView),
    )
    .evaluate()
    .isNotEmpty;

void main() {
  // Real type, so label widths and line heights are the shipped ones.
  setUpAll(loadAppFonts);

  group('MistakeClassFilter', () {
    testWidgets('has All first, then a chip per class, 36 high', (
      tester,
    ) async {
      await _pump(tester, _filter());
      final labels = [
        for (final chip in tester.widgetList<AppChip>(find.byType(AppChip)))
          chip.label,
      ];
      expect(labels, ['All', ...sampleClassCodes]);
      expect(tester.getSize(find.byType(MistakeClassFilter)).height, 36);
      for (final code in [null, ...sampleClassCodes]) {
        expect(tester.getSize(_chip(code)).height, 36);
      }
      expect(MistakeClassFilter.height, 36, reason: 'spec 127: 36');
    });

    testWidgets('chips are neutral choice chips, the chosen one filled', (
      tester,
    ) async {
      await _pump(tester, _filter(selected: 'CSC126'));
      for (final chip in tester.widgetList<AppChip>(find.byType(AppChip))) {
        expect(chip.kind, AppChipKind.choice);
        expect(chip.style, AppChipStyle.neutral);
        expect(chip.selected, chip.label == 'CSC126', reason: chip.label);
      }
    });

    testWidgets('shares the width equally, 16 apart, when the labels fit', (
      tester,
    ) async {
      await _pump(tester, _filter());
      const near = 0.5;
      final rects = [
        for (final code in [null, ...sampleClassCodes])
          tester.getRect(_chip(code)),
      ];
      expect(rects.first.left, closeTo(0, near));
      expect(rects.last.right, closeTo(396, near));
      for (var i = 0; i < rects.length; i++) {
        expect(rects[i].width, closeTo((396 - 3 * 16) / 4, near), reason: '$i');
        if (i > 0) {
          expect(rects[i].left - rects[i - 1].right, closeTo(16, near));
        }
      }
      expect(_scrolls(), isFalse);
    });

    testWidgets('one class makes two equal chips', (tester) async {
      await _pump(tester, _filter(classCodes: const ['ITE13']));
      expect(tester.getSize(_chip(null)).width, closeTo((396 - 16) / 2, 0.5));
      expect(
        tester.getSize(_chip('ITE13')).width,
        closeTo((396 - 16) / 2, 0.5),
      );
    });

    testWidgets('no class leaves All alone, across the width', (tester) async {
      await _pump(tester, _filter(classCodes: const []));
      expect(tester.getSize(_chip(null)).width, closeTo(396, 0.5));
    });

    testWidgets('narrower, shares the width by the labels, 8 apart', (
      tester,
    ) async {
      await _pump(tester, _filter(), width: 328);
      const near = 0.5;
      final rects = {
        for (final code in [null, ...sampleClassCodes])
          code: tester.getRect(_chip(code)),
      };
      expect(rects[null]!.left, closeTo(0, near));
      expect(rects['IS109']!.right, closeTo(328, near));
      final order = [null, ...sampleClassCodes];
      for (var i = 1; i < order.length; i++) {
        expect(
          rects[order[i]]!.left - rects[order[i - 1]]!.right,
          closeTo(8, near),
        );
      }
      // Longer label, wider chip; each is as wide as its label needs.
      expect(rects['CSC126']!.width, greaterThan(rects['IS109']!.width));
      expect(rects['IS109']!.width, greaterThan(rects['ITE13']!.width));
      expect(rects['ITE13']!.width, greaterThan(rects[null]!.width));
      expect(_scrolls(), isFalse);
      final context = tester.element(find.byType(MistakeClassFilter));
      for (final code in sampleClassCodes) {
        expect(
          rects[code]!.width,
          greaterThanOrEqualTo(
            MistakeClassFilter.chipWidth(context, code) - near,
          ),
          reason: '$code is not cut',
        );
      }
    });

    testWidgets('narrower still, keeps the label widths and scrolls', (
      tester,
    ) async {
      await _pump(tester, _filter(), width: 260);
      expect(_scrolls(), isTrue);
      final context = tester.element(find.byType(MistakeClassFilter));
      var left = 0.0;
      for (final code in [null, ...sampleClassCodes]) {
        final rect = tester.getRect(_chip(code));
        expect(
          rect.left,
          closeTo(left, 0.5),
          reason: '$code, 8 after the last',
        );
        expect(
          rect.width,
          closeTo(MistakeClassFilter.chipWidth(context, code ?? 'All'), 0.5),
          reason: code,
        );
        left = rect.right + 8;
      }
      expect(tester.takeException(), isNull);
    });

    testWidgets('large text also moves from equal to proportional', (
      tester,
    ) async {
      await _pump(tester, _filter(), textScale: largeText);
      // 396 is wide enough for the labels, not for an equal share of them.
      expect(_scrolls(), isFalse);
      final widths = [
        for (final code in [null, ...sampleClassCodes])
          tester.getSize(_chip(code)).width,
      ];
      expect(widths.toSet(), hasLength(4), reason: 'sized by their labels');
      expect(tester.takeException(), isNull);
    });

    testWidgets('a tap reports the class of the chip, All as null', (
      tester,
    ) async {
      final taps = <String?>[];
      await _pump(tester, _filter(selected: 'ITE13', onSelected: taps.add));
      await tester.tap(_chip('IS109'));
      await tester.tap(_chip(null));
      await tester.tap(_chip('CSC126'));
      expect(taps, ['IS109', null, 'CSC126']);
    });

    testWidgets('a tap on the chosen chip is not reported', (tester) async {
      final taps = <String?>[];
      await _pump(tester, _filter(selected: 'ITE13', onSelected: taps.add));
      await tester.tap(_chip('ITE13'));
      expect(taps, isEmpty);
    });

    testWidgets('keys name the chips', (tester) async {
      expect(
        MistakeClassFilter.chipKey(null),
        const ValueKey('mistake-class-all'),
      );
      expect(
        MistakeClassFilter.chipKey('ITE13'),
        const ValueKey('mistake-class-ITE13'),
      );
    });
  });

  group('MistakeRow', () {
    testWidgets('is a Grey-50 card, 64 high, with a book and a chevron', (
      tester,
    ) async {
      var taps = 0;
      await _pump(
        tester,
        MistakeRow(
          entry: due('q', designRows.first.$1, 'ITE13', missed: 3),
          onTap: () => taps++,
        ),
      );
      final card = tester.widget<AppCard>(find.byType(AppCard));
      expect(card.color, AppColors.grey50);
      expect(card.borderColor, isNull, reason: 'no border (spec 127)');
      expect(card.radius, AppRadii.md);
      expect(card.padding, const EdgeInsets.all(12));
      expect(tester.getSize(find.byType(MistakeRow)), const Size(396, 64));

      final book = tester.widget<Icon>(find.byIcon(AppIcons.bookOpen));
      expect(book.size, 24);
      expect(book.color, AppColors.sage500);
      final chevron = tester.widget<Icon>(find.byIcon(AppIcons.chevronRight));
      expect(chevron.size, 24);
      expect(chevron.color, AppColors.sage500);
      // The chevron sits in a 40 square, 12 from the right edge.
      expect(
        tester.getRect(find.byIcon(AppIcons.chevronRight)).center.dx,
        closeTo(396 - 12 - 20, 0.5),
      );

      await tester.tap(find.byType(MistakeRow));
      expect(taps, 1);
    });

    testWidgets('sets the question in Inter B1 and the line in C1', (
      tester,
    ) async {
      await _pump(
        tester,
        MistakeRow(
          entry: due('q', designRows.first.$1, 'ITE13', missed: 3),
          onTap: () {},
        ),
      );
      final (prompt, line) = designRows.first;
      _expectToken(
        _style(tester, prompt),
        AppTypography.interB1,
        AppColors.grey900,
      );
      _expectToken(_style(tester, line), AppTypography.c1, AppColors.grey500);
      // The text starts 12 + 24 + 12 in; the line is under the question.
      expect(tester.getRect(find.text(prompt)).left, closeTo(48, 0.5));
      expect(
        tester.getRect(find.text(line)).top,
        closeTo(tester.getRect(find.text(prompt)).bottom, 0.5),
      );
    });

    testWidgets('reads the number of misses in the singular and plural', (
      tester,
    ) async {
      expect(
        MistakeRow.metaLabel(due('a', 'Q', 'ITE13')),
        'ITE13 · Missed 1 time',
      );
      expect(
        MistakeRow.metaLabel(due('a', 'Q', 'CSC126', missed: 2)),
        'CSC126 · Missed 2 times',
      );
      expect(
        MistakeRow.metaLabel(due('a', 'Q', 'IS109', missed: 11)),
        'IS109 · Missed 11 times',
      );
    });

    testWidgets('a mastered question has a green check and says Mastered', (
      tester,
    ) async {
      await _pump(
        tester,
        MistakeRow(
          entry: mastered('m', 'Name two output devices', 'ITE13'),
          onTap: () {},
        ),
      );
      expect(find.text('ITE13 · Mastered'), findsOneWidget);
      expect(find.textContaining('Missed'), findsNothing);
      expect(find.byIcon(AppIcons.bookOpen), findsNothing);
      final check = tester.widget<Icon>(find.byIcon(AppIcons.circleCheck));
      expect(check.color, AppColors.sprout500);
      expect(check.size, 24);
      expect(
        MistakeRow.metaLabel(mastered('m', 'Q', 'IS109')),
        'IS109 · Mastered',
      );
    });

    testWidgets('a long question takes a second line, then is cut', (
      tester,
    ) async {
      const long =
          'Explain in your own words why a computer needs both a fast, small '
          'memory and a slow, large storage, and give an example of each one';
      await _pump(
        tester,
        MistakeRow(entry: due('q', long, 'ITE13'), onTap: () {}),
        width: 328,
      );
      final paragraph = tester.renderObject<RenderParagraph>(find.text(long));
      expect(paragraph.didExceedMaxLines, isTrue);
      expect(paragraph.size.height, closeTo(2 * 24, 0.5));
      expect(tester.getSize(find.byType(MistakeRow)).height, closeTo(88, 0.5));
      expect(MistakeRow.promptLines, 2);
    });

    testWidgets('is one button for screen readers', (tester) async {
      final handle = tester.ensureSemantics();
      await _pump(
        tester,
        MistakeRow(
          entry: due('q', 'What does RAM stand for?', 'ITE13', missed: 3),
          onTap: () {},
        ),
      );
      expect(
        tester.getSemantics(find.byType(MistakeRow)),
        isSemantics(
          label: 'What does RAM stand for?\nITE13 · Missed 3 times',
          isButton: true,
          hasTapAction: true,
        ),
      );
      handle.dispose();
    });

    testWidgets('does not overflow at 296 wide with large text', (
      tester,
    ) async {
      await _pump(
        tester,
        MistakeRow(
          entry: due('q', 'What does RAM stand for?', 'CSC126', missed: 12),
          onTap: () {},
        ),
        width: 296,
        textScale: largeText,
      );
      expect(tester.takeException(), isNull);
    });
  });

  group('MistakeSummaryCard', () {
    const sample = MistakeBankSummary(total: 38, mastered: 12);

    testWidgets('is a Sage-50 card, 160 high, with no border', (tester) async {
      await _pump(tester, const MistakeSummaryCard(summary: sample));
      final card = tester.widget<AppCard>(find.byType(AppCard));
      expect(card.color, AppColors.sage50);
      expect(card.borderColor, isNull);
      expect(card.radius, AppRadii.md);
      expect(card.padding, const EdgeInsets.all(16));
      expect(
        tester.getSize(find.byType(MistakeSummaryCard)),
        const Size(396, 160),
        reason: 'Frame 1149: 394 × 160 with its 16 padding and 8 gaps',
      );
    });

    testWidgets('has the brain in a 40 Sage-100 tile, radius 8', (
      tester,
    ) async {
      await _pump(tester, const MistakeSummaryCard(summary: sample));
      final tile = find
          .ancestor(
            of: find.byIcon(AppIcons.brain),
            matching: find.byType(Container),
          )
          .first;
      expect(tester.getSize(tile), const Size(40, 40));
      final decoration =
          tester.widget<Container>(tile).decoration! as BoxDecoration;
      expect(decoration.color, AppColors.sage100);
      expect(
        decoration.borderRadius,
        const BorderRadius.all(Radius.circular(AppRadii.xs)),
      );
      expect(AppRadii.xs, 8, reason: 'spec 127: the tile is r8');
      final brain = tester.widget<Icon>(find.byIcon(AppIcons.brain));
      expect(brain.size, 24);
      expect(brain.color, AppColors.sage500);
      // 16 padding, the tile, 16 gap, then the title.
      expect(tester.getRect(tile).left, closeTo(16, 0.5));
      expect(
        tester.getRect(find.text('38 questions')).left,
        closeTo(16 + 40 + 16, 0.5),
      );
    });

    testWidgets('sets each text in its token and colour', (tester) async {
      await _pump(tester, const MistakeSummaryCard(summary: sample));
      _expectToken(
        _style(tester, '38 questions'),
        AppTypography.s1,
        AppColors.grey900,
      );
      _expectToken(
        _style(tester, 'Waiting to be mastered'),
        AppTypography.c3,
        AppColors.grey500,
      );
      _expectToken(
        _style(
          tester,
          'Practice missed questions until you answer each one correctly twice '
          'in a row.',
        ),
        AppTypography.c1,
        AppColors.plume500,
      );
      _expectToken(
        _style(tester, '12 of 38 mastered'),
        AppTypography.c3,
        AppColors.grey500,
      );
    });

    testWidgets('draws the true share on an 8 high bar, square-ended', (
      tester,
    ) async {
      await _pump(tester, const MistakeSummaryCard(summary: sample));
      final bar = tester.widget<AppProgressBar>(find.byType(AppProgressBar));
      expect(bar.value, closeTo(12 / 38, 1e-9));
      expect(bar.flatFill, isTrue);
      expect(bar.segments, isNull);
      expect(bar.semanticLabel, 'Mastered');
      expect(tester.getSize(find.byType(AppProgressBar)).height, 8);
      expect(
        tester.getSize(find.byType(AppProgressBar)).width,
        closeTo(396 - 32, 0.5),
        reason: 'the card, less its padding',
      );
      // The bar's frame has 4 above and below it, and 8 gaps around that.
      final bottomOfExplanation = tester
          .getRect(find.textContaining('Practice missed'))
          .bottom;
      expect(
        tester.getRect(find.byType(AppProgressBar)).top,
        closeTo(bottomOfExplanation + 8 + 4, 0.5),
      );
      expect(
        tester.getRect(find.text('12 of 38 mastered')).top,
        closeTo(
          tester.getRect(find.byType(AppProgressBar)).bottom + 4 + 8,
          0.5,
        ),
      );
    });

    testWidgets('says "All mastered" once nothing is left', (tester) async {
      await _pump(
        tester,
        const MistakeSummaryCard(
          summary: MistakeBankSummary(total: 5, mastered: 5),
        ),
      );
      expect(find.text('All mastered'), findsOneWidget);
      expect(find.text('Waiting to be mastered'), findsNothing);
      expect(find.text('5 questions'), findsOneWidget);
      expect(find.text('5 of 5 mastered'), findsOneWidget);
      expect(
        tester.widget<AppProgressBar>(find.byType(AppProgressBar)).value,
        1,
      );
    });

    testWidgets('keeps waiting while a question is left, and for none', (
      tester,
    ) async {
      await _pump(
        tester,
        const MistakeSummaryCard(
          summary: MistakeBankSummary(total: 5, mastered: 4),
        ),
      );
      expect(find.text('Waiting to be mastered'), findsOneWidget);

      await _pump(
        tester,
        const MistakeSummaryCard(
          summary: MistakeBankSummary(total: 0, mastered: 0),
        ),
      );
      expect(find.text('Waiting to be mastered'), findsOneWidget);
      expect(find.text('0 questions'), findsOneWidget);
      expect(find.text('0 of 0 mastered'), findsOneWidget);
      expect(
        tester.widget<AppProgressBar>(find.byType(AppProgressBar)).value,
        0,
      );
    });

    testWidgets('reads one question in the singular', (tester) async {
      await _pump(
        tester,
        const MistakeSummaryCard(
          summary: MistakeBankSummary(total: 1, mastered: 0),
        ),
      );
      expect(find.text('1 question'), findsOneWidget);
      expect(find.text('0 of 1 mastered'), findsOneWidget);
    });

    testWidgets('the copy helpers read as the design writes them', (
      tester,
    ) async {
      expect(MistakeSummaryCard.countLabel(sample), '38 questions');
      expect(MistakeSummaryCard.masteredLabel(sample), '12 of 38 mastered');
      expect(
        MistakeSummaryCard.explanation,
        'Practice missed questions until you answer each one correctly twice '
        'in a row.',
      );
      expect(MistakeEntry.masteryStreak, 2, reason: 'the copy says "twice"');
    });

    testWidgets('grows with large text and does not overflow at 328 wide', (
      tester,
    ) async {
      await _pump(
        tester,
        const MistakeSummaryCard(summary: sample),
        width: 328,
        textScale: largeText,
      );
      expect(tester.takeException(), isNull);
      expect(
        tester.getSize(find.byType(MistakeSummaryCard)).height,
        greaterThan(160),
      );
    });
  });
}
