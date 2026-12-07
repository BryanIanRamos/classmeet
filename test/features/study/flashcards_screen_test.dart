import 'package:classmeet/core/assets/app_icons.dart';
import 'package:classmeet/core/router/routes.dart';
import 'package:classmeet/core/theme/app_colors.dart';
import 'package:classmeet/core/theme/app_theme.dart';
import 'package:classmeet/core/widgets/feedback/empty_state.dart';
import 'package:classmeet/core/widgets/feedback/error_state.dart';
import 'package:classmeet/data/fakes/fake_config.dart';
import 'package:classmeet/data/fakes/fake_flashcard_repository.dart';
import 'package:classmeet/data/fakes/samples/flashcard_samples.dart';
import 'package:classmeet/data/models/flashcard.dart';
import 'package:classmeet/data/providers.dart';
import 'package:classmeet/data/repositories/flashcard_repository.dart';
import 'package:classmeet/features/study/presentation/screens/flashcards_screen.dart';
import 'package:classmeet/features/study/presentation/widgets/flashcard_side.dart';
import 'package:classmeet/features/study/presentation/widgets/flashcard_stack.dart';
import 'package:classmeet/features/study/presentation/widgets/flashcard_study_note.dart';
import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/app_fonts.dart';
import '../home/home_test_helpers.dart';

final _tool = Routes.studyTool('flashcards');

/// A deck of two cards: the second has no hint, explanation or example.
const _twoCards = FlashcardDeck(
  id: 'two',
  title: 'Two Cards',
  topic: 'Short deck',
  cards: [
    Flashcard(
      id: 'a',
      question: 'First question?',
      hint: 'A hint.',
      answer: 'First answer',
      explanation: 'Why it is so.',
      example: 'An example.',
    ),
    Flashcard(id: 'b', question: 'Second question?', answer: 'Second answer'),
  ],
);

/// Serves [_twoCards] as its only deck.
class _TwoCardRepository implements FlashcardRepository {
  @override
  Future<List<FlashcardDeck>> fetchDecks() async => [_twoCards];

  @override
  Future<FlashcardDeck> fetchDeck(String deckId) async => _twoCards;
}

/// Fails its first load, then serves the sample.
class _FlakyRepository implements FlashcardRepository {
  final _sample = FakeFlashcardRepository(FakeConfig.instant);

  int calls = 0;

  @override
  Future<List<FlashcardDeck>> fetchDecks() async {
    if (++calls == 1) throw Exception('offline');
    return _sample.fetchDecks();
  }

  @override
  Future<FlashcardDeck> fetchDeck(String deckId) => _sample.fetchDeck(deckId);
}

Finder get _face => find.byKey(const ValueKey('flashcard-face'));

/// The face's shell: the box with the shadow.
Finder get _shell => find.descendant(
  of: _face,
  matching: find.byWidgetPredicate(
    (w) =>
        w is DecoratedBox &&
        w.decoration is BoxDecoration &&
        (w.decoration as BoxDecoration).boxShadow != null,
  ),
);

BoxDecoration _shellDecoration(WidgetTester tester) =>
    tester.widget<DecoratedBox>(_shell).decoration as BoxDecoration;

String _mainText(WidgetTester tester) =>
    tester.widget<Text>(find.byKey(const ValueKey('flashcard-text'))).data!;

Future<void> _flip(WidgetTester tester) async {
  await tester.tap(find.byKey(const ValueKey('flashcard-action')));
  await tester.pumpAndSettle();
}

Future<void> _swipe(WidgetTester tester, double dx) async {
  await tester.drag(_face, Offset(dx, 0));
  await tester.pumpAndSettle();
}

void main() {
  setUpAll(loadAppFonts);

  group('CS6 question', () {
    testWidgets('the Flashcards tool studies the Networking deck', (
      tester,
    ) async {
      await pumpHome(tester, location: _tool);
      expect(find.byType(FlashcardsScreen), findsOneWidget);
      for (final text in [
        'Flashcards',
        'Networking Flashcards',
        'CARD 1 OF 24',
        'Networking basics',
        'QUESTION',
        'What does DNS stand for?',
        'Think of the full name before you flip.',
        'Tap to reveal answer',
        'Recall first',
        'Say the answer out loud, then flip to check it.',
        'Show answer',
      ]) {
        expect(find.text(text), findsOneWidget, reason: text);
      }
      expect(find.byIcon(AppIcons.bookOpen), findsOneWidget);
      expect(find.byIcon(AppIcons.flipVertical2), findsOneWidget);
      expect(find.text('ANSWER'), findsNothing);
    });

    testWidgets('geometry at 428 matches the spec', (tester) async {
      await pumpHome(tester, location: _tool);
      // Bar 48, then "Main content" padding 22/24: heading 77, gap 18,
      // the card stack 390 (face 362), gap 18, note 65.
      final heading = tester.getRect(find.text('Networking Flashcards'));
      expect(heading.left, 24 + 38 + 10);
      expect(tester.getTopLeft(_face), const Offset(24, 48 + 22 + 77 + 18));
      expect(tester.getSize(_face), const Size(380, 362));
      expect(tester.getSize(_shell), const Size(380, 362));
      final note = find.byType(FlashcardStudyNote);
      expect(tester.getTopLeft(note).dy, 48 + 22 + 77 + 18 + 390 + 18);
      expect(tester.getSize(note), const Size(380, 65));

      // The sheets peek out under the face: 10/11 and 20/22.
      final sheets = find.descendant(
        of: find.byType(FlashcardStack),
        matching: find.byWidgetPredicate(
          (w) =>
              w is DecoratedBox &&
              (w.decoration as BoxDecoration).boxShadow == null &&
              (w.decoration as BoxDecoration).border != null &&
              ((w.decoration as BoxDecoration).color == AppColors.sage100 ||
                  (w.decoration as BoxDecoration).color == AppColors.grey50),
        ),
      );
      final face = tester.getRect(_face);
      final rects = {
        for (final e in sheets.evaluate())
          ((e.widget as DecoratedBox).decoration as BoxDecoration).color: tester
              .getRect(find.byWidget(e.widget)),
      };
      expect(
        rects[AppColors.sage100],
        Rect.fromLTRB(
          face.left + 10,
          face.top + 11,
          face.right - 10,
          face.bottom + 11,
        ),
      );
      expect(
        rects[AppColors.grey50],
        Rect.fromLTRB(
          face.left + 20,
          face.top + 22,
          face.right - 20,
          face.bottom + 22,
        ),
      );

      // The pill sits 23 under the face's top, the prompt 23 over its bottom.
      final pill = tester.getRect(find.text('QUESTION'));
      expect(pill.top, face.top + 23 + 5);
      final prompt = tester.getRect(find.text('Tap to reveal answer'));
      expect(prompt.bottom, face.bottom - 23);

      // The button: Large, 8 over the 24 home-indicator area.
      final button = tester.getRect(
        find.byKey(const ValueKey('flashcard-action')),
      );
      expect(button.height, 48);
      expect(button.bottom, 926 - 24 - 8);
      expect(button.left, 24);
      expect(button.width, 380);
    });

    testWidgets('colours: white face, Sage border, Sage-100 pill', (
      tester,
    ) async {
      await pumpHome(tester, location: _tool);
      final shell = _shellDecoration(tester);
      expect(shell.color, AppColors.white);
      expect((shell.border! as Border).top.color, AppColors.sage500);
      expect(shell.borderRadius, BorderRadius.circular(24));
      expect(
        tester.widget<Text>(find.text('What does DNS stand for?')).style!.color,
        AppColors.plume500,
      );
      expect(
        tester
            .widget<Text>(find.text('Think of the full name before you flip.'))
            .style!
            .color,
        AppColors.grey500,
      );
      final note = tester.widget<FlashcardStudyNote>(
        find.byType(FlashcardStudyNote),
      );
      expect(note.fill, AppColors.grey50);
    });
  });

  group('CS7 answer and the flip (FF1/FF2)', () {
    testWidgets('Show answer turns the card to its answer', (tester) async {
      await pumpHome(tester, location: _tool);
      await _flip(tester);
      for (final text in [
        'ANSWER',
        'Domain Name System',
        'DNS translates human-readable domain names into IP addresses.',
        'Tap to see question',
        'Quick example',
        'DNS helps your device find the server for a website.',
        'Show question',
        'CARD 1 OF 24',
      ]) {
        expect(find.text(text), findsOneWidget, reason: text);
      }
      expect(find.text('QUESTION'), findsNothing);
      expect(find.text('Recall first'), findsNothing);

      final shell = _shellDecoration(tester);
      expect(shell.color, AppColors.plume500);
      expect(
        tester.widget<Text>(find.text('Domain Name System')).style!.color,
        AppColors.white,
      );
      expect(
        tester.widget<FlashcardStudyNote>(find.byType(FlashcardStudyNote)).fill,
        AppColors.sage100,
      );
    });

    testWidgets('a tap on the card flips it both ways', (tester) async {
      await pumpHome(tester, location: _tool);
      await tester.tap(_face);
      await tester.pumpAndSettle();
      expect(_mainText(tester), 'Domain Name System');
      await tester.tap(_face);
      await tester.pumpAndSettle();
      expect(_mainText(tester), 'What does DNS stand for?');
      expect(find.text('Show answer'), findsOneWidget);
    });

    testWidgets('mid-flip the card narrows to its Sage edge', (tester) async {
      await pumpHome(tester, location: _tool);
      await tester.tap(find.byKey(const ValueKey('flashcard-action')));
      await tester.pump();

      // Turning in (ease in, 160 ms): still the question, narrower.
      await tester.pump(const Duration(milliseconds: 100));
      expect(_mainText(tester), 'What does DNS stand for?');
      final width = tester.getSize(_shell).width;
      expect(width, lessThan(380));
      expect(width, greaterThan(10));
      expect(find.text('Show answer'), findsOneWidget);

      // Edge-on (FF1, the 50 ms hold): a 10-wide Sage strip, r5, and the
      // content faded out; the answer is behind it.
      await tester.pump(const Duration(milliseconds: 85));
      expect(tester.getSize(_shell), const Size(10, 362));
      final edge = _shellDecoration(tester);
      expect(edge.color, AppColors.sage500);
      expect(edge.borderRadius, BorderRadius.circular(5));
      expect(_mainText(tester), 'Domain Name System');
      final fade = tester.widget<Opacity>(
        find.descendant(of: _face, matching: find.byType(Opacity)),
      );
      expect(fade.opacity, 0);

      // Opening out (ease out, 180 ms): the answer at full width.
      await tester.pump(const Duration(milliseconds: 205));
      expect(tester.getSize(_shell), const Size(380, 362));
      expect(_shellDecoration(tester).color, AppColors.plume500);
      expect(find.text('Show question'), findsOneWidget);
      await tester.pumpAndSettle();
      expect(tester.getSize(_shell), const Size(380, 362));
    });

    testWidgets('a tap while the card turns is ignored', (tester) async {
      await pumpHome(tester, location: _tool);
      await tester.tap(find.byKey(const ValueKey('flashcard-action')));
      await tester.pump(const Duration(milliseconds: 100));
      await tester.tap(_face, warnIfMissed: false);
      await tester.pumpAndSettle();
      expect(_mainText(tester), 'Domain Name System');
    });

    testWidgets('with animations off the card turns at once', (tester) async {
      tester.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(disableAnimations: true);
      addTearDown(
        tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
      );
      await pumpHome(tester, location: _tool);
      await tester.tap(find.byKey(const ValueKey('flashcard-action')));
      await tester.pump();
      expect(_mainText(tester), 'Domain Name System');
      expect(tester.getSize(_shell), const Size(380, 362));
      expect(tester.hasRunningAnimations, isFalse);
    });

    testWidgets('an answer without an example has no note', (tester) async {
      await pumpHome(
        tester,
        location: _tool,
        overrides: [
          flashcardRepositoryProvider.overrideWithValue(_TwoCardRepository()),
        ],
      );
      await _swipe(tester, -200);
      expect(find.text('Second question?'), findsOneWidget);
      expect(find.byType(FlashcardStudyNote), findsOneWidget);
      expect(find.byKey(const ValueKey('flashcard-detail')), findsNothing);
      await _flip(tester);
      expect(find.text('Second answer'), findsOneWidget);
      expect(find.byType(FlashcardStudyNote), findsNothing);
      expect(find.byKey(const ValueKey('flashcard-detail')), findsNothing);
    });
  });

  group('moving between cards (GAP-52)', () {
    testWidgets('swipe left for the next card, right for the previous', (
      tester,
    ) async {
      await pumpHome(tester, location: _tool);
      await _flip(tester);
      await _swipe(tester, -200);
      // The next card opens on its question.
      expect(find.text('CARD 2 OF 24'), findsOneWidget);
      expect(_mainText(tester), 'What does IP stand for?');
      expect(find.text('Show answer'), findsOneWidget);
      expect(find.text('Recall first'), findsOneWidget);

      await _swipe(tester, 200);
      expect(find.text('CARD 1 OF 24'), findsOneWidget);
      expect(_mainText(tester), 'What does DNS stand for?');
    });

    testWidgets('a short drag stays on the card', (tester) async {
      await pumpHome(tester, location: _tool);
      await tester.timedDrag(
        _face,
        const Offset(-20, 0),
        const Duration(milliseconds: 500),
      );
      await tester.pumpAndSettle();
      expect(find.text('CARD 1 OF 24'), findsOneWidget);
    });

    testWidgets('the deck stops at its first and last card', (tester) async {
      await pumpHome(
        tester,
        location: _tool,
        overrides: [
          flashcardRepositoryProvider.overrideWithValue(_TwoCardRepository()),
        ],
      );
      await _swipe(tester, 200);
      expect(find.text('CARD 1 OF 2'), findsOneWidget);
      await _swipe(tester, -200);
      await _swipe(tester, -200);
      expect(find.text('CARD 2 OF 2'), findsOneWidget);
      expect(_mainText(tester), 'Second question?');
    });

    testWidgets('screen readers get Next card and Previous card', (
      tester,
    ) async {
      await pumpHome(tester, location: _tool);
      Map<CustomSemanticsAction, VoidCallback> actions() => tester
          .widget<Semantics>(
            find.ancestor(
              of: find.byKey(const ValueKey('flashcard-swipe')),
              matching: find.byWidgetPredicate(
                (w) =>
                    w is Semantics &&
                    w.properties.customSemanticsActions != null,
              ),
            ),
          )
          .properties
          .customSemanticsActions!;
      const next = CustomSemanticsAction(label: 'Next card');
      const previous = CustomSemanticsAction(label: 'Previous card');
      expect(actions().keys, [next]);
      actions()[next]!();
      await tester.pumpAndSettle();
      expect(find.text('CARD 2 OF 24'), findsOneWidget);
      expect(actions().keys, unorderedEquals([next, previous]));
      actions()[previous]!();
      await tester.pumpAndSettle();
      expect(find.text('CARD 1 OF 24'), findsOneWidget);
    });
  });

  group('decks, states and navigation', () {
    testWidgets('a flashcards material opens its own deck', (tester) async {
      await pumpHome(
        tester,
        location: Routes.flashcards('hardware-flashcards'),
      );
      expect(find.text('Hardware Flashcards'), findsOneWidget);
      expect(find.text('CARD 1 OF 30'), findsOneWidget);
      expect(find.text('Computer hardware'), findsOneWidget);
      expect(_mainText(tester), 'What does the CPU do?');
      // No hint on this card.
      expect(find.byKey(const ValueKey('flashcard-detail')), findsNothing);
    });

    testWidgets('back returns to where it was opened', (tester) async {
      await pumpHome(tester, location: _tool);
      await tester.tap(find.bySemanticsLabel('Back'));
      await tester.pumpAndSettle();
      expect(location(tester), Routes.home);

      router(tester).go(_tool);
      await tester.pumpAndSettle();
      await tester.tap(find.bySemanticsLabel('Back'));
      await tester.pumpAndSettle();
      expect(location(tester), Routes.study);
    });

    testWidgets('empty: the provisional empty state opens Create', (
      tester,
    ) async {
      await pumpHome(tester, config: emptyConfig, location: _tool);
      expect(find.byType(EmptyState), findsOneWidget);
      expect(find.text(FlashcardsScreen.emptyTitle), findsOneWidget);
      expect(find.text(FlashcardsScreen.emptyMessage), findsOneWidget);
      expect(find.byType(FlashcardStack), findsNothing);
      expect(find.text('Show answer'), findsNothing);
      await tester.tap(find.text(FlashcardsScreen.emptyAction));
      await tester.pumpAndSettle();
      expect(location(tester), Routes.createTool('flashcards'));
    });

    testWidgets('a deck without cards is empty too', (tester) async {
      await pumpHome(
        tester,
        location: _tool,
        overrides: [
          flashcardRepositoryProvider.overrideWithValue(_EmptyDeckRepository()),
        ],
      );
      expect(find.byType(EmptyState), findsOneWidget);
    });

    testWidgets('error: a retryable error state', (tester) async {
      await pumpHome(
        tester,
        location: _tool,
        overrides: [
          flashcardRepositoryProvider.overrideWithValue(_FlakyRepository()),
        ],
      );
      expect(find.byType(ErrorState), findsOneWidget);
      expect(find.byType(FlashcardStack), findsNothing);
      await tester.tap(find.text('Try again'));
      await tester.pumpAndSettle();
      expect(find.byType(ErrorState), findsNothing);
      expect(find.text('What does DNS stand for?'), findsOneWidget);
    });

    testWidgets('the error scenario still backs out', (tester) async {
      await pumpHome(tester, config: errorConfig, location: _tool);
      expect(find.byType(ErrorState), findsOneWidget);
      await tester.tap(find.bySemanticsLabel('Back'));
      await tester.pumpAndSettle();
      expect(location(tester), Routes.home);
    });
  });

  group('sizes', () {
    for (final size in const [Size(360, 640), Size(320, 568)]) {
      testWidgets('fits ${size.width.round()} wide with large text', (
        tester,
      ) async {
        tester.platformDispatcher.textScaleFactorTestValue = 1.3;
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        await pumpHome(tester, size: size, location: _tool);
        expect(find.byType(FlashcardStack), findsOneWidget);
        await _flip(tester);
        expect(find.text('Domain Name System'), findsOneWidget);
        expect(tester.takeException(), isNull);
      });
    }

    testWidgets('every sample card fits both sides at 360 with large text', (
      tester,
    ) async {
      // The face grows past its 362 when the text needs more room, and the
      // sheets follow it.
      for (final deck in sampleDecks) {
        for (final card in deck.cards) {
          for (final side in FlashcardSide.values) {
            await tester.pumpWidget(
              MediaQuery(
                data: const MediaQueryData(
                  size: Size(360, 640),
                  textScaler: TextScaler.linear(1.3),
                ),
                child: MaterialApp(
                  theme: AppTheme.light,
                  home: Scaffold(
                    body: SingleChildScrollView(
                      padding: const EdgeInsets.symmetric(horizontal: 24),
                      child: FlashcardStack(card: card, side: side),
                    ),
                  ),
                ),
              ),
            );
            expect(
              tester.takeException(),
              isNull,
              reason: '${deck.id}/${card.id} ${side.name}',
            );
            expect(
              tester.getSize(_face).height,
              greaterThanOrEqualTo(FlashcardStack.faceHeight),
            );
          }
        }
      }
    });
  });
}

/// Serves one deck with no cards.
class _EmptyDeckRepository implements FlashcardRepository {
  static const _deck = FlashcardDeck(
    id: 'none',
    title: 'Nothing',
    topic: 'Nothing',
    cards: [],
  );

  @override
  Future<List<FlashcardDeck>> fetchDecks() async => [_deck];

  @override
  Future<FlashcardDeck> fetchDeck(String deckId) async => _deck;
}
