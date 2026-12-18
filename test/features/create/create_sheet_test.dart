import 'dart:async';

import 'package:classmeet/core/assets/app_icons.dart';
import 'package:classmeet/core/router/app_bottom_nav.dart';
import 'package:classmeet/core/router/routes.dart';
import 'package:classmeet/core/theme/app_colors.dart';
import 'package:classmeet/core/theme/app_semantic_colors.dart';
import 'package:classmeet/core/theme/app_theme.dart';
import 'package:classmeet/core/theme/app_typography.dart';
import 'package:classmeet/core/widgets/display/app_badge.dart';
import 'package:classmeet/core/widgets/layout/app_sheet.dart';
import 'package:classmeet/data/models/create.dart';
import 'package:classmeet/data/models/wallet.dart';
import 'package:classmeet/features/create/presentation/widgets/create_sheet.dart';
import 'package:classmeet/features/create/presentation/widgets/create_tool_row.dart';
import 'package:classmeet/features/profile/application/profile_providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/app_fonts.dart';
import 'create_test_helpers.dart';

/// Where each tool opens, written out (not derived from the code under test).
final _routes = {
  CreateTool.quizzes: Routes.quizSource,
  CreateTool.flashcards: Routes.createFlashcards,
  CreateTool.visualSummaries: Routes.createVisualSummary,
  CreateTool.stepByStep: Routes.createExplain,
  CreateTool.readingSummaries: Routes.createReadingSummary,
  CreateTool.manualQuiz: Routes.manualQuiz,
  CreateTool.manualReviewer: Routes.writeReviewer,
};

/// One row, [width] wide, at the top left of a plain screen.
Future<void> pumpRow(
  WidgetTester tester, {
  CreateTool tool = CreateTool.quizzes,
  double width = 370,
  bool highlighted = false,
  Color freeTodayColor = AppColors.talon500,
  VoidCallback? onTap,
  double textScale = 1,
}) {
  return tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.light,
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(
          context,
        ).copyWith(textScaler: TextScaler.linear(textScale)),
        child: child!,
      ),
      home: Scaffold(
        body: Align(
          alignment: Alignment.topLeft,
          child: SizedBox(
            width: width,
            child: CreateToolRow(
              key: ValueKey('create-tool-${tool.name}'),
              tool: tool,
              highlighted: highlighted,
              freeTodayColor: freeTodayColor,
              onTap: onTap ?? () {},
            ),
          ),
        ),
      ),
    ),
  );
}

Finder _in(Finder row, Finder what) => find.descendant(of: row, matching: what);

/// The fill of the row.
Color? _fill(WidgetTester tester, Finder row) {
  final box = tester.widget<DecoratedBox>(
    _in(row, find.byType(DecoratedBox)).first,
  );
  return (box.decoration as BoxDecoration).color;
}

Color? _iconColor(WidgetTester tester, Finder row, IconData icon) =>
    tester.widget<Icon>(_in(row, find.byIcon(icon))).color;

TextStyle? _textStyle(WidgetTester tester, Finder row, String text) =>
    tester.widget<Text>(_in(row, find.text(text))).style;

void main() {
  // Real type, so the wraps and sizes are the shipped ones.
  setUpAll(loadAppFonts);

  const colors = AppSemanticColors.light;

  group('CreateToolRow', () {
    for (final (tool, cost) in [
      (CreateTool.quizzes, '2'),
      (CreateTool.flashcards, '1'),
      (CreateTool.visualSummaries, '1'),
      (CreateTool.stepByStep, '1'),
    ]) {
      testWidgets('${tool.label} costs $cost: coins and the number', (
        tester,
      ) async {
        await pumpRow(tester, tool: tool);
        final row = toolRow(tool);
        expect(_in(row, find.text(tool.label)), findsOneWidget);
        expect(_in(row, find.text(tool.caption)), findsOneWidget);
        expect(_in(row, find.byIcon(AppIcons.coins)), findsOneWidget);
        expect(_in(row, find.text(cost)), findsOneWidget);
        expect(_in(row, find.text('free')), findsNothing);
        expect(_in(row, find.text('free today')), findsNothing);
        // The icon of the tool, and the chevron.
        expect(
          _in(row, find.byIcon(CreateToolRow.iconFor(tool))),
          findsOneWidget,
        );
        expect(_in(row, find.byIcon(AppIcons.chevronRight)), findsOneWidget);
        // The number sits 6 right of the 16 coins icon.
        final coins = tester.getRect(_in(row, find.byIcon(AppIcons.coins)));
        expect(coins.size, const Size(16, 16));
        expect(
          tester.getTopLeft(_in(row, find.text(cost))).dx - coins.right,
          6,
        );
      });
    }

    for (final (tool, label) in [
      (CreateTool.readingSummaries, 'free today'),
      (CreateTool.manualQuiz, 'free'),
      (CreateTool.manualReviewer, 'free'),
    ]) {
      testWidgets('${tool.label} reads "$label", with no coins', (
        tester,
      ) async {
        await pumpRow(tester, tool: tool);
        final row = toolRow(tool);
        expect(_in(row, find.text(label)), findsOneWidget);
        expect(_in(row, find.byIcon(AppIcons.coins)), findsNothing);
        expect(_in(row, find.byIcon(AppIcons.chevronRight)), findsOneWidget);
      });
    }

    testWidgets('each tool has the icon of the design', (tester) async {
      expect(
        CreateToolRow.iconFor(CreateTool.quizzes),
        AppIcons.clipboardCheck,
      );
      expect(CreateToolRow.iconFor(CreateTool.flashcards), AppIcons.layers);
      expect(
        CreateToolRow.iconFor(CreateTool.visualSummaries),
        AppIcons.network,
      );
      expect(CreateToolRow.iconFor(CreateTool.stepByStep), AppIcons.alignLeft);
      expect(
        CreateToolRow.iconFor(CreateTool.readingSummaries),
        AppIcons.bookOpen,
      );
      expect(CreateToolRow.iconFor(CreateTool.manualQuiz), AppIcons.bookOpen);
    });

    testWidgets('is 64 tall with radius 16 and padding 12', (tester) async {
      await pumpRow(tester);
      final row = toolRow(CreateTool.quizzes);
      expect(tester.getSize(row), const Size(370, 64));
      final box = tester.widget<DecoratedBox>(
        _in(row, find.byType(DecoratedBox)).first,
      );
      expect(
        (box.decoration as BoxDecoration).borderRadius,
        const BorderRadius.all(Radius.circular(16)),
      );
      final origin = tester.getTopLeft(row);
      // The 24 icon 12 in, the text 12 after it, the title 24 over the
      // caption's 16.
      final icon = tester.getRect(
        _in(row, find.byIcon(AppIcons.clipboardCheck)),
      );
      expect(icon.left - origin.dx, 12);
      expect(icon.size, const Size(24, 24));
      final title = tester.getRect(_in(row, find.text('Quizzes')));
      expect(title.left - origin.dx, 12 + 24 + 12);
      expect(title.height, 24);
      expect(title.top - origin.dy, 12);
      final caption = tester.getRect(
        _in(row, find.text('Test your knowledge as you go')),
      );
      expect(caption.top, title.bottom);
      expect(caption.height, 16);
      // The chevron: 24 centred in a 40 slot, 12 from the right edge.
      final chevron = tester.getRect(
        _in(row, find.byIcon(AppIcons.chevronRight)),
      );
      expect(chevron.size, const Size(24, 24));
      expect(tester.getTopRight(row).dx - chevron.right, 12 + 8);
      expect(chevron.center.dy, tester.getCenter(row).dy);
    });

    testWidgets('normal look: Grey-50, Sage-500 icons, Talon-500 cost', (
      tester,
    ) async {
      await pumpRow(tester);
      final row = toolRow(CreateTool.quizzes);
      expect(_fill(tester, row), AppColors.grey50);
      expect(
        _iconColor(tester, row, AppIcons.clipboardCheck),
        AppColors.sage500,
      );
      expect(_iconColor(tester, row, AppIcons.chevronRight), AppColors.sage500);
      expect(
        _textStyle(tester, row, 'Quizzes'),
        AppTypography.interB1.copyWith(color: AppColors.grey900),
      );
      expect(
        _textStyle(tester, row, 'Test your knowledge as you go'),
        AppTypography.c1.copyWith(color: AppColors.grey500),
      );
      expect(_iconColor(tester, row, AppIcons.coins), AppColors.talon500);
      expect(
        _textStyle(tester, row, '2'),
        AppTypography.buttonTiny.copyWith(color: AppColors.talon500),
      );
    });

    testWidgets(
      '"free today" takes the colour of its screen; "free" is Sage-500',
      (tester) async {
        // The sheet (119): Talon-500.
        await pumpRow(tester, tool: CreateTool.readingSummaries);
        expect(
          _textStyle(
            tester,
            toolRow(CreateTool.readingSummaries),
            'free today',
          )?.color,
          AppColors.talon500,
        );
        // The screen (121): Sprout-500.
        await pumpRow(
          tester,
          tool: CreateTool.readingSummaries,
          freeTodayColor: AppColors.sprout500,
        );
        expect(
          _textStyle(
            tester,
            toolRow(CreateTool.readingSummaries),
            'free today',
          )?.color,
          AppColors.sprout500,
        );
        // "free" does not follow it.
        await pumpRow(
          tester,
          tool: CreateTool.manualQuiz,
          freeTodayColor: AppColors.sprout500,
        );
        expect(
          _textStyle(tester, toolRow(CreateTool.manualQuiz), 'free'),
          AppTypography.buttonTiny.copyWith(color: AppColors.sage500),
        );
      },
    );

    /// Checks every colour of the pressed look on [tool]'s row.
    void expectPressed(WidgetTester tester, CreateTool tool) {
      final row = toolRow(tool);
      expect(_fill(tester, row), AppColors.sage500);
      expect(
        _iconColor(tester, row, CreateToolRow.iconFor(tool)),
        AppColors.white,
      );
      expect(_iconColor(tester, row, AppIcons.chevronRight), AppColors.white);
      expect(_textStyle(tester, row, tool.label)?.color, AppColors.white);
      // The caption is white at 60 %.
      expect(
        _textStyle(tester, row, tool.caption)?.color,
        colors.textSecondaryWhite,
      );
      expect(colors.textSecondaryWhite, AppColors.white.withValues(alpha: 0.6));
    }

    testWidgets(
      'while the finger is down: Sage-500, white content, Grey-300 cost',
      (tester) async {
        var taps = 0;
        await pumpRow(tester, tool: CreateTool.flashcards, onTap: () => taps++);
        final row = toolRow(CreateTool.flashcards);
        expect(_fill(tester, row), AppColors.grey50);

        final finger = await tester.startGesture(tester.getCenter(row));
        await tester.pump(const Duration(milliseconds: 150));
        expectPressed(tester, CreateTool.flashcards);
        expect(_iconColor(tester, row, AppIcons.coins), AppColors.grey300);
        expect(_textStyle(tester, row, '1')?.color, AppColors.grey300);
        expect(taps, 0, reason: 'a tap needs the finger up');

        await finger.up();
        await tester.pump();
        expect(taps, 1);
        expect(_fill(tester, row), AppColors.grey50);
        expect(_iconColor(tester, row, AppIcons.coins), AppColors.talon500);
      },
    );

    testWidgets('a free label turns Grey-300 while pressed', (tester) async {
      await pumpRow(tester, tool: CreateTool.manualQuiz);
      final row = toolRow(CreateTool.manualQuiz);
      final finger = await tester.startGesture(tester.getCenter(row));
      await tester.pump(const Duration(milliseconds: 150));
      expect(_textStyle(tester, row, 'free')?.color, AppColors.grey300);
      await finger.cancel();
      await tester.pump();
      expect(_textStyle(tester, row, 'free')?.color, AppColors.sage500);
    });

    testWidgets('a finger dragged away cancels: no tap, normal look', (
      tester,
    ) async {
      var taps = 0;
      await pumpRow(tester, onTap: () => taps++);
      final row = toolRow(CreateTool.quizzes);
      final finger = await tester.startGesture(tester.getCenter(row));
      await tester.pump(const Duration(milliseconds: 150));
      expect(_fill(tester, row), AppColors.sage500);
      await finger.moveBy(const Offset(0, 200));
      await tester.pump();
      await finger.up();
      await tester.pump();
      expect(taps, 0);
      expect(_fill(tester, row), AppColors.grey50);
    });

    testWidgets('highlighted draws the pressed look without a touch', (
      tester,
    ) async {
      await pumpRow(tester, tool: CreateTool.flashcards, highlighted: true);
      expectPressed(tester, CreateTool.flashcards);
      // The same row, not highlighted, is plain.
      await pumpRow(tester, tool: CreateTool.flashcards);
      expect(_fill(tester, toolRow(CreateTool.flashcards)), AppColors.grey50);
    });

    for (final tool in CreateTool.values) {
      testWidgets('${tool.label} is one button for screen readers', (
        tester,
      ) async {
        final handle = tester.ensureSemantics();
        await pumpRow(tester, tool: tool);
        final cost = switch (tool) {
          CreateTool.quizzes => 'costs 2 talons',
          CreateTool.readingSummaries => 'free today',
          CreateTool.manualQuiz || CreateTool.manualReviewer => 'free',
          _ => 'costs 1 talon',
        };
        expect(
          tester.getSemantics(toolRow(tool)),
          isSemantics(
            label: '${tool.label}, ${tool.caption}, $cost',
            isButton: true,
            hasTapAction: true,
          ),
        );
        handle.dispose();
      });
    }

    for (final width in [304.0, 328.0, 372.0, 396.0]) {
      for (final scale in [1.0, largeText]) {
        testWidgets('wraps, never overflows and keeps the cost and chevron '
            'at ${width.toInt()} wide, text ×$scale', (tester) async {
          for (final tool in CreateTool.values) {
            await pumpRow(tester, tool: tool, width: width, textScale: scale);
            expect(tester.takeException(), isNull, reason: tool.label);
            final row = toolRow(tool);
            final box = tester.getRect(row);
            expect(box.width, width);
            expect(box.height, greaterThanOrEqualTo(64), reason: tool.label);
            // The chevron stays 20 from the right edge, centred on the row.
            final chevron = tester.getRect(
              _in(row, find.byIcon(AppIcons.chevronRight)),
            );
            expect(box.right - chevron.right, 20, reason: tool.label);
            expect(chevron.center.dy, closeTo(box.center.dy, 0.5));
            // The cost is right before it, level with the row's centre.
            final costLabel = CreateToolRow.costLabelFor(tool);
            final cost = tester.getRect(_in(row, find.text(costLabel)));
            expect(cost.right, lessThanOrEqualTo(chevron.left));
            expect(cost.center.dy, closeTo(box.center.dy, 0.5));
            // The text never reaches the cost.
            final title = tester.getRect(_in(row, find.text(tool.label)));
            final caption = tester.getRect(_in(row, find.text(tool.caption)));
            for (final text in [title, caption]) {
              expect(text.right, lessThanOrEqualTo(cost.left));
              expect(text.left, greaterThanOrEqualTo(box.left + 12 + 24 + 12));
            }
          }
        });
      }
    }
  });

  group('the Create sheet, in the app shell', () {
    testWidgets('shows the title, the balance and the seven tools', (
      tester,
    ) async {
      await pumpCreateSheet(tester);
      expect(find.byType(CreateSheet), findsOneWidget);
      expect(find.text('Create something'), findsOneWidget);
      expect(find.text('24 talons'), findsOneWidget);
      for (final tool in CreateTool.values) {
        expect(find.text(tool.label), findsOneWidget, reason: tool.label);
        expect(find.text(tool.caption), findsOneWidget, reason: tool.label);
      }
      expect(
        find.byType(CreateToolRow),
        findsNWidgets(CreateTool.values.length),
      );
      // 2, 1, 1, 1 talons; three tools are free.
      expect(find.byIcon(AppIcons.coins), findsNWidgets(4));
      expect(find.text('free today'), findsOneWidget);
      expect(find.text('free'), findsNWidgets(2));
      // The rows come in the design's order, top to bottom.
      final tops = [
        for (final tool in CreateTool.values)
          tester.getTopLeft(toolRow(tool)).dy,
      ];
      expect(tops, [...tops]..sort());
      // "See all tools" is not in the design (INC-2), and 119 has no grabber.
      expect(find.text('See all tools'), findsNothing);
      expect(find.byKey(const ValueKey('sheet-grabber')), findsNothing);
      // The bar below shows the "x" and no selected tab.
      expect(navClose, findsOneWidget);
      expect(navOpen, findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('the balance is a Talon-100 badge with a Talon-900 label', (
      tester,
    ) async {
      await pumpCreateSheet(tester);
      final badge = tester.widget<AppBadge>(
        find.byKey(const ValueKey('create-sheet-balance')),
      );
      expect(badge.label, '24 talons');
      expect(badge.size, AppBadgeSize.tiny);
      expect(badge.background, AppColors.talon100);
      expect(badge.foreground(colors), AppColors.talon900);
      final box = tester.getRect(find.byWidget(badge));
      expect(box.height, 24);
      expect(box.width, closeTo(60, 1.5));
      // At the right of the content, level with the title.
      expect(box.right, 428 - 28);
      expect(box.center.dy, tester.getCenter(find.text('Create something')).dy);
    });

    testWidgets('has the geometry of frame 119', (tester) async {
      await pumpCreateSheet(tester);
      final sheet = tester.getRect(find.byType(AppSheet));
      final nav = tester.getRect(find.byType(AppBottomNav));
      // Full width, ending where the bar starts.
      expect(sheet.left, 0);
      expect(sheet.right, 428);
      expect(sheet.bottom, nav.top);
      // The header: 28 under the top edge (12 + 16), 24 tall.
      final title = tester.getRect(find.text('Create something'));
      expect(title.top - sheet.top, 28);
      expect(title.height, 24);
      expect(title.left, 28);
      // Rows 64 tall, 12 apart, 28 from the sides, the first 12 under the
      // header.
      final rows = [
        for (final tool in CreateTool.values) tester.getRect(toolRow(tool)),
      ];
      expect(rows.first.top - title.bottom, 12);
      for (var i = 0; i < rows.length; i++) {
        expect(rows[i].height, 64, reason: 'row $i');
        expect(rows[i].left, 28);
        expect(rows[i].right, 428 - 28);
        if (i > 0) expect(rows[i].top - rows[i - 1].bottom, 12);
      }
      // 40 of white under the last row, down to the bar.
      expect(nav.top - rows.last.bottom, 40);
      // The panel is white with Grey-200 edges and radius 24 on top.
      final panel = tester.widget<DecoratedBox>(
        find
            .descendant(
              of: find.byType(AppSheet),
              matching: find.byType(DecoratedBox),
            )
            .first,
      );
      final look = panel.decoration as BoxDecoration;
      expect(look.color, AppColors.white);
      expect(
        look.borderRadius,
        const BorderRadius.vertical(top: Radius.circular(24)),
      );
    });

    testWidgets('the rows are Grey-50: the first is not pressed', (
      tester,
    ) async {
      await pumpCreateSheet(tester);
      for (final tool in CreateTool.values) {
        expect(
          _fill(tester, toolRow(tool)),
          AppColors.grey50,
          reason: tool.label,
        );
      }
    });

    testWidgets('a finger held on a row shows its pressed look', (
      tester,
    ) async {
      await pumpCreateSheet(tester);
      final finger = await tester.startGesture(
        tester.getCenter(toolRow(CreateTool.flashcards)),
      );
      await tester.pump(const Duration(milliseconds: 150));
      expect(_fill(tester, toolRow(CreateTool.flashcards)), AppColors.sage500);
      expect(_fill(tester, toolRow(CreateTool.quizzes)), AppColors.grey50);
      await finger.cancel();
      await tester.pump();
      expect(_fill(tester, toolRow(CreateTool.flashcards)), AppColors.grey50);
    });

    group('the balance badge', () {
      testWidgets('reads the wallet: one talon is singular', (tester) async {
        await pumpCreateSheet(
          tester,
          overrides: [
            walletProvider.overrideWith((ref) async => const Wallet(talons: 1)),
          ],
        );
        expect(find.text('1 talon'), findsOneWidget);
        expect(find.text('24 talons'), findsNothing);
      });

      testWidgets('is hidden while the wallet loads; the tools stay', (
        tester,
      ) async {
        final pending = Completer<Wallet>();
        await pumpSheetAlone(
          tester,
          overrides: [walletProvider.overrideWith((ref) => pending.future)],
        );
        expect(
          find.byKey(const ValueKey('create-sheet-balance')),
          findsNothing,
        );
        expect(find.byType(AppBadge), findsNothing);
        expect(find.text('Create something'), findsOneWidget);
        expect(
          find.byType(CreateToolRow),
          findsNWidgets(CreateTool.values.length),
        );
        // It appears when the wallet arrives.
        pending.complete(const Wallet(talons: 7));
        await tester.pumpAndSettle();
        expect(find.text('7 talons'), findsOneWidget);
      });

      testWidgets('is hidden when the wallet fails; the tools stay', (
        tester,
      ) async {
        await pumpCreateSheet(tester, config: errorConfig);
        expect(find.text('Create something'), findsOneWidget);
        expect(
          find.byKey(const ValueKey('create-sheet-balance')),
          findsNothing,
        );
        expect(
          find.byType(CreateToolRow),
          findsNWidgets(CreateTool.values.length),
        );
        expect(tester.takeException(), isNull);
      });

      testWidgets('shows in the empty scenario', (tester) async {
        await pumpCreateSheet(tester, config: emptyConfig);
        expect(find.text('24 talons'), findsOneWidget);
        expect(
          find.byType(CreateToolRow),
          findsNWidgets(CreateTool.values.length),
        );
      });
    });

    for (final tool in CreateTool.values) {
      testWidgets('the ${tool.label} row closes the sheet and opens '
          '${_routes[tool]}', (tester) async {
        await pumpCreateSheet(tester);
        await tester.tap(toolRow(tool));
        await tester.pumpAndSettle();
        expect(location(tester), _routes[tool]);

        // Back to the tab: no sheet, the "+" is back.
        router(tester).pop();
        await tester.pumpAndSettle();
        expect(location(tester), Routes.home);
        expect(find.text('Create something'), findsNothing);
        expect(navOpen, findsOneWidget);
      });
    }

    testWidgets('a double tap opens one page', (tester) async {
      await pumpCreateSheet(tester);
      // Both taps land before the frame that closes the sheet.
      await tester.tap(toolRow(CreateTool.quizzes));
      await tester.tap(toolRow(CreateTool.quizzes), warnIfMissed: false);
      await tester.pumpAndSettle();
      expect(location(tester), Routes.quizSource);

      router(tester).pop();
      await tester.pumpAndSettle();
      expect(location(tester), Routes.home, reason: 'a second page was open');
    });

    testWidgets('a second row tapped at once opens nothing more', (
      tester,
    ) async {
      await pumpCreateSheet(tester);
      await tester.tap(toolRow(CreateTool.quizzes));
      await tester.tap(toolRow(CreateTool.flashcards), warnIfMissed: false);
      await tester.pumpAndSettle();
      expect(location(tester), Routes.quizSource);
      router(tester).pop();
      await tester.pumpAndSettle();
      expect(location(tester), Routes.home);
    });

    testWidgets('the sheet opens again after it closed', (tester) async {
      await pumpCreateSheet(tester);
      await tester.tap(toolRow(CreateTool.flashcards));
      await tester.pumpAndSettle();
      router(tester).pop();
      await tester.pumpAndSettle();

      // A fresh sheet works: the first tap's guard is not left behind.
      await tester.tap(navOpen);
      await tester.pumpAndSettle();
      expect(find.text('Create something'), findsOneWidget);
      await tester.tap(toolRow(CreateTool.manualQuiz));
      await tester.pumpAndSettle();
      expect(location(tester), Routes.manualQuiz);
    });

    testWidgets('the x closes the sheet without opening anything', (
      tester,
    ) async {
      await pumpCreateSheet(tester);
      await tester.tap(navClose);
      await tester.pumpAndSettle();
      expect(find.text('Create something'), findsNothing);
      expect(navOpen, findsOneWidget);
      expect(location(tester), Routes.home);
    });

    testWidgets('a tap on the scrim closes the sheet', (tester) async {
      await pumpCreateSheet(tester);
      await tester.tapAt(const Offset(200, 40));
      await tester.pumpAndSettle();
      expect(find.text('Create something'), findsNothing);
      expect(location(tester), Routes.home);
    });

    testWidgets('the system back closes the sheet and stays on the tab', (
      tester,
    ) async {
      await pumpCreateSheet(tester);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.text('Create something'), findsNothing);
      expect(location(tester), Routes.home);
    });

    for (final size in createSizes) {
      for (final scale in [1.0, largeText]) {
        testWidgets('fits ${size.width.toInt()}x${size.height.toInt()} at '
            'text ×$scale, under the status bar and above the bar', (
          tester,
        ) async {
          setTextScale(tester, scale);
          setStatusBar(tester, statusBar);
          await pumpCreateSheet(tester, size: size, tab: Routes.play);
          expect(tester.takeException(), isNull);

          final sheet = tester.getRect(find.byType(AppSheet));
          final nav = tester.getRect(find.byType(AppBottomNav));
          expect(sheet.top, greaterThanOrEqualTo(statusBar));
          expect(sheet.bottom, nav.top);
          expect(sheet.left, 0);
          expect(sheet.right, size.width);

          // The header and the rows stay inside the sheet's width.
          for (final finder in [
            find.text('Create something'),
            find.byKey(const ValueKey('create-sheet-balance')),
            for (final tool in CreateTool.values) toolRow(tool),
          ]) {
            final box = tester.getRect(finder);
            expect(box.left, greaterThanOrEqualTo(0));
            expect(box.right, lessThanOrEqualTo(size.width));
          }

          // Whatever does not fit scrolls inside the panel, and the last
          // tool can be reached and opened.
          final scroll = tester.state<ScrollableState>(
            find.descendant(
              of: find.byType(AppSheet),
              matching: find.byType(Scrollable),
            ),
          );
          if (size.height < 700) {
            expect(scroll.position.maxScrollExtent, greaterThan(0));
          } else if (scale == 1) {
            expect(scroll.position.maxScrollExtent, 0);
          }
          await tester.ensureVisible(toolRow(CreateTool.manualQuiz));
          await tester.pumpAndSettle();
          final last = tester.getRect(toolRow(CreateTool.manualQuiz));
          expect(last.bottom, lessThanOrEqualTo(nav.top));
          expect(last.top, greaterThanOrEqualTo(statusBar));
          await tester.tap(toolRow(CreateTool.manualQuiz));
          await tester.pumpAndSettle();
          expect(location(tester), Routes.manualQuiz);
        });
      }
    }

    testWidgets('on a short screen the sheet stops at the status bar', (
      tester,
    ) async {
      setStatusBar(tester, statusBar);
      await pumpCreateSheet(
        tester,
        size: const Size(360, 640),
        tab: Routes.play,
      );
      final sheet = tester.getRect(find.byType(AppSheet));
      // The overlay is 640 - 95 tall; the sheet fills it under the bar.
      expect(sheet.top, statusBar);
      expect(sheet.bottom, 640 - 95);
    });
  });
}
