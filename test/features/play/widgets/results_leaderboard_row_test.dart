import 'package:classmeet/core/assets/app_icons.dart';
import 'package:classmeet/core/theme/app_colors.dart';
import 'package:classmeet/core/theme/app_radii.dart';
import 'package:classmeet/core/theme/app_typography.dart';
import 'package:classmeet/core/widgets/display/app_avatar.dart';
import 'package:classmeet/data/fakes/samples/leaderboard_samples.dart';
import 'package:classmeet/data/models/leaderboard.dart';
import 'package:classmeet/features/play/presentation/widgets/results_identity_tag.dart';
import 'package:classmeet/features/play/presentation/widgets/results_leaderboard_row.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart' show RenderParagraph;
import 'package:flutter_test/flutter_test.dart';

import '../../../helpers/app_fonts.dart';
import '../results_test_helpers.dart';

/// The width of a row on the 428 frame: the page's 16 and the rows' 8 at each
/// side.
const _rowWidth = 380.0;

final _row = find.byType(ResultsLeaderboardRow);
final _tag = find.byType(ResultsIdentityTag);
final _avatar = find.byType(AppAvatar);

LeaderboardEntry get _joshua => sampleLeaderboard[0];
LeaderboardEntry get _bigMac => sampleLeaderboard[1];
LeaderboardEntry get _hoot => sampleLeaderboard[2];
LeaderboardEntry get _you => sampleLeaderboard[3];

Future<void> _pump(
  WidgetTester tester,
  LeaderboardEntry entry, {
  bool preview = false,
  VoidCallback? onTap,
  String? tapHint,
  double width = _rowWidth,
  double textScale = 1,
}) => pumpResultsWidget(
  tester,
  ResultsLeaderboardRow(
    entry: entry,
    preview: preview,
    onTap: onTap,
    tapHint: tapHint,
  ),
  width: width,
  textScale: textScale,
);

/// The circle with the rank (30 across, not the avatar's status dot).
Finder _rankCircle(WidgetTester tester) => find.byElementPredicate((element) {
  final widget = element.widget;
  if (widget is! DecoratedBox) return false;
  final decoration = widget.decoration;
  if (decoration is! BoxDecoration || decoration.shape != BoxShape.circle) {
    return false;
  }
  final box = element.renderObject;
  return box is RenderBox &&
      box.hasSize &&
      box.size == const Size.square(ResultsLeaderboardRow.rankSize);
});

Color? _fill(WidgetTester tester, Finder box) =>
    (tester.widget<DecoratedBox>(box).decoration as BoxDecoration).color;

/// The highlight behind the row: the one decoration with a gradient.
Finder get _highlight => find.descendant(
  of: _row,
  matching: find.byWidgetPredicate(
    (w) =>
        w is DecoratedBox &&
        w.decoration is BoxDecoration &&
        (w.decoration as BoxDecoration).gradient != null,
  ),
);

AppAvatar _avatarWidget(WidgetTester tester) =>
    tester.widget<AppAvatar>(_avatar);

void main() {
  setUpAll(loadAppFonts);

  group('ResultsLeaderboardRow: the design\'s rows', () {
    testWidgets('1: Joshua Rosales, no tag, a Sprout-300 J', (tester) async {
      await _pump(tester, _joshua);
      expect(find.text('1'), findsOneWidget);
      expect(find.text('Joshua Rosales'), findsOneWidget);
      expect(find.text('4:12 · 100%'), findsOneWidget);
      expect(find.text('20/20'), findsOneWidget);
      expect(_tag, findsNothing, reason: 'a display name has no tag');
      expect(_avatarWidget(tester).letter, 'Joshua Rosales');
      expect(_avatarWidget(tester).backgroundColor, AppColors.sprout300);
      expect(_fill(tester, _rankCircle(tester)), AppColors.talon300);
      expect(styleOf(tester, '1').color, AppColors.talon700);
      expect(_highlight, findsNothing);
    });

    testWidgets('2: Big Mac with the Nickname tag, a Sky-500 B', (
      tester,
    ) async {
      await _pump(tester, _bigMac);
      expect(find.text('2'), findsOneWidget);
      expect(find.text('Big Mac'), findsOneWidget);
      expect(find.text('5:03 · 95%'), findsOneWidget);
      expect(find.text('19/20'), findsOneWidget);
      expect(find.text('Nickname'), findsOneWidget);
      expect(
        tester.widget<ResultsIdentityTag>(_tag).kind,
        ResultsIdentityTagKind.nickname,
      );
      expect(_avatarWidget(tester).letter, 'Big Mac');
      expect(_avatarWidget(tester).backgroundColor, AppColors.sky500);
      expect(_fill(tester, _rankCircle(tester)), AppColors.grey300);
      expect(styleOf(tester, '2').color, AppColors.grey500);
    });

    testWidgets('3: Anonymous Hoot with the Anonymous tag and a mask', (
      tester,
    ) async {
      await _pump(tester, _hoot);
      expect(find.text('3'), findsOneWidget);
      expect(find.text('Anonymous Hoot'), findsOneWidget);
      expect(find.text('5:58 · 90%'), findsOneWidget);
      expect(find.text('18/20'), findsOneWidget);
      expect(find.text('Anonymous'), findsOneWidget);
      expect(
        tester.widget<ResultsIdentityTag>(_tag).kind,
        ResultsIdentityTagKind.anonymous,
      );
      final avatar = _avatarWidget(tester);
      expect(avatar.icon, AppIcons.venetianMask);
      expect(avatar.letter, isNull, reason: 'a mask, not a letter');
      expect(avatar.backgroundColor, AppColors.talon300);
      expect(_fill(tester, _rankCircle(tester)), AppColors.grey300);
    });

    testWidgets('4: you, Owl_4821 with the You tag, highlighted', (
      tester,
    ) async {
      await _pump(tester, _you);
      expect(find.text('4'), findsOneWidget);
      expect(find.text('Owl_4821'), findsOneWidget);
      expect(find.text('6:59 · 80%'), findsOneWidget);
      expect(find.text('16/20'), findsOneWidget);
      expect(find.text('You'), findsOneWidget);
      expect(
        find.text('Nickname'),
        findsNothing,
        reason: 'You takes its place',
      );
      expect(
        tester.widget<ResultsIdentityTag>(_tag).kind,
        ResultsIdentityTagKind.you,
      );
      expect(_avatarWidget(tester).backgroundColor, AppColors.plume300);
      expect(_fill(tester, _rankCircle(tester)), AppColors.sprout300);
      expect(styleOf(tester, '4').color, AppColors.sprout900);
      expect(_highlight, findsOneWidget);
    });

    testWidgets('every avatar is a 48 circle with the status dot', (
      tester,
    ) async {
      for (final entry in sampleLeaderboard) {
        await _pump(tester, entry);
        final avatar = _avatarWidget(tester);
        expect(avatar.size, AppAvatarSize.large, reason: entry.name);
        expect(avatar.showStatus, isTrue, reason: entry.name);
        expect(tester.getSize(_avatar), const Size.square(48));
      }
    });
  });

  group('ResultsLeaderboardRow: the type', () {
    testWidgets('name B3, stats C3 Grey-500, score C2, rank B3 Bold', (
      tester,
    ) async {
      await _pump(tester, _bigMac);
      expectToken(
        styleOf(tester, 'Big Mac'),
        AppTypography.b3,
        AppColors.grey900,
      );
      expectToken(
        styleOf(tester, '5:03 · 95%'),
        AppTypography.c3,
        AppColors.grey500,
      );
      expectToken(
        styleOf(tester, '19/20'),
        AppTypography.c2,
        AppColors.grey900,
      );
      final rank = styleOf(tester, '2');
      expect(rank.fontSize, AppTypography.b3Bold.fontSize);
      expect(rank.fontWeight, AppTypography.b3Bold.fontWeight);
    });
  });

  group('ResultsLeaderboardRow: geometry (spec 132, "Frame 1210")', () {
    testWidgets('is 56 tall: the 48 avatar with 4 above and below', (
      tester,
    ) async {
      await _pump(tester, _bigMac);
      expect(tester.getSize(_row), const Size(_rowWidth, 56));
    });

    testWidgets('lays the rank, avatar and name out 8 apart, 8 in', (
      tester,
    ) async {
      await _pump(tester, _bigMac);
      const near = 0.5;
      final rank = rectIn(tester, _row, _rankCircle(tester));
      final avatar = rectIn(tester, _row, _avatar);
      final name = rectIn(tester, _row, find.text('Big Mac'));
      final stats = rectIn(tester, _row, find.text('5:03 · 95%'));
      final score = rectIn(tester, _row, find.text('19/20'));
      expect(rank.size, const Size.square(30));
      expect(rank.left, closeTo(8, near));
      expect(avatar.left, closeTo(8 + 30 + 8, near));
      expect(avatar.top, closeTo(4, near));
      expect(name.left, closeTo(8 + 30 + 8 + 48 + 8, near));
      expect(stats.left, closeTo(name.left, near));
      expect(stats.top, closeTo(name.bottom, near), reason: 'no gap');
      expect(score.right, closeTo(_rowWidth - 8, near));
      // Centred on the row.
      expect(rank.center.dy, closeTo(28, near));
      expect(score.center.dy, closeTo(28, near));
      expect(avatar.center.dy, closeTo(28, near));
    });

    testWidgets('the tag follows the name 10 later, centred on it', (
      tester,
    ) async {
      await _pump(tester, _bigMac);
      final name = tester.getRect(find.text('Big Mac'));
      final tag = tester.getRect(_tag);
      expect(tag.left - name.right, closeTo(10, 0.5), reason: 'spec: gap 10');
      expect(tag.center.dy, closeTo(name.center.dy, 0.5));
    });

    testWidgets('the highlight is a fade to Sprout-300 across the row, r20', (
      tester,
    ) async {
      await _pump(tester, _you);
      final box = tester.widget<DecoratedBox>(_highlight);
      final decoration = box.decoration as BoxDecoration;
      final gradient = decoration.gradient! as LinearGradient;
      expect(gradient.begin, Alignment.centerLeft);
      expect(gradient.end, Alignment.centerRight);
      expect(gradient.colors.first, AppColors.sprout300.withValues(alpha: 0));
      expect(gradient.colors.last, AppColors.sprout300);
      expect(
        decoration.borderRadius,
        const BorderRadius.all(Radius.circular(AppRadii.lg)),
      );
      expect(ResultsLeaderboardRow.highlightRadius, 20);
      expect(tester.getSize(_highlight), const Size(_rowWidth, 56));
    });
  });

  group('ResultsLeaderboardRow: the preview look (133)', () {
    testWidgets('is 48 tall with nothing around it', (tester) async {
      await _pump(tester, _bigMac, preview: true);
      expect(tester.getSize(_row), const Size(_rowWidth, 48));
      const near = 0.5;
      expect(rectIn(tester, _row, _rankCircle(tester)).left, closeTo(0, near));
      expect(rectIn(tester, _row, _avatar).left, closeTo(38, near));
      expect(
        rectIn(tester, _row, find.text('19/20')).right,
        closeTo(_rowWidth, near),
      );
    });

    testWidgets('the rank circle is muted: Grey-100 with a Grey-400 number', (
      tester,
    ) async {
      await _pump(tester, _you, preview: true);
      expect(_fill(tester, _rankCircle(tester)), AppColors.grey100);
      expect(styleOf(tester, '4').color, AppColors.grey400);
    });

    testWidgets('the user\'s own row is not highlighted and has no You tag', (
      tester,
    ) async {
      await _pump(tester, _you, preview: true);
      expect(_highlight, findsNothing);
      expect(find.text('You'), findsNothing);
      // It wears the tag of how it appears: a nickname.
      expect(
        tester.widget<ResultsIdentityTag>(_tag).kind,
        ResultsIdentityTagKind.nickname,
      );
    });

    testWidgets('a display name has no tag, an anonymous one has', (
      tester,
    ) async {
      await _pump(
        tester,
        _you.copyWith(visibility: RankingVisibility.displayName),
        preview: true,
      );
      expect(_tag, findsNothing);
      await _pump(
        tester,
        _you.copyWith(visibility: RankingVisibility.anonymous),
        preview: true,
      );
      expect(
        tester.widget<ResultsIdentityTag>(_tag).kind,
        ResultsIdentityTagKind.anonymous,
      );
      expect(_avatarWidget(tester).icon, AppIcons.venetianMask);
    });
  });

  group('ResultsLeaderboardRow: what it works out', () {
    test('a time is minutes and seconds, hours from an hour on', () {
      String label(Duration d) => ResultsLeaderboardRow.durationLabel(d);
      expect(label(const Duration(minutes: 4, seconds: 12)), '4:12');
      expect(label(const Duration(minutes: 5, seconds: 3)), '5:03');
      expect(label(const Duration(seconds: 5)), '0:05');
      expect(label(Duration.zero), '0:00');
      expect(label(const Duration(minutes: 59, seconds: 59)), '59:59');
      expect(
        label(const Duration(hours: 1, minutes: 2, seconds: 3)),
        '1:02:03',
      );
      expect(label(const Duration(hours: 10)), '10:00:00');
    });

    test('the lines read as the design writes them', () {
      expect(ResultsLeaderboardRow.statsLabel(_joshua), '4:12 · 100%');
      expect(ResultsLeaderboardRow.statsLabel(_you), '6:59 · 80%');
      expect(ResultsLeaderboardRow.scoreLabel(_joshua), '20/20');
      expect(ResultsLeaderboardRow.scoreLabel(_you), '16/20');
    });

    test(
      'an avatar takes its tint from the first letter, as the design has',
      () {
        Color tint(String name) => ResultsLeaderboardRow.avatarTint(name);
        expect(tint('Joshua Rosales'), AppColors.sprout300);
        expect(tint('Big Mac'), AppColors.sky500);
        expect(tint('Owl_4821'), AppColors.plume300);
        expect(tint('joshua'), tint('Joshua'), reason: 'not case sensitive');
        expect(
          tint('  Big Mac'),
          tint('Big Mac'),
          reason: 'spaces do not count',
        );
        expect(tint('Bryan'), tint('Big Mac'), reason: 'the same letter');
        // Any name has one of the three, even an empty one or a symbol.
        for (final name in ['', '   ', '7', '_x', 'Ñandú', '日本']) {
          expect(
            ResultsLeaderboardRow.avatarTints,
            contains(tint(name)),
            reason: '"$name"',
          );
        }
      },
    );

    test('the rank circle: first gold, you green, the rest grey', () {
      ResultsRankLook look(LeaderboardEntry e, {bool preview = false}) =>
          ResultsLeaderboardRow.rankLook(e, preview: preview);
      expect(look(_joshua), ResultsRankLook.first);
      expect(look(_bigMac), ResultsRankLook.other);
      expect(look(_hoot), ResultsRankLook.other);
      expect(look(_you), ResultsRankLook.you);
      expect(
        look(_you.copyWith(rank: 1)),
        ResultsRankLook.you,
        reason: 'the user\'s row stays green in first place',
      );
      expect(look(_joshua.copyWith(rank: 12)), ResultsRankLook.other);
      expect(look(_joshua, preview: true), ResultsRankLook.preview);
      expect(look(_you, preview: true), ResultsRankLook.preview);
    });

    test('the tag says how the student appears, You for the user', () {
      ResultsIdentityTagKind? tag(LeaderboardEntry e, {bool preview = false}) =>
          ResultsLeaderboardRow.tagOf(e, preview: preview);
      expect(tag(_joshua), isNull);
      expect(tag(_bigMac), ResultsIdentityTagKind.nickname);
      expect(tag(_hoot), ResultsIdentityTagKind.anonymous);
      expect(tag(_you), ResultsIdentityTagKind.you);
      expect(tag(_you, preview: true), ResultsIdentityTagKind.nickname);
      expect(
        tag(_you.copyWith(visibility: RankingVisibility.displayName)),
        ResultsIdentityTagKind.you,
        reason: 'You, whatever the user shows',
      );
      expect(
        tag(
          _you.copyWith(visibility: RankingVisibility.displayName),
          preview: true,
        ),
        isNull,
      );
    });
  });

  group('ResultsLeaderboardRow: taps and screen readers', () {
    testWidgets('a row with onTap is a button that reads the whole row', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      var taps = 0;
      await _pump(tester, _you, onTap: () => taps++, tapHint: 'Change it');
      expect(
        tester.getSemantics(_row),
        isSemantics(
          label: 'Rank 4, Owl_4821, You, 6:59, 80%, 16 of 20 correct',
          hint: 'Change it',
          isButton: true,
          hasTapAction: true,
        ),
      );
      await tester.tap(_row);
      expect(taps, 1);
      handle.dispose();
    });

    testWidgets('the hint is read for a button only', (tester) async {
      final handle = tester.ensureSemantics();
      await _pump(tester, _you, tapHint: 'Change it');
      expect(
        tester.getSemantics(_row),
        isSemantics(
          label: 'Rank 4, Owl_4821, You, 6:59, 80%, 16 of 20 correct',
          hint: '',
        ),
      );
      handle.dispose();
    });

    testWidgets('a row without onTap is plain, and a tap does nothing', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await _pump(tester, _bigMac);
      expect(
        tester.getSemantics(_row),
        isSemantics(
          label: 'Rank 2, Big Mac, Nickname, 5:03, 95%, 19 of 20 correct',
        ),
      );
      expect(
        find.descendant(of: _row, matching: find.byType(GestureDetector)),
        findsNothing,
      );
      handle.dispose();
    });

    test('the label of a student with no tag leaves it out', () {
      expect(
        ResultsLeaderboardRow.semanticLabelOf(_joshua),
        'Rank 1, Joshua Rosales, 4:12, 100%, 20 of 20 correct',
      );
    });

    testWidgets('the whole row takes the tap, the gaps in it too', (
      tester,
    ) async {
      var taps = 0;
      await _pump(tester, _you, onTap: () => taps++);
      final box = tester.getRect(_row);
      await tester.tapAt(box.topLeft + const Offset(2, 2));
      await tester.tapAt(box.center);
      await tester.tapAt(box.bottomRight - const Offset(2, 2));
      expect(taps, 3);
    });
  });

  group('ResultsLeaderboardRow: narrow rows', () {
    testWidgets('a tag that does not fit beside its name drops under it', (
      tester,
    ) async {
      // 328 less 16 is the row of a 360 screen.
      await _pump(tester, _hoot, width: 312);
      expect(tester.takeException(), isNull);
      final name = tester.getRect(find.text('Anonymous Hoot'));
      final tag = tester.getRect(_tag);
      expect(tag.top, greaterThanOrEqualTo(name.bottom - 0.5));
      expect(
        find.text('Anonymous Hoot'),
        findsOneWidget,
        reason: 'the name is not cut',
      );
      // Still inside the 56 of the row, which the avatar sets.
      expect(tester.getSize(_row).height, 56);
    });

    testWidgets('a name too long for the row alone is cut', (tester) async {
      await _pump(
        tester,
        _bigMac.copyWith(name: 'A very long name that cannot possibly fit'),
        width: 312,
      );
      expect(tester.takeException(), isNull);
      final cut = tester
          .renderObjectList<RenderParagraph>(
            find.text('A very long name that cannot possibly fit'),
          )
          .any((paragraph) => paragraph.didExceedMaxLines);
      expect(cut, isTrue);
    });

    testWidgets('a rank in the hundreds stays in its circle', (tester) async {
      await _pump(tester, _bigMac.copyWith(rank: 123), textScale: largeText);
      expect(tester.takeException(), isNull);
      final circle = tester.getRect(_rankCircle(tester));
      expect(circle.size, const Size.square(30));
      expect(
        tester.getRect(find.text('123')).width,
        lessThanOrEqualTo(30),
        reason: 'scaled down to fit',
      );
    });

    for (final width in [312.0, _rowWidth]) {
      for (final scale in [1.0, largeText]) {
        testWidgets('every design row fits at $width, text ×$scale', (
          tester,
        ) async {
          for (final entry in sampleLeaderboard) {
            await _pump(tester, entry, width: width, textScale: scale);
            expect(tester.takeException(), isNull, reason: entry.name);
            await _pump(
              tester,
              entry,
              width: width,
              textScale: scale,
              preview: true,
            );
            expect(tester.takeException(), isNull, reason: entry.name);
          }
        });
      }
    }
  });
}
