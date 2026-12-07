import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/router/routes.dart';
import '../../../../core/theme/app_semantic_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/buttons/app_button.dart';
import '../../../../core/widgets/feedback/app_loader.dart';
import '../../../../core/widgets/feedback/empty_state.dart';
import '../../../../core/widgets/feedback/error_state.dart';
import '../../../../core/widgets/navigation/app_navbar_top.dart';
import '../../../../data/models/create.dart';
import '../../../../data/models/flashcard.dart';
import '../../../create/presentation/widgets/create_tool_route.dart';
import '../../application/flashcards_providers.dart';
import '../widgets/flashcard_deck_heading.dart';
import '../widgets/flashcard_side.dart';
import '../widgets/flashcard_stack.dart';
import '../widgets/flashcard_study_note.dart';

/// Flashcards (v2 CS6 question, CS7 answer; replaces the Flashcards tool's
/// GAP-12 page): `/study/tool/flashcards` (the tool tile on 92, the "sets"
/// stat of 85) studies the first deck, `/study/flashcards/:deckId` (a
/// flashcards material) the deck [deckId] names.
///
/// The deck heading ("Networking Flashcards", "CARD 1 OF 24", the topic, the
/// deck progress), the card stack and a study note under it ("Recall first"
/// on the question, the card's "Quick example" on the answer), 18 apart in
/// "Main content" (padding 22/24), over a Large button pinned at the bottom
/// ("Show answer" / "Show question", as [StatusScaffold] pins its actions).
///
/// A tap on the card or the button flips the card (FF1/FF2): it narrows to
/// its Sage edge in 160 ms (ease in), holds 50 ms, and opens on the other side
/// in 180 ms (ease out). With animations turned off it turns at once.
/// Moving between cards is not designed (GAP-52): a swipe left shows the next
/// card, a swipe right the previous one, each on its question side.
///
/// The deck loads under a loader; a failed load shows an [ErrorState] with a
/// retry, and no deck an [EmptyState] with "Create flashcards" (provisional,
/// GAP-52). Back returns to where the screen was opened (92 in the design).
class FlashcardsScreen extends ConsumerWidget {
  const FlashcardsScreen({super.key, this.deckId});

  /// The deck to study; null studies the first deck.
  final String? deckId;

  static const title = 'Flashcards';

  /// Provisional empty copy (GAP-52, worded as GAP-51).
  static const emptyTitle = 'No flashcards yet';
  static const emptyMessage = 'Flashcard sets you make show up here.';
  static const emptyAction = 'Create flashcards';

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final deck = ref.watch(flashcardDeckProvider(deckId));
    void back() => context.canPop() ? context.pop() : context.go(Routes.study);

    final Widget body;
    if (deck.hasValue) {
      final value = deck.value;
      body = value == null
          ? Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(AppSpacing.xl),
                child: EmptyState(
                  title: emptyTitle,
                  message: emptyMessage,
                  actionLabel: emptyAction,
                  onAction: () => unawaited(
                    context.push<void>(createToolRoute(CreateTool.flashcards)),
                  ),
                ),
              ),
            )
          : FlashcardDeckView(key: ValueKey(value.id), deck: value);
    } else if (deck.hasError && !deck.isLoading) {
      body = Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppSpacing.xl),
          child: ErrorState(
            onRetry: () => ref.invalidate(flashcardDeckProvider(deckId)),
          ),
        ),
      );
    } else {
      body = const Center(child: AppLoader());
    }

    return Material(
      color: context.colors.surfaceWhite,
      child: SafeArea(
        bottom: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AppNavbarTop(title: title, onBack: back),
            Expanded(child: body),
          ],
        ),
      ),
    );
  }
}

/// One [deck] being studied: which card is shown, its side, and the flip.
/// The deck has at least one card.
class FlashcardDeckView extends StatefulWidget {
  const FlashcardDeckView({super.key, required this.deck});

  final FlashcardDeck deck;

  /// "Recall first" note under a question.
  static const recallTitle = 'Recall first';
  static const recallBody = 'Say the answer out loud, then flip to check it.';

  /// The "Quick example" note under an answer (when the card has one).
  static const exampleTitle = 'Quick example';

  /// The flip (FF1/FF2 smart animate): in to the edge, hold, out.
  static const turnIn = Duration(milliseconds: 160);
  static const edgeHold = Duration(milliseconds: 50);
  static const turnOut = Duration(milliseconds: 180);
  static Duration get flipDuration => turnIn + edgeHold + turnOut;

  /// A swipe moves to another card once it travels this far, or is flung
  /// this fast (logical pixels per second).
  static const swipeDistance = 48.0;
  static const swipeVelocity = 300.0;

  /// "Main content" padding (22 top and bottom, 24 at the sides) and the gap
  /// between the heading, the stack and the note.
  static const contentPadding = EdgeInsets.symmetric(
    vertical: 22,
    horizontal: AppSpacing.xl,
  );
  static const sectionGap = 18.0;

  /// Gap above and under the button ("Screen actions" pad 8/24/0/24 gap 8),
  /// then the home-indicator area: the larger of 24 and the safe-area inset.
  static const actionGap = AppSpacing.xs;
  static const homeIndicatorHeight = AppSpacing.xl;

  @override
  State<FlashcardDeckView> createState() => _FlashcardDeckViewState();
}

class _FlashcardDeckViewState extends State<FlashcardDeckView>
    with SingleTickerProviderStateMixin {
  late final AnimationController _flip = AnimationController(
    vsync: this,
    duration: FlashcardDeckView.flipDuration,
  );

  /// How far the card is turned towards its edge over the flip.
  late final Animation<double> _turn = _flip.drive(
    TweenSequence([
      TweenSequenceItem(
        tween: Tween(
          begin: 0.0,
          end: 1.0,
        ).chain(CurveTween(curve: Curves.easeIn)),
        weight: FlashcardDeckView.turnIn.inMilliseconds.toDouble(),
      ),
      TweenSequenceItem(
        tween: ConstantTween(1.0),
        weight: FlashcardDeckView.edgeHold.inMilliseconds.toDouble(),
      ),
      TweenSequenceItem(
        tween: Tween(
          begin: 1.0,
          end: 0.0,
        ).chain(CurveTween(curve: Curves.easeOut)),
        weight: FlashcardDeckView.turnOut.inMilliseconds.toDouble(),
      ),
    ]),
  );

  /// The point of the flip where the card is edge-on and shows its new side.
  static final double _edge =
      FlashcardDeckView.turnIn.inMicroseconds /
      FlashcardDeckView.flipDuration.inMicroseconds;

  int _index = 0;

  /// The side the card shows, or turns to while it flips.
  FlashcardSide _side = FlashcardSide.question;

  double _dragged = 0;

  List<Flashcard> get _cards => widget.deck.cards;

  /// The side drawn now: the old one until the card is edge-on.
  FlashcardSide get _shownSide =>
      _flip.isAnimating && _flip.value < _edge ? _side.other : _side;

  @override
  void dispose() {
    _flip.dispose();
    super.dispose();
  }

  void _turnCard() {
    if (_flip.isAnimating) return;
    setState(() => _side = _side.other);
    if (MediaQuery.disableAnimationsOf(context)) {
      _flip.value = 1;
    } else {
      unawaited(_flip.forward(from: 0));
    }
  }

  void _showCard(int index) {
    if (index < 0 || index >= _cards.length || index == _index) return;
    _flip.value = 1;
    setState(() {
      _index = index;
      _side = FlashcardSide.question;
    });
  }

  void _onDragEnd(DragEndDetails details) {
    final velocity = details.primaryVelocity ?? 0;
    final dragged = _dragged;
    _dragged = 0;
    if (dragged <= -FlashcardDeckView.swipeDistance ||
        velocity <= -FlashcardDeckView.swipeVelocity) {
      _showCard(_index + 1);
    } else if (dragged >= FlashcardDeckView.swipeDistance ||
        velocity >= FlashcardDeckView.swipeVelocity) {
      _showCard(_index - 1);
    }
  }

  @override
  Widget build(BuildContext context) {
    final deck = widget.deck;
    final card = _cards[_index];
    final bottomInset = MediaQuery.paddingOf(context).bottom;
    return AnimatedBuilder(
      animation: _flip,
      builder: (context, _) {
        final side = _shownSide;
        final example = card.example;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: SingleChildScrollView(
                padding: FlashcardDeckView.contentPadding,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    FlashcardDeckHeading(
                      title: deck.title,
                      topic: deck.topic,
                      index: _index,
                      count: _cards.length,
                    ),
                    const SizedBox(height: FlashcardDeckView.sectionGap),
                    Semantics(
                      customSemanticsActions: {
                        if (_index < _cards.length - 1)
                          const CustomSemanticsAction(label: 'Next card'): () =>
                              _showCard(_index + 1),
                        if (_index > 0)
                          const CustomSemanticsAction(
                            label: 'Previous card',
                          ): () =>
                              _showCard(_index - 1),
                      },
                      child: GestureDetector(
                        key: const ValueKey('flashcard-swipe'),
                        onHorizontalDragStart: (_) => _dragged = 0,
                        onHorizontalDragUpdate: (details) =>
                            _dragged += details.primaryDelta ?? 0,
                        onHorizontalDragEnd: _onDragEnd,
                        child: FlashcardStack(
                          card: card,
                          side: side,
                          turn: _flip.isAnimating ? _turn.value : 0,
                          onTap: _turnCard,
                        ),
                      ),
                    ),
                    if (side == FlashcardSide.question || example != null) ...[
                      const SizedBox(height: FlashcardDeckView.sectionGap),
                      FlashcardStudyNote(
                        key: ValueKey('flashcard-note-${side.name}'),
                        title: side == FlashcardSide.question
                            ? FlashcardDeckView.recallTitle
                            : FlashcardDeckView.exampleTitle,
                        body: side == FlashcardSide.question
                            ? FlashcardDeckView.recallBody
                            : example!,
                        fill: side.noteFill,
                      ),
                    ],
                  ],
                ),
              ),
            ),
            Padding(
              padding: EdgeInsets.fromLTRB(
                AppSpacing.xl,
                FlashcardDeckView.actionGap,
                AppSpacing.xl,
                FlashcardDeckView.actionGap +
                    math.max(
                      FlashcardDeckView.homeIndicatorHeight,
                      bottomInset,
                    ),
              ),
              child: AppButton(
                key: const ValueKey('flashcard-action'),
                label: side.actionLabel,
                onPressed: _turnCard,
                expand: true,
              ),
            ),
          ],
        );
      },
    );
  }
}
