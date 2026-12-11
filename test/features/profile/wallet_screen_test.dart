import 'package:classmeet/core/router/routes.dart';
import 'package:classmeet/core/theme/app_theme.dart';
import 'package:classmeet/core/widgets/feedback/error_state.dart';
import 'package:classmeet/data/fakes/fake_config.dart';
import 'package:classmeet/data/fakes/fake_wallet_repository.dart';
import 'package:classmeet/data/models/quest.dart';
import 'package:classmeet/data/models/wallet_offers.dart';
import 'package:classmeet/data/providers.dart';
import 'package:classmeet/data/repositories/repository_exception.dart';
import 'package:classmeet/features/auth/application/session_controller.dart';
import 'package:classmeet/features/planner/presentation/widgets/plan_row.dart';
import 'package:classmeet/features/profile/presentation/screens/premium_screen.dart';
import 'package:classmeet/features/profile/presentation/screens/wallet_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/app_fonts.dart';
import '../home/home_test_helpers.dart';
import '../play/mistake_bank_test_helpers.dart' show setTextScale, useSize;

/// The wallet (PP2) and Premium (PP3): balances, quests that earn study points,
/// packs and plans, with no payments yet.

final _back = find.bySemanticsLabel('Back');
final _retry = find.text('Try again');
final _premiumButton = find.text(WalletScreen.premiumLabel);
final _upgrade = find.text(PremiumScreen.upgradeLabel);

/// The [Semantics] widget that labels a balance, a pack or a plan.
Finder _label(String label) => find.byWidgetPredicate(
  (w) => w is Semantics && w.properties.label == label,
);

Finder _row(String title) => find.widgetWithText(PlanRow, title);

/// Wallet repository whose offers fail while [failing] is set.
class _FlakyWallet extends FakeWalletRepository {
  _FlakyWallet() : super(FakeConfig.instant);

  bool failing = true;

  @override
  Future<WalletOffers> fetchWalletOffers() async {
    if (failing) throw const RepositoryException('stub failure');
    return super.fetchWalletOffers();
  }
}

Future<void> _open(
  WidgetTester tester,
  String location, {
  FakeConfig config = FakeConfig.instant,
  List<Override> overrides = const [],
}) async {
  useSize(tester, const Size(428, 926));
  // A fresh scope each time: the navigator key is shared by every test.
  await tester.pumpWidget(const SizedBox.shrink());
  await pumpHome(
    tester,
    config: config,
    location: location,
    overrides: overrides,
  );
}

Future<void> _tap(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

/// Pumps [screen] alone, so a layout check sees only this page.
Future<void> _pumpAlone(
  WidgetTester tester,
  Widget screen, {
  required Size size,
  required double textScale,
}) async {
  if (textScale != 1) setTextScale(tester, textScale);
  useSize(tester, size);
  await tester.pumpWidget(const SizedBox.shrink());
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        fakeConfigProvider.overrideWithValue(FakeConfig.instant),
        initialSessionStatusProvider.overrideWithValue(SessionStatus.ready),
      ],
      retry: (_, _) => null,
      child: MaterialApp(theme: AppTheme.light, home: screen),
    ),
  );
  await tester.pumpAndSettle();
}

Quest _quest(QuestKind kind, {int done = 0, int total = 1}) => Quest(
  id: kind.name,
  title: kind.name,
  kind: kind,
  rewardStudyPoints: 25,
  done: done,
  total: total,
);

void main() {
  setUpAll(loadAppFonts);

  group('WalletScreen (PP2): content', () {
    testWidgets('shows the balances, the quests, invite and packs', (
      tester,
    ) async {
      await _open(tester, Routes.wallet);

      expect(find.text(WalletScreen.title), findsOneWidget);
      expect(
        _label('Study points: 300. For game items and badges'),
        findsOneWidget,
      );
      expect(_label('Talons: 24. For AI features'), findsOneWidget);
      expect(find.text(WalletScreen.earnTitle), findsOneWidget);
      expect(
        find.text('+25 study points · resets at midnight'),
        findsOneWidget,
      );
      expect(_row('7-day streak'), findsOneWidget);
      expect(find.text('+25 study points · 4 days to go'), findsOneWidget);
      expect(_row('Answer a short survey'), findsOneWidget);
      expect(find.text('+50 study points when they join'), findsOneWidget);
      await tester.ensureVisible(_premiumButton);
      await tester.pumpAndSettle();
      expect(find.text(WalletScreen.buyTitle), findsOneWidget);
      expect(_label('20 Talons, PHP 49'), findsOneWidget);
      expect(_label('50 Talons, PHP 99'), findsOneWidget);
      expect(_label('120 Talons, PHP 199'), findsOneWidget);
      expect(find.text(WalletScreen.payNote), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    test('the quest lines read well', () {
      expect(
        WalletScreen.questLineOf(
          _quest(QuestKind.milestone, done: 6, total: 7),
        ),
        '+25 study points · 1 day to go',
      );
      expect(
        WalletScreen.questLineOf(
          _quest(QuestKind.milestone, done: 7, total: 7),
        ),
        '+25 study points · reached',
      );
      expect(
        WalletScreen.questLineOf(_quest(QuestKind.survey)),
        '+25 study points',
      );
      expect(WalletScreen.rewardOf(1), '+1 study point');
      expect(
        PremiumScreen.priceOf(
          const PremiumPlan(id: 'p', label: 'P', pricePhp: 99, months: 1),
        ),
        'PHP 99 / month',
      );
    });
  });

  group('WalletScreen (PP2): actions', () {
    for (final (title, route) in [
      ('Daily GE quiz', Routes.dailyQuiz),
      ('7-day streak', Routes.streak),
      ('Answer a short survey', Routes.weeklySurvey),
      (WalletScreen.inviteTitle, Routes.addFriend),
    ]) {
      testWidgets('$title opens its page', (tester) async {
        await _open(tester, Routes.wallet);
        await _tap(tester, _row(title));
        expect(location(tester), route);
        await tester.pumpWidget(const SizedBox());
      });
    }

    testWidgets('a pack says buying comes later', (tester) async {
      await _open(tester, Routes.wallet);
      await _tap(tester, _label('50 Talons, PHP 99'));
      expect(find.text(WalletScreen.buyLaterNote), findsOneWidget);
      expect(find.text(WalletScreen.payNote), findsNothing);
      expect(location(tester), Routes.wallet);
    });

    testWidgets('Go Premium opens Premium', (tester) async {
      await _open(tester, Routes.wallet);
      await _tap(tester, _premiumButton);
      expect(location(tester), Routes.premium);
      expect(find.text(PremiumScreen.heading), findsOneWidget);
    });

    testWidgets('the back button pops', (tester) async {
      await _open(tester, Routes.wallet);
      await _tap(tester, _back);
      expect(location(tester), Routes.home);
    });
  });

  group('WalletScreen (PP2): scenarios', () {
    testWidgets('empty: the balances, but no quests, packs or Premium', (
      tester,
    ) async {
      await _open(tester, Routes.wallet, config: emptyConfig);
      expect(_label('Talons: 24. For AI features'), findsOneWidget);
      expect(find.text(WalletScreen.noQuests), findsOneWidget);
      expect(find.text(WalletScreen.buyTitle), findsNothing);
      expect(_premiumButton, findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('error: the error state, and Try again recovers', (
      tester,
    ) async {
      final wallet = _FlakyWallet();
      await _open(
        tester,
        Routes.wallet,
        overrides: [walletRepositoryProvider.overrideWithValue(wallet)],
      );
      expect(find.byType(ErrorState), findsOneWidget);

      wallet.failing = false;
      await tester.tap(_retry);
      await tester.pumpAndSettle();

      expect(find.byType(ErrorState), findsNothing);
      expect(find.text(WalletScreen.earnTitle), findsOneWidget);
    });
  });

  group('PremiumScreen (PP3)', () {
    testWidgets('shows both plans and the monthly price', (tester) async {
      await _open(tester, Routes.premium);

      expect(find.text(PremiumScreen.title), findsWidgets);
      expect(find.text(PremiumScreen.intro), findsOneWidget);
      expect(
        _label(
          'Free, PHP 0. Quizzes, flashcards, Streak Run, '
          'Basic AI explanations, Buy Talons for AI as needed',
        ),
        findsOneWidget,
      );
      expect(
        find.byWidgetPredicate(
          (w) =>
              w is Semantics &&
              (w.properties.label ?? '').startsWith('Premium, PHP 99 / month.'),
        ),
        findsOneWidget,
      );
      expect(find.text('Monthly'), findsOneWidget);
      expect(find.text('Exam season pass (3 months)'), findsOneWidget);
      expect(find.text(PremiumScreen.payNote), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('the season pass chip sets the price', (tester) async {
      await _open(tester, Routes.premium);
      await _tap(tester, find.text('Exam season pass (3 months)'));
      expect(
        find.byWidgetPredicate(
          (w) =>
              w is Semantics &&
              (w.properties.label ?? '').startsWith(
                'Premium, PHP 249 / 3 months.',
              ),
        ),
        findsOneWidget,
      );
    });

    testWidgets('Upgrade says Premium comes later', (tester) async {
      await _open(tester, Routes.premium);
      expect(find.text(PremiumScreen.laterNote), findsNothing);
      await _tap(tester, _upgrade);
      expect(find.text(PremiumScreen.laterNote), findsOneWidget);
      expect(location(tester), Routes.premium);
    });

    testWidgets('empty: no plans on sale', (tester) async {
      await _open(tester, Routes.premium, config: emptyConfig);
      expect(find.text(PremiumScreen.noPlansTitle), findsOneWidget);
      expect(_upgrade, findsNothing);
    });

    testWidgets('error: the error state with a retry', (tester) async {
      await _open(tester, Routes.premium, config: errorConfig);
      expect(find.byType(ErrorState), findsOneWidget);
      expect(_retry, findsOneWidget);
    });

    testWidgets('a deep link goes back to the wallet', (tester) async {
      await _open(tester, Routes.premium);
      router(tester).go(Routes.premium);
      await tester.pumpAndSettle();
      await _tap(tester, _back);
      expect(location(tester), Routes.profile);
    });
  });

  group('layout', () {
    for (final size in const [Size(360, 640), Size(428, 926)]) {
      for (final scale in const [1.0, 1.3]) {
        testWidgets(
          'no overflow at ${size.width}x${size.height}, text $scale',
          (tester) async {
            await _pumpAlone(
              tester,
              const WalletScreen(),
              size: size,
              textScale: scale,
            );
            await tester.scrollUntilVisible(
              _premiumButton,
              120,
              scrollable: find.byType(Scrollable).first,
            );
            await tester.pumpAndSettle();
            expect(tester.takeException(), isNull);

            await _pumpAlone(
              tester,
              const PremiumScreen(),
              size: size,
              textScale: scale,
            );
            expect(tester.takeException(), isNull);
            expect(
              tester.getRect(_upgrade).bottom,
              lessThanOrEqualTo(size.height),
            );
          },
        );
      }
    }
  });
}
