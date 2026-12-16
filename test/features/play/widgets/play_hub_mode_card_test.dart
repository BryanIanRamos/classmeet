import 'package:classmeet/core/assets/app_icons.dart';
import 'package:classmeet/core/assets/app_images.dart';
import 'package:classmeet/core/theme/app_colors.dart';
import 'package:classmeet/core/theme/app_typography.dart';
import 'package:classmeet/core/widgets/display/app_illustration.dart';
import 'package:classmeet/data/models/quiz.dart';
import 'package:classmeet/features/play/presentation/widgets/play_hub_mode_card.dart';
import 'package:classmeet/features/play/presentation/widgets/play_hub_quiz_types.dart';
import 'package:classmeet/features/play/presentation/widgets/quiz_mode_row.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../helpers/app_fonts.dart';
import 'play_hub_widget_helpers.dart';

/// The card in a 193 wide slot, as the Game mode row gives it.
const _slot = 193.0;

final _card = find.byType(PlayHubModeCard);

Rect _in(WidgetTester tester, Finder finder) => rectIn(tester, _card, finder);

Future<void> _pump(
  WidgetTester tester,
  GameMode mode, {
  VoidCallback? onTap,
  double width = _slot,
  double textScale = 1,
  AppImage? art,
}) => pumpHubWidget(
  tester,
  PlayHubModeCard(
    icon: gameModeIcon(mode),
    label: mode.label,
    caption: mode.caption,
    onTap: onTap,
    art: art,
  ),
  width: width,
  textScale: textScale,
);

void main() {
  setUpAll(loadAppFonts);

  group('PlayHubModeCard: the design (frame 122, "Frame 1150")', () {
    testWidgets('193x101: icon, name and caption, 17 from the edges', (
      tester,
    ) async {
      await _pump(tester, GameMode.standard);

      expect(tester.getSize(_card), const Size(_slot, 101));
      final icon = _in(tester, find.byIcon(AppIcons.bookOpen));
      expect(icon.topLeft, const Offset(17, 17));
      expect(icon.size, const Size(24, 24));
      // 8 under the icon, then 5 between the name and the caption: the 67 of
      // the design's content block.
      final name = _in(tester, find.text('Standard'));
      expect(name.topLeft, const Offset(17, 49));
      expect(name.height, 16);
      final caption = _in(tester, find.text('Learn at your pace'));
      expect(caption.topLeft, const Offset(17, 70));
      expect(caption.height, 14);
      expect(caption.bottom, 101 - 17);
    });

    testWidgets('a Grey-50 card with a Sage-300 border and radius 16', (
      tester,
    ) async {
      await _pump(tester, GameMode.streakRun);

      final decoration = cardDecoration(tester);
      expect(decoration.color, AppColors.grey50);
      expect(borderColorOf(decoration), AppColors.sage300);
      expect(decoration.borderRadius, BorderRadius.circular(16));
    });

    testWidgets('the icon and the name are Sage-500, the caption Grey-500', (
      tester,
    ) async {
      await _pump(tester, GameMode.reviewerQuest);

      expect(
        tester.widget<Icon>(find.byIcon(AppIcons.swords)).color,
        AppColors.sage500,
      );
      final name = styleOf(tester, 'Reviewer Quest');
      expect(name.color, AppColors.sage500);
      expect(name.fontSize, AppTypography.c2.fontSize);
      expect(name.fontWeight, AppTypography.c2.fontWeight);
      final caption = styleOf(tester, 'Adventure mode');
      expect(caption.color, AppColors.grey500);
      expect(caption.fontSize, AppTypography.c3.fontSize);
    });

    testWidgets('every quiz type has its icon, name and caption (D-37)', (
      tester,
    ) async {
      const icons = {
        PlayHubChoice.standard: AppIcons.bookOpen,
        PlayHubChoice.solo: AppIcons.swords,
        PlayHubChoice.friends: AppIcons.users,
      };
      for (final choice in PlayHubChoice.values) {
        await pumpHubWidget(
          tester,
          PlayHubModeCard(
            icon: choice.icon,
            label: choice.label,
            caption: choice.caption,
            onTap: null,
          ),
          width: _slot,
        );
        final reason = choice.name;
        expect(find.byIcon(icons[choice]!), findsOneWidget, reason: reason);
        expect(find.text(choice.label), findsOneWidget, reason: reason);
        expect(find.text(choice.caption), findsOneWidget, reason: reason);
        expect(tester.getSize(_card).width, _slot);
        expect(tester.takeException(), isNull);
      }
    });
  });

  group('PlayHubModeCard: taps and semantics', () {
    testWidgets('the whole card is the tap target', (tester) async {
      var taps = 0;
      await _pump(tester, GameMode.standard, onTap: () => taps++);

      await tester.tapAt(tester.getTopLeft(_card) + const Offset(3, 3));
      await tester.tapAt(tester.getBottomRight(_card) - const Offset(3, 3));
      await tester.tap(find.text('Learn at your pace'));
      expect(taps, 3);
    });

    testWidgets('without a callback it is a static card', (tester) async {
      await _pump(tester, GameMode.standard);

      expect(
        find.descendant(of: _card, matching: find.byType(GestureDetector)),
        findsNothing,
      );
    });

    testWidgets('reads as one button, name and caption', (tester) async {
      final semantics = tester.ensureSemantics();
      await _pump(tester, GameMode.streakRun, onTap: () {});

      expect(
        tester.getSemantics(_card),
        matchesSemantics(
          label: 'Streak Run, Keep the combo alive',
          isButton: true,
          hasTapAction: true,
        ),
      );
      semantics.dispose();
    });

    testWidgets('a static card is not announced as a button', (tester) async {
      final semantics = tester.ensureSemantics();
      await _pump(tester, GameMode.streakRun);

      expect(
        tester.getSemantics(_card),
        matchesSemantics(label: 'Streak Run, Keep the combo alive'),
      );
      semantics.dispose();
    });
  });

  group('PlayHubModeCard: other sizes and art', () {
    testWidgets('the smallest phone: 160 wide, no overflow, 101 tall', (
      tester,
    ) async {
      await _pump(tester, GameMode.reviewerQuest, width: 160);

      expect(tester.takeException(), isNull);
      expect(tester.getSize(_card), const Size(160, 101));
    });

    testWidgets('large text: the caption wraps and the card grows', (
      tester,
    ) async {
      await _pump(tester, GameMode.streakRun, width: 160, textScale: largeText);

      expect(tester.takeException(), isNull);
      expect(tester.getSize(_card).height, greaterThan(101));
      final caption = tester.getRect(find.text('Keep the combo alive'));
      expect(caption.bottom, tester.getRect(_card).bottom - 17);
    });

    testWidgets('shows the art behind the text when given', (tester) async {
      await _pump(tester, GameMode.standard);
      expect(find.byType(AppIllustration), findsNothing);

      await _pump(tester, GameMode.standard, art: AppImages.playResultsOwl);
      expect(find.byType(AppIllustration), findsOneWidget);
      expect(find.text('Standard'), findsOneWidget);
    });
  });
}
