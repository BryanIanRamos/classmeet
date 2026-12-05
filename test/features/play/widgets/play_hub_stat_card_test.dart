import 'package:classmeet/core/assets/app_icons.dart';
import 'package:classmeet/core/assets/app_images.dart';
import 'package:classmeet/core/theme/app_colors.dart';
import 'package:classmeet/core/theme/app_typography.dart';
import 'package:classmeet/core/widgets/display/app_illustration.dart';
import 'package:classmeet/core/widgets/display/illustrated_card.dart';
import 'package:classmeet/features/play/presentation/widgets/play_hub_stat_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../helpers/app_fonts.dart';
import 'play_hub_widget_helpers.dart';

/// The card in a 193 wide slot, as the page's two-column row gives it.
const _slot = 193.0;

final _card = find.byType(PlayHubStatCard);

Rect _in(WidgetTester tester, Finder finder) => rectIn(tester, _card, finder);

void main() {
  setUpAll(loadAppFonts);

  group('PlayHubStatCard: the design (frame 122, "Frame 1193" and "1194")', () {
    testWidgets('Study points: 193x106, content 17 in and 14 down', (
      tester,
    ) async {
      await pumpHubWidget(
        tester,
        const PlayHubStatCard(tone: PlayHubStatTone.points, value: 300),
        width: _slot,
      );

      expect(tester.getSize(_card), const Size(_slot, 106));
      final trophy = _in(tester, find.byIcon(AppIcons.trophy));
      expect(trophy.topLeft, const Offset(17, 14));
      expect(trophy.size, const Size(16, 16));
      // The name starts 10 after the icon, on the icon's line.
      final label = _in(tester, find.text('Study points'));
      expect(label.left, 43);
      expect(label.top, 14);
      expect(label.height, 16);
      // The number is H2, 48 tall, right under the icon row.
      final number = _in(tester, find.text('300'));
      expect(number.topLeft, const Offset(17, 30));
      expect(number.height, 48);
      // The caption follows the number and ends 14 above the card's bottom.
      final caption = _in(tester, find.text('Keep practicing!'));
      expect(caption.topLeft, const Offset(17, 78));
      expect(caption.height, 14);
      expect(caption.bottom, 92);
    });

    testWidgets('Study points: Sky-300 fill and border, radius 16', (
      tester,
    ) async {
      await pumpHubWidget(
        tester,
        const PlayHubStatCard(tone: PlayHubStatTone.points, value: 300),
        width: _slot,
      );

      final decoration = cardDecoration(tester);
      expect(decoration.color, AppColors.sky300);
      expect(borderColorOf(decoration), AppColors.sky300);
      expect(decoration.borderRadius, BorderRadius.circular(16));
    });

    testWidgets('Talon credits: Talon-300 fill, coins, its own copy', (
      tester,
    ) async {
      await pumpHubWidget(
        tester,
        const PlayHubStatCard(tone: PlayHubStatTone.talons, value: 24),
        width: _slot,
      );

      final decoration = cardDecoration(tester);
      expect(decoration.color, AppColors.talon300);
      expect(borderColorOf(decoration), AppColors.talon300);
      expect(find.byIcon(AppIcons.coins), findsOneWidget);
      expect(find.byIcon(AppIcons.trophy), findsNothing);
      expect(find.text('Talon credits'), findsOneWidget);
      expect(find.text('24'), findsOneWidget);
      expect(find.text('Earn more by studying'), findsOneWidget);
      expect(tester.getSize(_card), const Size(_slot, 106));
    });

    testWidgets('the icon is Talon-500 on both cards, the text Grey-900', (
      tester,
    ) async {
      for (final tone in PlayHubStatTone.values) {
        await pumpHubWidget(
          tester,
          PlayHubStatCard(tone: tone, value: 7),
          width: _slot,
        );
        final icon = tester.widget<Icon>(find.byIcon(tone.icon));
        expect(icon.color, AppColors.talon500, reason: tone.name);
        expect(icon.size, 16, reason: tone.name);
        for (final text in [tone.label, '7', tone.caption]) {
          expect(
            styleOf(tester, text).color,
            AppColors.grey900,
            reason: '${tone.name} $text',
          );
        }
      }
    });

    testWidgets('the type is C2, H2 and C3', (tester) async {
      await pumpHubWidget(
        tester,
        const PlayHubStatCard(tone: PlayHubStatTone.points, value: 300),
        width: _slot,
      );

      for (final (text, style) in [
        ('Study points', AppTypography.c2),
        ('300', AppTypography.h2),
        ('Keep practicing!', AppTypography.c3),
      ]) {
        final actual = styleOf(tester, text);
        expect(actual.fontSize, style.fontSize, reason: text);
        expect(actual.fontWeight, style.fontWeight, reason: text);
        expect(actual.height, style.height, reason: text);
      }
    });
  });

  group('PlayHubStatCard: other widths and sizes', () {
    testWidgets('a long number shrinks to fit instead of wrapping', (
      tester,
    ) async {
      await pumpHubWidget(
        tester,
        const PlayHubStatCard(tone: PlayHubStatTone.points, value: 123456789),
        width: _slot,
      );

      expect(tester.takeException(), isNull);
      final number = _in(tester, find.text('123456789'));
      // 193 less the 17 either side.
      expect(number.right, lessThanOrEqualTo(_slot - 17));
      expect(tester.getSize(_card).height, 106);
    });

    testWidgets('the smallest phone: 160 wide, no overflow, same height', (
      tester,
    ) async {
      await pumpHubWidget(
        tester,
        const PlayHubStatCard(tone: PlayHubStatTone.talons, value: 24),
        width: 160,
      );

      expect(tester.takeException(), isNull);
      expect(tester.getSize(_card), const Size(160, 106));
    });

    testWidgets('large text: the caption wraps and the card grows', (
      tester,
    ) async {
      await pumpHubWidget(
        tester,
        const PlayHubStatCard(tone: PlayHubStatTone.talons, value: 24),
        width: 160,
        textScale: largeText,
      );

      expect(tester.takeException(), isNull);
      expect(tester.getSize(_card).height, greaterThan(106));
      final caption = tester.getRect(find.text('Earn more by studying'));
      expect(
        caption.bottom,
        lessThanOrEqualTo(tester.getRect(_card).bottom - 14 + 0.5),
      );
    });
  });

  group('PlayHubStatCard: it is a static card', () {
    testWidgets('has no tap target and reads as one phrase', (tester) async {
      final semantics = tester.ensureSemantics();
      await pumpHubWidget(
        tester,
        const PlayHubStatCard(tone: PlayHubStatTone.points, value: 300),
        width: _slot,
      );

      expect(
        find.descendant(of: _card, matching: find.byType(GestureDetector)),
        findsNothing,
      );
      final label = tester.getSemantics(_card).label;
      expect(label, contains('Study points'));
      expect(label, contains('300'));
      expect(label, contains('Keep practicing!'));
      semantics.dispose();
    });

    testWidgets('shows the tone\'s art, or the art it is given', (
      tester,
    ) async {
      AppImage artOf(WidgetTester tester) =>
          tester.widget<IllustratedCard>(find.byType(IllustratedCard)).art!;

      for (final (tone, art) in [
        (PlayHubStatTone.points, AppImages.playCardPoints),
        (PlayHubStatTone.talons, AppImages.playCardTalons),
      ]) {
        await pumpHubWidget(
          tester,
          PlayHubStatCard(tone: tone, value: 300),
          width: _slot,
        );
        expect(artOf(tester), art, reason: tone.name);
        expect(find.byType(AppIllustration), findsOneWidget);
      }

      await pumpHubWidget(
        tester,
        const PlayHubStatCard(
          tone: PlayHubStatTone.points,
          value: 300,
          art: AppImages.playResultsOwl,
        ),
        width: _slot,
      );
      expect(artOf(tester), AppImages.playResultsOwl);
    });
  });
}
