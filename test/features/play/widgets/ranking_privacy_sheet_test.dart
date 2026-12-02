import 'package:classmeet/core/assets/app_icons.dart';
import 'package:classmeet/core/theme/app_colors.dart';
import 'package:classmeet/core/theme/app_radii.dart';
import 'package:classmeet/core/theme/app_theme.dart';
import 'package:classmeet/core/theme/app_typography.dart';
import 'package:classmeet/core/widgets/buttons/app_button.dart';
import 'package:classmeet/core/widgets/display/app_avatar.dart';
import 'package:classmeet/core/widgets/feedback/app_alert.dart';
import 'package:classmeet/core/widgets/layout/app_sheet.dart';
import 'package:classmeet/core/widgets/selection/app_radio.dart';
import 'package:classmeet/data/models/leaderboard.dart';
import 'package:classmeet/features/play/presentation/widgets/ranking_privacy_sheet.dart';
import 'package:classmeet/features/play/presentation/widgets/results_identity_tag.dart';
import 'package:classmeet/features/play/presentation/widgets/results_leaderboard_row.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../helpers/app_fonts.dart';
import '../results_test_helpers.dart';

final _sheet = find.byType(RankingPrivacySheet);
final _save = find.widgetWithText(AppButton, 'Save preference');
final _preview = find.byKey(const ValueKey('ranking-preview'));

Finder _option(RankingVisibility visibility) =>
    find.byKey(ValueKey('ranking-option-${visibility.name}'));

Finder _radio(RankingVisibility visibility) => find.descendant(
  of: _option(visibility),
  matching: find.byType(AppRadio<RankingVisibility>),
);

Future<void> _pump(
  WidgetTester tester, {
  RankingVisibility selected = RankingVisibility.nickname,
  ValueChanged<RankingVisibility>? onSelected,
  VoidCallback? onSave,
  bool busy = false,
  bool failed = false,
  Size size = const Size(428, 926),
  double textScale = 1,
}) async {
  if (textScale != 1) setTextScale(tester, textScale);
  useSize(tester, size);
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.light,
      home: Scaffold(
        body: Align(
          alignment: Alignment.bottomCenter,
          child: RankingPrivacySheet(
            username: 'Bryan',
            nickname: 'Owl_4821',
            selected: selected,
            entry: designYou,
            onSelected: onSelected ?? (_) {},
            onSave: onSave ?? () {},
            busy: busy,
            failed: failed,
          ),
        ),
      ),
    ),
  );
}

/// The preview row's pieces, as the row built them.
ResultsLeaderboardRow _previewRow(WidgetTester tester) =>
    tester.widget<ResultsLeaderboardRow>(_preview);

void main() {
  setUpAll(loadAppFonts);

  group('RankingPrivacySheet: the design (spec 133)', () {
    testWidgets('says what the design says', (tester) async {
      await _pump(tester);
      for (final text in [
        'How should you appear in rankings?',
        'Choose what other students see on leaderboards.',
        'Display name',
        'Nickname',
        'Anonymous',
        'Hide your identity on public rankings',
        'LEADERBOARD PREVIEW',
        'Save preference',
      ]) {
        expect(find.text(text), findsWidgets, reason: text);
      }
      expect(
        find.text(
          'This controls how your identity is displayed, not whether your '
          'score is included. A separate participation setting is needed to '
          'opt out of public rankings entirely.',
        ),
        findsOneWidget,
      );
    });

    testWidgets('the options name the username and the nickname', (
      tester,
    ) async {
      await _pump(tester);
      expect(
        find.descendant(
          of: _option(RankingVisibility.displayName),
          matching: find.text('Bryan'),
        ),
        findsOneWidget,
        reason: 'the username, not the design\'s "Bryan Ramos" (D-19)',
      );
      expect(
        find.descendant(
          of: _option(RankingVisibility.nickname),
          matching: find.text('Owl_4821'),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: _option(RankingVisibility.anonymous),
          matching: find.text('Hide your identity on public rankings'),
        ),
        findsOneWidget,
      );
    });

    testWidgets('lists the options in the order of the design', (tester) async {
      await _pump(tester);
      final tops = [
        for (final visibility in RankingVisibility.values)
          tester.getTopLeft(_option(visibility)).dy,
      ];
      expect(tops, [...tops]..sort());
      expect(RankingVisibility.values, [
        RankingVisibility.displayName,
        RankingVisibility.nickname,
        RankingVisibility.anonymous,
      ]);
    });

    testWidgets('the type is the design\'s: S1, C3, B1, C3, C3, C1', (
      tester,
    ) async {
      await _pump(tester);
      expectToken(
        styleOf(tester, 'How should you appear in rankings?'),
        AppTypography.s1,
        AppColors.grey900,
      );
      expectToken(
        styleOf(tester, 'Choose what other students see on leaderboards.'),
        AppTypography.c3,
        AppColors.grey500,
      );
      for (final visibility in RankingVisibility.values) {
        final label = find.descendant(
          of: _option(visibility),
          matching: find.text(visibility.label),
        );
        expectToken(
          tester.widget<Text>(label).style!,
          AppTypography.b1,
          AppColors.grey900,
        );
      }
      expectToken(
        styleOf(tester, 'Hide your identity on public rankings'),
        AppTypography.c3,
        AppColors.grey500,
      );
      expectToken(
        styleOf(tester, 'LEADERBOARD PREVIEW'),
        AppTypography.c3,
        AppColors.grey500,
      );
      expectToken(
        styleOf(tester, RankingPrivacySheet.note),
        AppTypography.c1,
        AppColors.grey500,
      );
    });

    testWidgets('is a sheet with the grabber, and the heading is a heading', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await _pump(tester);
      expect(find.byType(AppSheet), findsOneWidget);
      expect(find.byKey(const ValueKey('sheet-grabber')), findsOneWidget);
      expect(
        tester.getSemantics(find.text('How should you appear in rankings?')),
        isSemantics(
          label: 'How should you appear in rankings?',
          isHeader: true,
        ),
      );
      handle.dispose();
    });
  });

  group('RankingPrivacySheet: the radios', () {
    testWidgets('the chosen option has the dot, the others do not', (
      tester,
    ) async {
      for (final selected in RankingVisibility.values) {
        await _pump(tester, selected: selected);
        for (final visibility in RankingVisibility.values) {
          final radio = tester.widget<AppRadio<RankingVisibility>>(
            _radio(visibility),
          );
          expect(radio.value, visibility);
          expect(
            find.descendant(
              of: _radio(visibility),
              matching: find.byKey(const ValueKey('radio-dot')),
            ),
            visibility == selected ? findsOneWidget : findsNothing,
            reason: '$visibility with $selected chosen',
          );
        }
      }
    });

    testWidgets('a tap on a row, its text or its radio chooses it', (
      tester,
    ) async {
      final chosen = <RankingVisibility>[];
      await _pump(tester, onSelected: chosen.add);
      await tester.tap(find.text('Display name'));
      await tester.tap(find.text('Hide your identity on public rankings'));
      await tester.tap(_radio(RankingVisibility.anonymous));
      await tester.tap(_radio(RankingVisibility.displayName));
      expect(chosen, [
        RankingVisibility.displayName,
        RankingVisibility.anonymous,
        RankingVisibility.anonymous,
        RankingVisibility.displayName,
      ]);
    });

    testWidgets('a tap in the gap between two rows still chooses one', (
      tester,
    ) async {
      final chosen = <RankingVisibility>[];
      await _pump(tester, onSelected: chosen.add);
      final first = tester.getRect(_option(RankingVisibility.displayName));
      final second = tester.getRect(_option(RankingVisibility.nickname));
      // The 12 between the texts is the rows' own padding.
      await tester.tapAt(Offset(200, (first.bottom + second.top) / 2 - 1));
      expect(chosen, hasLength(1));
    });

    testWidgets('screen readers hear one radio button per option', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await _pump(tester);
      expect(
        tester.getSemantics(_option(RankingVisibility.nickname)),
        isSemantics(
          label: 'Nickname, Owl_4821',
          hasCheckedState: true,
          isChecked: true,
          isInMutuallyExclusiveGroup: true,
          hasTapAction: true,
        ),
      );
      expect(
        tester.getSemantics(_option(RankingVisibility.displayName)),
        isSemantics(
          label: 'Display name, Bryan',
          hasCheckedState: true,
          isChecked: false,
          isInMutuallyExclusiveGroup: true,
          hasTapAction: true,
        ),
      );
      handle.dispose();
    });
  });

  group('RankingPrivacySheet: the preview', () {
    testWidgets(
      'Nickname: Owl_4821 with the Nickname tag, as the design draws',
      (tester) async {
        await _pump(tester);
        expect(_previewRow(tester).preview, isTrue);
        expect(
          find.descendant(of: _preview, matching: find.text('Owl_4821')),
          findsOneWidget,
        );
        expect(
          tester
              .widget<ResultsIdentityTag>(
                find.descendant(
                  of: _preview,
                  matching: find.byType(ResultsIdentityTag),
                ),
              )
              .kind,
          ResultsIdentityTagKind.nickname,
        );
        for (final text in ['4', '6:59 · 80%', '16/20']) {
          expect(
            find.descendant(of: _preview, matching: find.text(text)),
            findsOneWidget,
            reason: text,
          );
        }
        final avatar = tester.widget<AppAvatar>(
          find.descendant(of: _preview, matching: find.byType(AppAvatar)),
        );
        expect(avatar.backgroundColor, AppColors.plume300);
        expect(avatar.showStatus, isTrue);
      },
    );

    testWidgets('Display name: the username, no tag', (tester) async {
      await _pump(tester, selected: RankingVisibility.displayName);
      expect(
        find.descendant(of: _preview, matching: find.text('Bryan')),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: _preview,
          matching: find.byType(ResultsIdentityTag),
        ),
        findsNothing,
      );
      final avatar = tester.widget<AppAvatar>(
        find.descendant(of: _preview, matching: find.byType(AppAvatar)),
      );
      expect(avatar.letter, 'Bryan');
      expect(avatar.backgroundColor, ResultsLeaderboardRow.avatarTint('Bryan'));
    });

    testWidgets('Anonymous: an alias with the Anonymous tag and a mask', (
      tester,
    ) async {
      await _pump(tester, selected: RankingVisibility.anonymous);
      expect(
        find.descendant(of: _preview, matching: find.text('Anonymous Owl')),
        findsOneWidget,
      );
      expect(RankingPrivacySheet.anonymousName, 'Anonymous Owl');
      expect(
        tester
            .widget<ResultsIdentityTag>(
              find.descendant(
                of: _preview,
                matching: find.byType(ResultsIdentityTag),
              ),
            )
            .kind,
        ResultsIdentityTagKind.anonymous,
      );
      final avatar = tester.widget<AppAvatar>(
        find.descendant(of: _preview, matching: find.byType(AppAvatar)),
      );
      expect(avatar.icon, AppIcons.venetianMask);
      expect(avatar.backgroundColor, AppColors.talon300);
    });

    testWidgets('follows the choice, and never says You', (tester) async {
      for (final selected in RankingVisibility.values) {
        await _pump(tester, selected: selected);
        expect(
          find.descendant(of: _preview, matching: find.text('You')),
          findsNothing,
          reason: '$selected',
        );
        expect(_previewRow(tester).entry.visibility, selected);
        expect(_previewRow(tester).entry.rank, 4, reason: 'the same row');
        expect(_previewRow(tester).onTap, isNull);
      }
    });

    testWidgets('the rows of the leaderboard are not a preview', (
      tester,
    ) async {
      await _pump(tester);
      expect(
        ResultsLeaderboardRow.tagOf(designYou),
        ResultsIdentityTagKind.you,
        reason: 'the page behind says You, the preview does not',
      );
    });

    test('previewEntry changes the name and the choice, nothing else', () {
      const sheet = RankingPrivacySheet(
        username: 'Bryan',
        nickname: 'Owl_4821',
        selected: RankingVisibility.nickname,
        entry: LeaderboardEntry(
          rank: 9,
          name: 'whatever',
          duration: Duration(minutes: 7, seconds: 1),
          percent: 55,
          correct: 11,
          total: 20,
          isYou: true,
        ),
        onSelected: _ignore,
        onSave: _noop,
      );
      final entry = sheet.previewEntry(RankingVisibility.displayName);
      expect(entry.name, 'Bryan');
      expect(entry.visibility, RankingVisibility.displayName);
      expect(entry.rank, 9);
      expect(entry.duration, const Duration(minutes: 7, seconds: 1));
      expect(entry.percent, 55);
      expect(entry.correct, 11);
      expect(entry.total, 20);
      expect(sheet.previewEntry(RankingVisibility.nickname).name, 'Owl_4821');
      expect(
        sheet.previewEntry(RankingVisibility.anonymous).name,
        'Anonymous Owl',
      );
      expect(sheet.captionOf(RankingVisibility.displayName), 'Bryan');
      expect(sheet.captionOf(RankingVisibility.nickname), 'Owl_4821');
      expect(
        sheet.captionOf(RankingVisibility.anonymous),
        'Hide your identity on public rankings',
      );
    });
  });

  group('RankingPrivacySheet: geometry (spec 133, 428 wide)', () {
    testWidgets(
      'the options are 372 wide, 50 tall (38 and 6 above and below)',
      (tester) async {
        await _pump(tester);
        const near = 0.5;
        final rects = [
          for (final visibility in RankingVisibility.values)
            tester.getRect(_option(visibility)),
        ];
        for (final rect in rects) {
          expect(rect.left, closeTo(28, near), reason: 'the 12 and 16 of spec');
          expect(rect.width, closeTo(372, near));
          expect(rect.height, closeTo(50, near));
        }
        expect(rects[1].top - rects[0].top, closeTo(50, near));
        expect(rects[2].top - rects[1].top, closeTo(50, near));
      },
    );

    testWidgets('a 24 radio, then the text 16 later, centred on the row', (
      tester,
    ) async {
      await _pump(tester);
      const near = 0.5;
      final row = tester.getRect(_option(RankingVisibility.nickname));
      final radio = tester.getRect(_radio(RankingVisibility.nickname));
      final label = tester.getRect(
        find.descendant(
          of: _option(RankingVisibility.nickname),
          matching: find.text('Nickname'),
        ),
      );
      final caption = tester.getRect(
        find.descendant(
          of: _option(RankingVisibility.nickname),
          matching: find.text('Owl_4821'),
        ),
      );
      expect(radio.size, const Size.square(24));
      expect(radio.left, closeTo(row.left, near));
      expect(radio.center.dy, closeTo(row.center.dy, near));
      expect(label.left - radio.right, closeTo(16, near));
      expect(label.height, closeTo(24, near), reason: 'B1 line');
      expect(caption.top, closeTo(label.bottom, near));
      expect(caption.height, closeTo(14, near), reason: 'C3 line');
    });

    testWidgets('the heading is 42 tall and 12 above the first option', (
      tester,
    ) async {
      await _pump(tester);
      const near = 0.5;
      final title = tester.getRect(
        find.text('How should you appear in rankings?'),
      );
      final subtitle = tester.getRect(
        find.text('Choose what other students see on leaderboards.'),
      );
      final first = tester.getRect(find.text('Display name'));
      expect(title.height, closeTo(28, near));
      expect(subtitle.top, closeTo(title.bottom, near));
      expect(
        subtitle.bottom - title.top,
        closeTo(42, near),
        reason: 'spec: 42',
      );
      expect(first.top - subtitle.bottom, closeTo(12, near));
    });

    testWidgets('a Grey-200 line under the options, 12 over the preview', (
      tester,
    ) async {
      await _pump(tester);
      const near = 0.5;
      final decorated = find.ancestor(
        of: _option(RankingVisibility.anonymous),
        matching: find.byType(DecoratedBox),
      );
      final line =
          tester.widget<DecoratedBox>(decorated.first).decoration
              as BoxDecoration;
      expect(
        (line.border! as Border).bottom,
        const BorderSide(color: AppColors.grey200),
      );
      final block = tester.getRect(decorated.first);
      final last = tester.getRect(_option(RankingVisibility.anonymous));
      // The last option's 6, the block's 6, then the 1 of the line.
      expect(block.bottom - last.bottom, closeTo(6 + 1, near));
      expect(
        tester.getTopLeft(_preview).dy -
            tester.getTopLeft(find.text('LEADERBOARD PREVIEW')).dy,
        greaterThan(0),
      );
    });

    testWidgets('the preview is a Grey-50 card, 98 tall, with 12 inside', (
      tester,
    ) async {
      await _pump(tester);
      const near = 0.5;
      final card = find.ancestor(
        of: find.text('LEADERBOARD PREVIEW'),
        matching: find.byType(DecoratedBox),
      );
      final decoration =
          tester.widget<DecoratedBox>(card.first).decoration as BoxDecoration;
      expect(decoration.color, AppColors.grey50);
      expect(
        decoration.borderRadius,
        const BorderRadius.all(Radius.circular(AppRadii.md)),
      );
      final rect = tester.getRect(card.first);
      expect(rect.left, closeTo(28, near));
      expect(rect.width, closeTo(372, near));
      expect(rect.height, closeTo(98, near), reason: 'spec: 98');
      final label = tester.getRect(find.text('LEADERBOARD PREVIEW'));
      final row = tester.getRect(_preview);
      expect(label.left - rect.left, closeTo(12, near));
      expect(label.top - rect.top, closeTo(12, near));
      expect(row.top - label.bottom, closeTo(12, near));
      expect(row.height, closeTo(48, near));
      expect(row.left - rect.left, closeTo(12, near));
      expect(rect.bottom - row.bottom, closeTo(12, near));
    });

    testWidgets('the note is three lines, 12 under the preview', (
      tester,
    ) async {
      await _pump(tester);
      const near = 0.5;
      final card = tester.getRect(
        find
            .ancestor(
              of: find.text('LEADERBOARD PREVIEW'),
              matching: find.byType(DecoratedBox),
            )
            .first,
      );
      final note = tester.getRect(find.text(RankingPrivacySheet.note));
      expect(note.top - card.bottom, closeTo(12, near));
      expect(note.height, closeTo(48, near), reason: 'spec: 3 lines of 16');
      expect(note.left, closeTo(28, near));
    });

    testWidgets(
      'the button is 48 tall, 24 in from the edges, 28 under the note',
      (tester) async {
        await _pump(tester);
        const near = 0.5;
        final button = tester.getRect(_save);
        final note = tester.getRect(find.text(RankingPrivacySheet.note));
        expect(button.height, closeTo(48, near));
        expect(button.left, closeTo(24, near));
        expect(button.right, closeTo(428 - 24, near));
        expect(button.top - note.bottom, closeTo(16 + 12, near));
        final widget = tester.widget<AppButton>(_save);
        expect(widget.style, AppButtonStyle.filled);
        expect(widget.size, AppButtonSize.large);
        expect(widget.expand, isTrue);
      },
    );

    testWidgets('sits at the bottom of the screen', (tester) async {
      await _pump(tester);
      expect(tester.getRect(_sheet).bottom, closeTo(926, 0.5));
    });
  });

  group('RankingPrivacySheet: saving', () {
    testWidgets('the button saves, once per tap', (tester) async {
      var saves = 0;
      await _pump(tester, onSave: () => saves++);
      expect(tester.widget<AppButton>(_save).onPressed, isNotNull);
      await tester.tap(_save);
      expect(saves, 1);
      await tester.tap(_save);
      expect(saves, 2);
    });

    testWidgets('no notice before anything went wrong', (tester) async {
      await _pump(tester);
      expect(find.byType(AppAlert), findsNothing);
    });

    testWidgets('busy: the button waits and the options take no taps', (
      tester,
    ) async {
      var saves = 0;
      final chosen = <RankingVisibility>[];
      await _pump(
        tester,
        busy: true,
        onSave: () => saves++,
        onSelected: chosen.add,
      );
      expect(tester.widget<AppButton>(_save).onPressed, isNull);
      await tester.tap(_save, warnIfMissed: false);
      await tester.tap(find.text('Display name'), warnIfMissed: false);
      await tester.tap(
        _radio(RankingVisibility.anonymous),
        warnIfMissed: false,
      );
      expect(saves, 0);
      expect(chosen, isEmpty);
      // It looks as it did, only waiting: the choice is still shown.
      expect(
        find.descendant(
          of: _radio(RankingVisibility.nickname),
          matching: find.byKey(const ValueKey('radio-dot')),
        ),
        findsOneWidget,
      );
    });

    testWidgets('failed: a notice above the button, which tries again', (
      tester,
    ) async {
      var saves = 0;
      await _pump(tester, failed: true, onSave: () => saves++);
      final alert = tester.widget<AppAlert>(find.byType(AppAlert));
      expect(alert.tone, AppAlertTone.error);
      expect(alert.title, "Couldn't save your preference");
      expect(alert.message, 'Please check your connection and try again.');
      expect(find.text("Couldn't save your preference"), findsOneWidget);
      expect(
        tester.getRect(find.byType(AppAlert)).bottom,
        lessThan(tester.getRect(_save).top),
      );
      expect(
        tester.getRect(_save).top -
            tester.getRect(find.byType(AppAlert)).bottom,
        closeTo(12, 0.5),
      );
      expect(tester.widget<AppButton>(_save).onPressed, isNotNull);
      await tester.tap(_save);
      expect(saves, 1);
    });

    testWidgets('failed: the options still take taps', (tester) async {
      final chosen = <RankingVisibility>[];
      await _pump(tester, failed: true, onSelected: chosen.add);
      await tester.tap(find.text('Display name'));
      expect(chosen, [RankingVisibility.displayName]);
    });
  });

  group('RankingPrivacySheet: narrow and large', () {
    for (final size in resultsSizes) {
      for (final scale in [1.0, largeText]) {
        final where =
            '${size.width.toInt()}×${size.height.toInt()}, text ×$scale';

        testWidgets('fits at $where', (tester) async {
          await _pump(tester, size: size, textScale: scale);
          expect(tester.takeException(), isNull);
          // The button stays on screen, whatever the text size.
          final button = tester.getRect(_save);
          expect(button.bottom, lessThanOrEqualTo(size.height));
          expect(button.left, greaterThanOrEqualTo(0));
          expect(button.right, lessThanOrEqualTo(size.width));
          for (final visibility in RankingVisibility.values) {
            await _pump(
              tester,
              selected: visibility,
              size: size,
              textScale: scale,
            );
            expect(tester.takeException(), isNull, reason: '$visibility');
          }
        });

        testWidgets('fits with a notice at $where', (tester) async {
          await _pump(tester, size: size, textScale: scale, failed: true);
          expect(tester.takeException(), isNull);
          expect(tester.getRect(_save).bottom, lessThanOrEqualTo(size.height));
        });
      }
    }

    testWidgets('a long name is cut in the preview, not the sheet', (
      tester,
    ) async {
      useSize(tester, const Size(360, 640));
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          home: Scaffold(
            body: Align(
              alignment: Alignment.bottomCenter,
              child: RankingPrivacySheet(
                username:
                    'A very long username that cannot fit anywhere at all',
                nickname: 'Owl_4821',
                selected: RankingVisibility.displayName,
                entry: designYou,
                onSelected: (_) {},
                onSave: () {},
              ),
            ),
          ),
        ),
      );
      expect(tester.takeException(), isNull);
    });

    testWidgets('a sheet taller than the screen scrolls, the button stays', (
      tester,
    ) async {
      await _pump(
        tester,
        size: const Size(360, 480),
        textScale: largeText,
        failed: true,
      );
      expect(tester.takeException(), isNull);
      expect(tester.getRect(_save).bottom, lessThanOrEqualTo(480));
      expect(
        find.descendant(
          of: find.byType(AppSheet),
          matching: find.byType(SingleChildScrollView),
        ),
        findsOneWidget,
      );
    });
  });
}

void _ignore(RankingVisibility _) {}

void _noop() {}
