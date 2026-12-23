import 'package:classmeet/core/theme/app_colors.dart';
import 'package:classmeet/core/widgets/selection/app_chip.dart';
import 'package:classmeet/data/models/comment.dart';
import 'package:classmeet/features/play/presentation/widgets/discussion_filter_chips.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../helpers/app_fonts.dart';
import '../question_test_helpers.dart';

/// Pumps the chips [width] wide, with [selected] chosen. The filters tapped
/// are added to the list that is returned.
Future<List<CommentFilter>> _pump(
  WidgetTester tester, {
  CommentFilter selected = CommentFilter.all,
  double width = 372,
  double textScale = 1,
}) async {
  final taps = <CommentFilter>[];
  await pumpQuestionWidget(
    tester,
    DiscussionFilterChips(selected: selected, onSelected: taps.add),
    width: width,
    textScale: textScale,
  );
  return taps;
}

Finder _chip(String label) => find.widgetWithText(AppChip, label);

bool _chosen(WidgetTester tester, String label) =>
    tester.widget<AppChip>(_chip(label)).selected;

void main() {
  setUpAll(loadAppFonts);

  group('DiscussionFilterChips (frame 128, "Frame 22")', () {
    testWidgets('are All, Most helpful and From creator, 36 tall', (
      tester,
    ) async {
      await _pump(tester);
      expect(find.byType(AppChip), findsNWidgets(3));
      final chips = tester.widgetList<AppChip>(find.byType(AppChip));
      expect(
        [for (final chip in chips) chip.label],
        ['All', 'Most helpful', 'From creator'],
      );
      for (final label in ['All', 'Most helpful', 'From creator']) {
        expect(tester.getSize(_chip(label)).height, 36);
      }
      expect([
        for (final chip in chips) chip.kind,
      ], everyElement(AppChipKind.choice));
      expect([
        for (final chip in chips) chip.style,
      ], everyElement(AppChipStyle.neutral));
    });

    for (final filter in CommentFilter.values) {
      testWidgets('${filter.label} chosen: only it is filled Sage-500', (
        tester,
      ) async {
        await _pump(tester, selected: filter);
        for (final other in CommentFilter.values) {
          expect(_chosen(tester, other.label), other == filter);
        }
        final chip = tester.widget<AppChip>(_chip(filter.label));
        expect(chip.selectedColor, AppColors.sage500);
      });
    }

    testWidgets('a tap calls back with the filter of the chip', (tester) async {
      final taps = await _pump(tester);
      await tester.tap(_chip('Most helpful'));
      await tester.tap(_chip('From creator'));
      expect(taps, [CommentFilter.mostHelpful, CommentFilter.fromCreator]);
    });

    testWidgets('a tap on the chosen chip calls nothing', (tester) async {
      final taps = await _pump(tester, selected: CommentFilter.mostHelpful);
      await tester.tap(_chip('Most helpful'));
      expect(taps, isEmpty);
      await tester.tap(_chip('All'));
      expect(taps, [CommentFilter.all]);
    });

    testWidgets('fill the width, in the order of the design', (tester) async {
      await _pump(tester);
      final all = tester.getRect(_chip('All'));
      final helpful = tester.getRect(_chip('Most helpful'));
      final creator = tester.getRect(_chip('From creator'));
      expect(all.left, 0);
      expect(creator.right, closeTo(372, 0.5));
      expect(all.right, lessThan(helpful.left));
      expect(helpful.right, lessThan(creator.left));
    });

    testWidgets('at the design\'s 428 they are three equal chips, 8 apart', (
      tester,
    ) async {
      await _pump(tester);
      final chips = [
        for (final label in ['All', 'Most helpful', 'From creator'])
          tester.getRect(_chip(label)),
      ];
      // The design has 112.67 each, 16 apart; "From creator" does not fit that
      // with the chip's own padding, so the gap gives.
      expect(chips[0].width, closeTo(chips[1].width, 0.01));
      expect(chips[1].width, closeTo(chips[2].width, 0.01));
      expect(chips[0].width, closeTo((372 - 2 * 8) / 3, 0.01));
      expect(chips[1].left - chips[0].right, closeTo(8, 0.01));
      expect(chips[2].left - chips[1].right, closeTo(8, 0.01));
      expect(chips[2].right, closeTo(372, 0.01));
      for (final label in ['All', 'Most helpful', 'From creator']) {
        expect(tester.getSize(_chip(label)).height, 36);
      }
    });

    testWidgets('with the room for it they are equal and 16 apart', (
      tester,
    ) async {
      await _pump(tester, width: 420);
      final chips = [
        for (final label in ['All', 'Most helpful', 'From creator'])
          tester.getRect(_chip(label)),
      ];
      expect(chips[0].width, closeTo((420 - 2 * 16) / 3, 0.01));
      expect(chips[1].width, closeTo(chips[0].width, 0.01));
      expect(chips[1].left - chips[0].right, closeTo(16, 0.01));
      expect(chips[2].left - chips[1].right, closeTo(16, 0.01));
    });

    testWidgets('on a narrow screen the widths follow the labels', (
      tester,
    ) async {
      await _pump(tester, width: 304);
      final all = tester.getRect(_chip('All'));
      final helpful = tester.getRect(_chip('Most helpful'));
      final creator = tester.getRect(_chip('From creator'));
      expect(all.width, lessThan(helpful.width));
      expect(helpful.left - all.right, closeTo(8, 0.01));
      expect(creator.right, closeTo(304, 0.01));
      expect(tester.takeException(), isNull);
    });

    for (final (width, scale) in const [
      (304.0, 1.0),
      (304.0, questionLargeText),
      (372.0, questionLargeText),
      (200.0, 1.0),
    ]) {
      testWidgets('no overflow at $width wide, text x$scale', (tester) async {
        await _pump(tester, width: width, textScale: scale);
        expect(tester.takeException(), isNull);
        // Every label shows whole, scrolling sideways if it must.
        for (final label in ['All', 'Most helpful', 'From creator']) {
          expect(find.text(label), findsOneWidget);
          final text = tester.widget<Text>(find.text(label));
          expect(text.maxLines, 1);
        }
      });
    }

    testWidgets('the labels are never cut where they have the room', (
      tester,
    ) async {
      await _pump(tester, width: 304);
      for (final label in ['Most helpful', 'From creator']) {
        final text = tester.getSize(find.text(label));
        final chip = tester.getSize(_chip(label));
        expect(chip.width, greaterThanOrEqualTo(text.width + 32 - 1));
      }
    });
  });
}
