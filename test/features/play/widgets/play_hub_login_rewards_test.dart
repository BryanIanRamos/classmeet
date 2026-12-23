import 'package:classmeet/core/assets/app_icons.dart';
import 'package:classmeet/core/assets/app_images.dart';
import 'package:classmeet/core/theme/app_colors.dart';
import 'package:classmeet/core/theme/app_typography.dart';
import 'package:classmeet/core/widgets/display/app_illustration.dart';
import 'package:classmeet/data/fakes/samples/quest_samples.dart';
import 'package:classmeet/data/models/login_reward.dart';
import 'package:classmeet/features/play/presentation/widgets/play_hub_login_rewards.dart';
import 'package:classmeet/features/play/presentation/widgets/play_hub_reward_day.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../helpers/app_fonts.dart';
import 'play_hub_widget_helpers.dart';

final _card = find.byType(PlayHubLoginRewards);

Rect _in(WidgetTester tester, Finder finder) => rectIn(tester, _card, finder);

Finder _day(int n) => find.byKey(ValueKey('play-hub-reward-$n'));

PlayHubRewardDay _dayWidget(WidgetTester tester, int n) =>
    tester.widget<PlayHubRewardDay>(_day(n));

/// The circle of day [n].
Finder _circleOf(int n) => find.descendant(
  of: _day(n),
  matching: find.byWidgetPredicate(
    (w) =>
        w is DecoratedBox &&
        w.decoration is BoxDecoration &&
        (w.decoration as BoxDecoration).shape == BoxShape.circle,
  ),
);

/// A week of [claimed] claimed days; the last is the big reward.
LoginRewardWeek _week(int claimed, {int? currentDay, int length = 7}) =>
    LoginRewardWeek(
      currentDay: currentDay ?? claimed,
      days: [
        for (var d = 1; d <= length; d++)
          LoginRewardDay(
            day: d,
            isClaimed: d <= claimed,
            rewardStudyPoints: d,
            isGift: d == length,
          ),
      ],
    );

Future<void> _pump(
  WidgetTester tester,
  LoginRewardWeek week, {
  double width = designWidth,
  double textScale = 1,
  AppImage? art,
}) => pumpHubWidget(
  tester,
  PlayHubLoginRewards(week: week, art: art),
  width: width,
  textScale: textScale,
);

void main() {
  setUpAll(loadAppFonts);

  group('PlayHubLoginRewards: the design (frame 122, "Frame 1322")', () {
    testWidgets('394x122: Sage-50, a Sage-300 border, radius 16', (
      tester,
    ) async {
      await _pump(tester, loginRewardWeek);

      expect(tester.getSize(_card), const Size(designWidth, 122));
      final decoration = cardDecoration(tester);
      expect(decoration.color, AppColors.sage50);
      expect(borderColorOf(decoration), AppColors.sage300);
      expect(decoration.borderRadius, BorderRadius.circular(16));
    });

    testWidgets('the header: a 24 gift in a 32 slot, then the S1 title', (
      tester,
    ) async {
      await _pump(tester, loginRewardWeek);

      // The slot sits 17 in and 12 down; the glyph is centred in it.
      final gift = _in(tester, find.byIcon(AppIcons.gift).first);
      expect(gift.size, const Size(24, 24));
      expect(gift.topLeft, const Offset(21, 16));
      expect(
        tester.widget<Icon>(find.byIcon(AppIcons.gift).first).color,
        AppColors.sage500,
      );
      // The title starts 12 after the slot, centred on the 32 tall row.
      final title = _in(tester, find.text('Daily login rewards'));
      expect(title.left, 17 + 32 + 12);
      expect(title.height, 28);
      expect(title.center.dy, 12 + 16);
      final style = styleOf(tester, 'Daily login rewards');
      expect(style.fontSize, AppTypography.s1.fontSize);
      expect(style.color, AppColors.sage500);
    });

    testWidgets('the badge: "Day 3 of 7", 20 tall, white on Sage-300', (
      tester,
    ) async {
      await _pump(tester, loginRewardWeek);

      final pill = find
          .ancestor(
            of: find.text('Day 3 of 7'),
            matching: find.byType(DecoratedBox),
          )
          .first;
      final badge = _in(tester, pill);
      expect(badge.height, 20);
      // It ends where the content does: 17 from the right.
      expect(badge.right, designWidth - 17);
      expect(badge.top, 18);
      // The text has 6 either side.
      final text = _in(tester, find.text('Day 3 of 7'));
      expect(text.left - badge.left, 6);
      expect(badge.right - text.right, 6);

      final decoration =
          tester.widget<DecoratedBox>(pill).decoration as BoxDecoration;
      expect(decoration.color, AppColors.sage300);
      expect(decoration.borderRadius, BorderRadius.circular(32));
      final style = styleOf(tester, 'Day 3 of 7');
      expect(style.color, AppColors.white);
      // Button/Tiny: 10 SemiBold, the design's step that has no style.
      expect(style.fontSize, AppTypography.buttonTiny.fontSize);
      expect(style.fontWeight, FontWeight.w600);
    });

    testWidgets('the strip: seven 40 circles 54 down, pills 96 down', (
      tester,
    ) async {
      await _pump(tester, loginRewardWeek);

      for (var n = 1; n <= 7; n++) {
        final circle = _in(tester, _circleOf(n));
        expect(circle.size, const Size(40, 40), reason: 'day $n');
        expect(circle.top, 54, reason: 'day $n');
        // The design puts the circles 51 apart from x 24; the slots of the
        // page's 360 are 51.4 wide.
        expect(circle.left, closeTo(24 + 51 * (n - 1), 1.5), reason: 'day $n');
        final pill = _in(tester, find.text('Day $n'));
        expect(pill.center.dx, closeTo(circle.center.dx, 0.01));
        expect(pill.center.dy, closeTo(96 + 7, 0.01), reason: 'day $n');
      }
      // The strip's bottom is 12 above the card's: 110.
      expect(_in(tester, _day(1)).bottom, 110);
    });

    testWidgets('days 1-3 are checked, 4-6 to come, 7 the big reward', (
      tester,
    ) async {
      await _pump(tester, loginRewardWeek);

      for (var n = 1; n <= 7; n++) {
        expect(_dayWidget(tester, n).look, switch (n) {
          <= 3 => PlayHubRewardLook.claimed,
          7 => PlayHubRewardLook.grand,
          _ => PlayHubRewardLook.upcoming,
        }, reason: 'day $n');
      }
      expect(find.byIcon(AppIcons.check), findsNWidgets(3));
    });

    testWidgets('the line is Sage-300 up to day 4, white after it', (
      tester,
    ) async {
      await _pump(tester, loginRewardWeek);

      // Left to right: the colour of each day's left and right half.
      expect(
        [
          for (var n = 1; n <= 7; n++)
            (_dayWidget(tester, n).lineBefore, _dayWidget(tester, n).lineAfter),
        ],
        [
          (null, AppColors.sage300),
          (AppColors.sage300, AppColors.sage300),
          (AppColors.sage300, AppColors.sage300),
          (AppColors.sage300, AppColors.white),
          (AppColors.white, AppColors.white),
          (AppColors.white, AppColors.white),
          (AppColors.white, null),
        ],
      );
    });
  });

  group('PlayHubLoginRewards: what the data changes', () {
    testWidgets('a fresh week has every line white, the first day to claim', (
      tester,
    ) async {
      await _pump(tester, _week(0, currentDay: 1));

      expect(find.text('Day 1 of 7'), findsOneWidget);
      expect(find.byIcon(AppIcons.check), findsNothing);
      for (var n = 1; n <= 7; n++) {
        final day = _dayWidget(tester, n);
        for (final line in [day.lineBefore, day.lineAfter]) {
          expect(line, anyOf(isNull, AppColors.white), reason: 'day $n');
        }
      }
    });

    testWidgets('a finished week has every line Sage-300', (tester) async {
      await _pump(tester, _week(7));

      expect(find.text('Day 7 of 7'), findsOneWidget);
      expect(find.byIcon(AppIcons.check), findsNWidgets(7));
      expect(_dayWidget(tester, 7).look, PlayHubRewardLook.claimed);
      for (var n = 1; n <= 7; n++) {
        final day = _dayWidget(tester, n);
        for (final line in [day.lineBefore, day.lineAfter]) {
          expect(line, anyOf(isNull, AppColors.sage300), reason: 'day $n');
        }
      }
    });

    testWidgets('a week of another length shares the width', (tester) async {
      await _pump(tester, _week(1, length: 5));

      expect(find.text('Day 1 of 5'), findsOneWidget);
      expect(find.byType(PlayHubRewardDay), findsNWidgets(5));
      expect(_dayWidget(tester, 5).look, PlayHubRewardLook.grand);
    });

    testWidgets('a week with no days shows only the heading', (tester) async {
      await _pump(tester, const LoginRewardWeek(currentDay: 0));

      expect(tester.takeException(), isNull);
      expect(find.text('Daily login rewards'), findsOneWidget);
      expect(find.byType(PlayHubRewardDay), findsNothing);
      expect(find.textContaining(' of '), findsNothing);
    });

    test('the badge counts the current day in the week, within it', () {
      expect(PlayHubLoginRewards.badgeLabel(loginRewardWeek), 'Day 3 of 7');
      expect(
        PlayHubLoginRewards.badgeLabel(_week(0, currentDay: 0)),
        'Day 1 of 7',
      );
      expect(
        PlayHubLoginRewards.badgeLabel(_week(7, currentDay: 12)),
        'Day 7 of 7',
      );
      expect(PlayHubLoginRewards.badgeLabel(_week(1, length: 3)), 'Day 1 of 3');
    });

    test('a screen reader hears a claimed day, or what a day will bring', () {
      const claimed = LoginRewardDay(
        day: 1,
        isClaimed: true,
        rewardStudyPoints: 5,
      );
      const next = LoginRewardDay(day: 4, rewardStudyPoints: 10);
      const one = LoginRewardDay(day: 5, rewardStudyPoints: 1);
      const none = LoginRewardDay(day: 6);
      expect(PlayHubLoginRewards.semanticLabelOf(claimed), 'Day 1, claimed');
      expect(
        PlayHubLoginRewards.semanticLabelOf(next),
        'Day 4, 10 study points',
      );
      expect(PlayHubLoginRewards.semanticLabelOf(one), 'Day 5, 1 study point');
      expect(PlayHubLoginRewards.semanticLabelOf(none), 'Day 6');
    });

    test('a claimed day is checked before it is a gift', () {
      const claimedGift = LoginRewardDay(day: 7, isClaimed: true, isGift: true);
      const gift = LoginRewardDay(day: 7, isGift: true);
      const plain = LoginRewardDay(day: 2);
      expect(
        PlayHubLoginRewards.lookOf(claimedGift),
        PlayHubRewardLook.claimed,
      );
      expect(PlayHubLoginRewards.lookOf(gift), PlayHubRewardLook.grand);
      expect(PlayHubLoginRewards.lookOf(plain), PlayHubRewardLook.upcoming);
    });
  });

  group('PlayHubLoginRewards: other sizes', () {
    for (final (label, width, scale) in [
      ('the smallest phone', narrowWidth, 1.0),
      ('the smallest phone at large text', narrowWidth, largeText),
      ('the design at large text', designWidth, largeText),
    ]) {
      testWidgets('$label fits', (tester) async {
        await _pump(tester, loginRewardWeek, width: width, textScale: scale);

        expect(tester.takeException(), isNull);
        // Every circle stays 40 and inside the card.
        for (var n = 1; n <= 7; n++) {
          final circle = _in(tester, _circleOf(n));
          expect(circle.size, const Size(40, 40), reason: 'day $n');
          expect(circle.left, greaterThanOrEqualTo(0), reason: 'day $n');
          expect(circle.right, lessThanOrEqualTo(width), reason: 'day $n');
        }
      });
    }

    testWidgets('large text on the smallest phone wraps the title', (
      tester,
    ) async {
      await _pump(
        tester,
        loginRewardWeek,
        width: narrowWidth,
        textScale: largeText,
      );

      final title = _in(tester, find.text('Daily login rewards'));
      expect(title.height, greaterThan(28 * largeText));
      // The badge keeps one line and its place at the end.
      final badge = _in(tester, find.text('Day 3 of 7'));
      expect(badge.right, lessThanOrEqualTo(narrowWidth - 17));
    });

    testWidgets('shows the art behind the content when given', (tester) async {
      await _pump(tester, loginRewardWeek);
      expect(find.byType(AppIllustration), findsNothing);

      await _pump(tester, loginRewardWeek, art: AppImages.playResultsOwl);
      expect(find.byType(AppIllustration), findsOneWidget);
    });
  });
}
