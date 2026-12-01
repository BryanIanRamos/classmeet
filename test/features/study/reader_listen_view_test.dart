import 'dart:async';
import 'dart:ui' show SemanticsAction, Tristate;

import 'package:classmeet/core/router/routes.dart';
import 'package:classmeet/core/theme/app_colors.dart';
import 'package:classmeet/core/theme/app_theme.dart';
import 'package:classmeet/core/widgets/buttons/app_button.dart';
import 'package:classmeet/core/widgets/feedback/app_loader.dart';
import 'package:classmeet/core/widgets/feedback/empty_state.dart';
import 'package:classmeet/core/widgets/feedback/error_state.dart';
import 'package:classmeet/core/widgets/selection/app_chip.dart';
import 'package:classmeet/data/fakes/fake_config.dart';
import 'package:classmeet/data/models/reader.dart';
import 'package:classmeet/data/providers.dart';
import 'package:classmeet/data/repositories/repository_exception.dart';
import 'package:classmeet/features/study/application/listen_controller.dart';
import 'package:classmeet/features/study/presentation/screens/reader_screen.dart';
import 'package:classmeet/features/study/presentation/widgets/listen_controls.dart';
import 'package:classmeet/features/study/presentation/widgets/listen_paragraph.dart';
import 'package:classmeet/features/study/presentation/widgets/listen_play_button.dart';
import 'package:classmeet/features/study/presentation/widgets/reader_listen_view.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart' show RenderParagraph;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/app_fonts.dart';
import '../home/home_test_helpers.dart';
import 'reader_test_helpers.dart';

final _listen = listenControllerProvider('week-1');

ListenState _state(WidgetTester tester) => container(tester).read(_listen);

/// The Listen state in a view that [_pumpView] opened.
ListenState _viewState(WidgetTester tester) => ProviderScope.containerOf(
  tester.element(find.byType(ReaderListenView)),
).read(_listen);

ListenController _controller(WidgetTester tester) =>
    container(tester).read(_listen.notifier);

Finder _key(String key) => find.byKey(ValueKey(key));

final _band = _key('listen-band');
final _transcript = _key('listen-transcript');

Duration _s(num seconds) => Duration(milliseconds: (seconds * 1000).round());

/// Opens the week-1 reader on its Listen tab, with the sample transcript:
/// 06:24 of seven sentences, in six paragraphs (the reviewer's own).
Future<void> _open(
  WidgetTester tester, {
  Size size = const Size(428, 926),
  FakeConfig config = FakeConfig.instant,
  List<Override> overrides = const [],
}) {
  return pumpHome(
    tester,
    size: size,
    config: config,
    location: Routes.reader('week-1', tab: 'listen'),
    overrides: overrides,
  );
}

/// Opens the reader on its Read tab, so a test can switch to Listen by hand
/// (a loading Listen view never settles).
Future<void> _openRead(WidgetTester tester, List<Override> overrides) {
  return pumpHome(
    tester,
    location: Routes.reader('week-1'),
    overrides: overrides,
  );
}

/// A reader whose transcript is [onTranscript]'s answer, the sample one by
/// default.
Override _reader(
  Future<Transcript> Function(String id, TestReaderRepository repo)
  onTranscript,
) {
  late final TestReaderRepository repo;
  repo = TestReaderRepository(onTranscript: (id, _) => onTranscript(id, repo));
  return readerRepositoryProvider.overrideWithValue(repo);
}

/// The paragraph that has the band, and the index of the current sentence in
/// it.
ListenParagraph _bandParagraph(WidgetTester tester) =>
    tester.widget<ListenParagraph>(
      find
          .ancestor(of: _band.first, matching: find.byType(ListenParagraph))
          .first,
    );

/// The text of the sentence on the band.
String _bandSentence(WidgetTester tester) {
  final paragraph = _bandParagraph(tester);
  return paragraph.sentences[paragraph.current!];
}

/// The Listen view alone in the frame's content area: [width] wide and
/// [height] high with a bottom inset of [inset].
Future<void> _pumpView(
  WidgetTester tester, {
  required double width,
  required double height,
  double inset = 0,
  double scale = 1,
}) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [fakeConfigProvider.overrideWithValue(FakeConfig.instant)],
      retry: (_, _) => null,
      child: MaterialApp(
        theme: AppTheme.light,
        home: Builder(
          builder: (context) => MediaQuery(
            data: MediaQuery.of(context).copyWith(
              padding: EdgeInsets.only(bottom: inset),
              textScaler: TextScaler.linear(scale),
            ),
            child: Scaffold(
              body: Align(
                alignment: Alignment.topLeft,
                child: SizedBox(
                  width: width,
                  height: height,
                  child: const ReaderListenView(materialId: 'week-1'),
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  group('Listen mode (89)', () {
    testWidgets('shows the card, the transcript, the position and speeds', (
      tester,
    ) async {
      await _open(tester);
      final sentences = _state(tester).sentences;
      expect(find.byType(ReaderListenView), findsOneWidget);
      expect(find.text('Week 1 · Computer Basics'), findsOneWidget);
      expect(find.text('Playback speed'), findsOneWidget);
      for (final speed in PlaybackSpeed.values) {
        expect(find.text(speed.label), findsOneWidget);
      }
      expect(find.text('00:00'), findsOneWidget);
      expect(find.text('06:24'), findsOneWidget);
      // The reviewer's paragraphs: one sentence, one, then two, and so on.
      expect(find.text(sentences[0].text), findsOneWidget);
      expect(find.text(sentences[1].text), findsOneWidget);
      expect(
        find.text('${sentences[2].text} ${sentences[3].text}'),
        findsOneWidget,
      );
      for (final i in [4, 5, 6]) {
        expect(find.text(sentences[i].text), findsOneWidget);
      }
      expect(find.byType(ListenParagraph), findsNWidgets(6));
      // Paused, at the start, 1x.
      expect(_state(tester).playing, isFalse);
      expect(_state(tester).speed, PlaybackSpeed.x1);
      expect(tester.widget<AppChip>(_key('listen-speed-x1')).selected, isTrue);
      expect(
        tester.widget<ListenPlayButton>(_key('listen-play')).playing,
        isFalse,
      );
      expect(tester.takeException(), isNull);
    });

    testWidgets('the first sentence is on the band at the start', (
      tester,
    ) async {
      await _open(tester);
      expect(_band, findsWidgets);
      expect(_bandSentence(tester), _state(tester).sentences[0].text);
      final box = tester.widget<DecoratedBox>(_band.first);
      expect((box.decoration as BoxDecoration).color, AppColors.sage100);
    });

    testWidgets('the title block and the tabs stay while it scrolls', (
      tester,
    ) async {
      await _open(tester, size: const Size(360, 640));
      expect(find.text('Computer Basics'), findsOneWidget);
      final tabs = tester.getRect(find.text('Listen')).top;
      await tester.drag(find.text('Playback speed'), const Offset(0, -300));
      await tester.pumpAndSettle();
      expect(tester.getRect(find.text('Listen')).top, tabs);
      expect(find.text('Computer Basics'), findsOneWidget);
    });

    group('playing', () {
      testWidgets('Play starts, Pause stops', (tester) async {
        await _open(tester);
        await tester.tap(_key('listen-play'));
        await tester.pump();
        expect(_state(tester).playing, isTrue);
        expect(
          tester.widget<ListenPlayButton>(_key('listen-play')).playing,
          isTrue,
        );
        await tester.pump(const Duration(seconds: 3));
        expect(find.text('00:03'), findsOneWidget);
        await tester.tap(_key('listen-play'));
        await tester.pump();
        expect(_state(tester).playing, isFalse);
        await tester.pump(const Duration(seconds: 3));
        expect(find.text('00:03'), findsOneWidget, reason: 'paused');
        expect(
          tester.widget<ListenPlayButton>(_key('listen-play')).playing,
          isFalse,
        );
      });

      testWidgets('the band follows the sentence being read', (tester) async {
        await _open(tester);
        final sentences = _state(tester).sentences;
        await tester.tap(_key('listen-play'));
        await tester.pump(sentences[1].start + const Duration(seconds: 1));
        expect(_state(tester).currentIndex, 1);
        expect(_bandSentence(tester), sentences[1].text);
        // The band is over that sentence's text, 20 high.
        final text = tester.getRect(find.text(sentences[1].text));
        final band = tester.getRect(_band.first);
        expect(band.left, text.left - 5);
        expect(band.top, text.top - 1);
        expect(band.bottom, text.top + 16 + 3, reason: 'one line, Ahem');

        // Into the third sentence, which shares its paragraph.
        await tester.pump(sentences[2].start - sentences[1].start);
        expect(_bandSentence(tester), sentences[2].text);
        expect(_bandParagraph(tester).sentences, [
          sentences[2].text,
          sentences[3].text,
        ], reason: 'two sentences run on in one paragraph');
        await tester.tap(_key('listen-play'));
        await tester.pump();
      });

      testWidgets('the time moves with the speed', (tester) async {
        await _open(tester);
        await tester.tap(find.text('1.5x'));
        await tester.pump();
        await tester.tap(_key('listen-play'));
        await tester.pump(const Duration(seconds: 4));
        expect(find.text('00:06'), findsOneWidget);
        await tester.tap(_key('listen-play'));
        await tester.pump();
      });

      testWidgets('at the end it pauses on the last sentence', (tester) async {
        await _open(tester);
        final controller = _controller(tester)..seek(_s(6 * 60 + 22));
        await tester.pump();
        await tester.tap(_key('listen-play'));
        await tester.pump(const Duration(seconds: 3));
        expect(_state(tester).playing, isFalse);
        expect(find.text('06:24'), findsNWidgets(2), reason: 'both ends');
        expect(
          tester.widget<ListenPlayButton>(_key('listen-play')).playing,
          isFalse,
        );
        expect(
          tester.widget<AppButton>(_key('listen-skip-forward')).onPressed,
          isNull,
        );
        expect(_bandSentence(tester), _state(tester).sentences.last.text);
        // Play from the end starts again.
        controller.togglePlaying();
        await tester.pump(const Duration(seconds: 2));
        expect(find.text('00:02'), findsOneWidget);
        controller.pause();
        await tester.pump();
      });
    });

    group('buttons', () {
      testWidgets('skip forward and back move by sentence', (tester) async {
        await _open(tester);
        final sentences = _state(tester).sentences;
        expect(
          tester.widget<AppButton>(_key('listen-skip-back')).onPressed,
          isNull,
          reason: 'nothing before the start',
        );
        await tester.tap(_key('listen-skip-forward'));
        await tester.pump();
        expect(_state(tester).position, sentences[1].start);
        expect(find.text('01:09'), findsOneWidget);
        expect(_bandSentence(tester), sentences[1].text);

        await tester.tap(_key('listen-skip-forward'));
        await tester.pump();
        expect(_state(tester).position, sentences[2].start);

        await tester.tap(_key('listen-skip-back'));
        await tester.pump();
        expect(_state(tester).position, sentences[1].start);
        expect(_bandSentence(tester), sentences[1].text);
      });

      testWidgets('skip forward from the last sentence goes to the end', (
        tester,
      ) async {
        await _open(tester);
        final sentences = _state(tester).sentences;
        _controller(tester).seek(sentences.last.start);
        await tester.pumpAndSettle();
        await tester.tap(_key('listen-skip-forward'));
        await tester.pump();
        expect(_state(tester).position, _state(tester).total);
        expect(_state(tester).playing, isFalse);
      });

      testWidgets('they have names for screen readers', (tester) async {
        final handle = tester.ensureSemantics();
        await _open(tester);
        expect(find.bySemanticsLabel('Previous sentence'), findsOneWidget);
        expect(find.bySemanticsLabel('Next sentence'), findsOneWidget);
        expect(find.bySemanticsLabel('Play'), findsOneWidget);
        expect(find.bySemanticsLabel('Pause'), findsNothing);
        await tester.tap(_key('listen-play'));
        await tester.pump();
        expect(find.bySemanticsLabel('Pause'), findsOneWidget);
        expect(find.bySemanticsLabel('Play'), findsNothing);
        expect(
          tester
              .getSemantics(find.bySemanticsLabel('Pause'))
              .getSemanticsData()
              .flagsCollection
              .isButton,
          isTrue,
        );
        await tester.tap(_key('listen-play'));
        await tester.pump();
        handle.dispose();
      });
    });

    group('position bar', () {
      testWidgets('a tap moves the audio there', (tester) async {
        await _open(tester);
        final bar = tester.getRect(_key('listen-progress'));
        await tester.tapAt(Offset(bar.left + bar.width / 2, bar.center.dy));
        await tester.pump();
        expect(
          _state(tester).position,
          const Duration(minutes: 3, seconds: 12),
        );
        expect(find.text('03:12'), findsOneWidget);
        // The fill follows (flat ended, as the design).
        final fill = tester.getSize(
          find.descendant(
            of: _key('listen-progress'),
            matching: find.byKey(const ValueKey('progress-fill')),
          ),
        );
        expect(fill.width, closeTo(bar.width / 2, 1));

        await tester.tapAt(Offset(bar.left + 1, bar.center.dy));
        await tester.pump();
        expect(_state(tester).position, lessThan(_s(3)));
        await tester.tapAt(Offset(bar.right - 1, bar.center.dy));
        await tester.pump();
        expect(_state(tester).position, greaterThan(_s(6 * 60 + 20)));
      });

      testWidgets('the time labels are part of the touch area', (tester) async {
        await _open(tester);
        final bar = tester.getRect(_key('listen-progress'));
        expect(bar.height, greaterThanOrEqualTo(40));
        await tester.tapAt(tester.getCenter(find.text('06:24')));
        await tester.pump();
        expect(_state(tester).fraction, greaterThan(0.9));
      });

      testWidgets('a drag follows the finger', (tester) async {
        await _open(tester);
        final bar = tester.getRect(_key('listen-progress'));
        await tester.dragFrom(
          Offset(bar.left + 10, bar.center.dy),
          Offset(bar.width / 2, 0),
        );
        await tester.pump();
        expect(
          _state(tester).fraction,
          closeTo((10 + bar.width / 2) / bar.width, 0.03),
        );
      });

      testWidgets('is one adjustable value for screen readers', (tester) async {
        final handle = tester.ensureSemantics();
        await _open(tester);
        final finder = find.bySemanticsLabel('Playback position');
        expect(finder, findsOneWidget);
        var data = tester.getSemantics(finder).getSemanticsData();
        expect(data.value, '00:00 of 06:24');
        expect(data.flagsCollection.isSlider, isTrue);
        tester.semantics.performAction(
          find.semantics.byLabel('Playback position'),
          SemanticsAction.increase,
        );
        await tester.pump();
        expect(_state(tester).position, _s(10));
        data = tester.getSemantics(finder).getSemanticsData();
        expect(data.value, '00:10 of 06:24');
        tester.semantics.performAction(
          find.semantics.byLabel('Playback position'),
          SemanticsAction.decrease,
        );
        await tester.pump();
        expect(_state(tester).position, Duration.zero);
        handle.dispose();
      });
    });

    group('transcript', () {
      testWidgets('tapping a sentence moves the audio to its start', (
        tester,
      ) async {
        await _open(tester);
        final sentences = _state(tester).sentences;
        await tester.tapOnText(find.textRange.ofSubstring(sentences[1].text));
        await tester.pump();
        expect(_state(tester).position, sentences[1].start);
        expect(_bandSentence(tester), sentences[1].text);
        expect(_state(tester).playing, isFalse, reason: 'it only seeks');
        // The second sentence of a paragraph.
        await tester.tapOnText(find.textRange.ofSubstring(sentences[3].text));
        await tester.pump();
        expect(_state(tester).position, sentences[3].start);
        expect(_bandSentence(tester), sentences[3].text);
      });

      testWidgets('scrolls to the sentence that is read', (tester) async {
        await _open(tester, size: const Size(360, 640));
        final sentences = _state(tester).sentences;
        final scroll = tester.state<ScrollableState>(
          find.descendant(of: _transcript, matching: find.byType(Scrollable)),
        );
        expect(scroll.position.pixels, 0);
        expect(scroll.position.maxScrollExtent, greaterThan(0));

        _controller(tester).seek(sentences.last.start);
        await tester.pumpAndSettle();
        expect(scroll.position.pixels, greaterThan(0));
        final area = tester.getRect(_transcript);
        final band = tester.getRect(_band.first);
        expect(band.top, greaterThanOrEqualTo(area.top - 0.5));
        expect(band.bottom, lessThanOrEqualTo(area.bottom + 0.5));
        expect(_bandSentence(tester), sentences.last.text);

        _controller(tester).seek(Duration.zero);
        await tester.pumpAndSettle();
        expect(scroll.position.pixels, 0);
      });

      testWidgets('does not scroll back while the sentence stays', (
        tester,
      ) async {
        await _open(tester, size: const Size(360, 640));
        final scroll = tester.state<ScrollableState>(
          find.descendant(of: _transcript, matching: find.byType(Scrollable)),
        );
        await tester.tap(_key('listen-play'));
        await tester.pump(const Duration(seconds: 1));
        await tester.drag(_transcript, const Offset(0, -60));
        await tester.pump();
        final away = scroll.position.pixels;
        expect(away, greaterThan(0));
        await tester.pump(const Duration(seconds: 2));
        expect(_state(tester).currentIndex, 0, reason: 'still the first');
        expect(scroll.position.pixels, away);
        await tester.tap(_key('listen-play'));
        await tester.pump();
      });
    });

    group('speed', () {
      testWidgets('a chip picks the speed', (tester) async {
        await _open(tester);
        await tester.tap(find.text('0.75x'));
        await tester.pump();
        expect(_state(tester).speed, PlaybackSpeed.x075);
        expect(
          tester.widget<AppChip>(_key('listen-speed-x075')).selected,
          true,
        );
        expect(tester.widget<AppChip>(_key('listen-speed-x1')).selected, false);
        await tester.tap(find.text('1.25x'));
        await tester.pump();
        expect(_state(tester).speed, PlaybackSpeed.x125);
        // Picking the chosen one again changes nothing.
        await tester.tap(find.text('1.25x'));
        await tester.pump();
        expect(_state(tester).speed, PlaybackSpeed.x125);
      });

      testWidgets('the chips are single-choice for screen readers', (
        tester,
      ) async {
        final handle = tester.ensureSemantics();
        await _open(tester);
        Tristate selected(PlaybackSpeed speed) => tester
            .getSemantics(_key('listen-speed-${speed.name}'))
            .getSemanticsData()
            .flagsCollection
            .isSelected;
        expect(selected(PlaybackSpeed.x1), Tristate.isTrue);
        expect(selected(PlaybackSpeed.x15), Tristate.isFalse);
        handle.dispose();
      });

      testWidgets('four chips fit in a row on a wide screen only with room', (
        tester,
      ) async {
        // The test font is far wider than Plus Jakarta Sans, so the chips
        // wrap to rows of their own width here; with the real fonts (last
        // group) they share the width.
        await _open(tester);
        expect(
          find.descendant(
            of: find.byType(ReaderListenView),
            matching: find.byType(Wrap),
          ),
          findsOneWidget,
        );
      });
    });

    group('states', () {
      testWidgets('loading shows a loader', (tester) async {
        final pending = Completer<void>();
        await _openRead(tester, [
          _reader((id, repo) async {
            await pending.future;
            return repo.base.fetchTranscript(id);
          }),
        ]);
        await tester.tap(find.text('Listen'));
        await tester.pump();
        expect(find.byType(AppLoader), findsOneWidget);
        expect(find.byType(ListenCard), findsNothing);
        expect(find.text('Computer Basics'), findsOneWidget, reason: 'tabs');
        pending.complete();
        await tester.pump();
        await tester.pump();
        expect(find.byType(AppLoader), findsNothing);
        expect(find.byType(ListenCard), findsOneWidget);
      });

      testWidgets('a failed load shows a retryable error', (tester) async {
        var calls = 0;
        await _openRead(tester, [
          _reader((id, repo) async {
            calls++;
            if (calls == 1) throw const RepositoryException('no transcript');
            return repo.base.fetchTranscript(id);
          }),
        ]);
        await tester.tap(find.text('Listen'));
        await tester.pumpAndSettle();
        expect(find.byType(ErrorState), findsOneWidget);
        expect(find.byType(ListenCard), findsNothing);
        // The reader itself loaded: only the transcript failed.
        expect(find.text('Computer Basics'), findsOneWidget);

        await tester.tap(find.text('Try again'));
        await tester.pumpAndSettle();
        expect(find.byType(ErrorState), findsNothing);
        expect(find.byType(ListenCard), findsOneWidget);
        expect(calls, 2);
      });

      testWidgets('a transcript without sentences is an empty state', (
        tester,
      ) async {
        await _open(
          tester,
          overrides: [
            _reader(
              (id, _) async => Transcript(materialId: id, total: Duration.zero),
            ),
          ],
        );
        expect(find.byType(EmptyState), findsOneWidget);
        expect(find.text('Nothing to listen to yet'), findsOneWidget);
        expect(find.byType(ListenCard), findsNothing);
      });

      testWidgets('the empty scenario still plays; sentences stand alone', (
        tester,
      ) async {
        // The sample reader has no sections in the empty scenario, so the
        // sentences do not group into the reviewer's paragraphs.
        await _open(tester, config: emptyConfig);
        final sentences = _state(tester).sentences;
        expect(sentences, isNotEmpty);
        expect(find.text(sentences[2].text), findsOneWidget);
        expect(find.text(sentences[3].text), findsOneWidget);
        expect(find.byType(ListenParagraph), findsNWidgets(sentences.length));
        expect(tester.takeException(), isNull);
      });

      testWidgets('the error scenario fails the reader before Listen', (
        tester,
      ) async {
        await _open(tester, config: errorConfig);
        expect(find.byType(ErrorState), findsOneWidget);
        expect(find.byType(ListenCard), findsNothing);
      });
    });

    group('leaving', () {
      testWidgets('another tab stops the playback', (tester) async {
        await _open(tester);
        await tester.tap(_key('listen-play'));
        await tester.pump(const Duration(seconds: 2));
        expect(_state(tester).position, _s(2));
        await tester.tap(find.text('Read'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 100));
        expect(find.byType(ReaderListenView), findsNothing);
        expect(container(tester).read(_listen.exists), isFalse);
        await tester.pump(const Duration(seconds: 5));
        expect(tester.takeException(), isNull);
        expect(find.text('1.1 What is a computer?'), findsOneWidget);
        // Back on Listen it starts over, paused.
        await tester.tap(find.text('Listen'));
        await tester.pumpAndSettle();
        expect(_state(tester).position, Duration.zero);
        expect(_state(tester).playing, isFalse);
      });

      testWidgets('the Back button stops the playback', (tester) async {
        await _open(tester);
        await tester.tap(_key('listen-play'));
        await tester.pump(const Duration(seconds: 1));
        await tester.tap(find.bySemanticsLabel('Back'));
        await tester.pumpAndSettle();
        expect(find.byType(ReaderScreen), findsNothing);
        expect(container(tester).read(_listen.exists), isFalse);
        expect(location(tester), Routes.home);
        expect(tester.takeException(), isNull);
      });

      testWidgets('leaving while the transcript loads does not throw', (
        tester,
      ) async {
        final pending = Completer<void>();
        await _openRead(tester, [
          _reader((id, repo) async {
            await pending.future;
            return repo.base.fetchTranscript(id);
          }),
        ]);
        await tester.tap(find.text('Listen'));
        await tester.pump();
        await tester.tap(find.text('Read'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 100));
        pending.complete();
        await tester.pump();
        expect(tester.takeException(), isNull);
      });
    });

    group('sizes', () {
      for (final size in const [
        Size(320, 568),
        Size(360, 640),
        Size(360, 800),
        Size(428, 926),
      ]) {
        testWidgets(
          'no overflow at ${size.width.round()}x${size.height.round()}',
          (tester) async {
            await _open(tester, size: size);
            expect(tester.takeException(), isNull);
            // Playing, with the band on the move.
            await tester.tap(_key('listen-play'));
            await tester.pump(const Duration(seconds: 100));
            expect(tester.takeException(), isNull);
            await tester.tap(_key('listen-play'));
            await tester.pump();
          },
        );
      }

      // The reader's own bar overflows by 4 at this scale (AppNavbarTop), so
      // the view is tried alone, with the room the reader gives it.
      for (final (width, height) in const [(328.0, 520.0), (396.0, 700.0)]) {
        testWidgets(
          'no overflow at text scale 1.3 in ${width.round()} x ${height.round()}',
          (tester) async {
            tester.view
              ..physicalSize = const Size(600, 900)
              ..devicePixelRatio = 1;
            addTearDown(tester.view.reset);
            await _pumpView(tester, width: width, height: height, scale: 1.3);
            expect(tester.takeException(), isNull);
            await tester.tap(_key('listen-play'));
            await tester.pump(const Duration(seconds: 150));
            expect(tester.takeException(), isNull);
            await tester.tap(_key('listen-play'));
            await tester.pump();
            // The scrub bar still has room for a finger.
            expect(
              tester.getSize(_key('listen-progress')).height,
              greaterThanOrEqualTo(40),
            );
          },
        );
      }

      testWidgets('the card fills the width and the view scrolls', (
        tester,
      ) async {
        await _open(tester);
        expect(tester.getSize(find.byType(ListenCard)).width, 396);
        await _open(tester, size: const Size(360, 640));
        final card = tester.getRect(find.byType(ListenCard));
        expect(card.width, 328);
        // "Playback speed" is below the card, past the bottom edge, until
        // the view is scrolled (from the card's art area: not the transcript).
        expect(
          tester.getRect(find.text('Playback speed')).bottom,
          greaterThan(640),
        );
        await tester.dragFrom(
          card.topCenter + const Offset(0, 20),
          const Offset(0, -400),
        );
        await tester.pumpAndSettle();
        expect(
          tester.getRect(find.text('Playback speed')).bottom,
          lessThanOrEqualTo(640),
        );
      });
    });
  });

  group('transcriptMaxHeight', () {
    const designed = 132.0; // 128 of text and the room for the bands.

    double max(double viewport, {double inset = 0, double scale = 1}) =>
        ReaderListenView.transcriptMaxHeight(
          viewportHeight: viewport,
          bottomInset: inset,
          scaler: TextScaler.linear(scale),
        );

    test('is the design 128 on the design frame and on smaller screens', () {
      // The reader's 428 x 870 frame: 614 under the tabs, 24 safe area.
      expect(max(614, inset: 24), designed);
      expect(max(500), designed);
      expect(max(0), designed);
    });

    test('grows by whole lines on a taller screen', () {
      // 16 a line; 99 spare is six lines.
      expect(max(614 + 100, inset: 24), designed + 6 * 16);
      expect(max(614 + 15, inset: 24), designed, reason: 'not a whole line');
      expect(max(732), designed + 8 * 16);
    });

    test('follows the text scale', () {
      expect(max(500, scale: 1.5), 128 * 1.5 + 4);
      expect(max(732, scale: 1.5), greaterThan(128 * 1.5 + 4));
    });

    test('without a bounded height it is the design height', () {
      expect(max(double.infinity), designed);
    });
  });

  group('formatPlaybackTime', () {
    test('minutes and seconds, two digits each', () {
      expect(formatPlaybackTime(Duration.zero), '00:00');
      expect(formatPlaybackTime(const Duration(seconds: 5)), '00:05');
      expect(
        formatPlaybackTime(const Duration(minutes: 2, seconds: 18)),
        '02:18',
      );
      expect(
        formatPlaybackTime(const Duration(minutes: 6, seconds: 24)),
        '06:24',
      );
    });

    test('rounds the seconds down; minutes go past 59', () {
      expect(formatPlaybackTime(const Duration(milliseconds: 1999)), '00:01');
      expect(formatPlaybackTime(const Duration(minutes: 75)), '75:00');
    });
  });

  // The test font is far wider than Plus Jakarta Sans; how the chips share
  // the width only holds with the real fonts. Keep this group last: loading
  // fonts changes every test after it.
  group('with the real fonts', () {
    setUpAll(() async {
      TestWidgetsFlutterBinding.ensureInitialized();
      await loadAppFonts();
    });

    testWidgets('on the design frame the card is 396 x 394, as spec 89', (
      tester,
    ) async {
      tester.view
        ..physicalSize = const Size(600, 900)
        ..devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      // 428 wide, 16 each side: the content is 396; 614 high with 24 safe
      // area under the tabs, as the 428 x 870 frame.
      await _pumpView(tester, width: 396, height: 614, inset: 24);
      final card = tester.getRect(find.byType(ListenCard));
      expect(card.width, 396);
      expect(card.height, 394);
      expect(card.top, 16, reason: '16 under the tabs');

      final title = tester.getRect(find.text('Week 1 · Computer Basics'));
      expect(title.top - card.top, 85, reason: 'the room for the art');
      expect(title.left - card.left, 16);
      expect(title.height, 20);

      final play = tester.getRect(_key('listen-play'));
      expect(play.size, const Size.square(53));
      expect(play.center.dx - card.left, 198, reason: 'centred');
      expect(card.bottom - play.bottom, 22);
      final back = tester.getRect(_key('listen-skip-back'));
      final forward = tester.getRect(_key('listen-skip-forward'));
      expect(back.size, const Size.square(48), reason: 'a finger-sized hit');
      // The 24 icons sit 12 inside their buttons: 24 from the play button, as
      // the spec.
      expect(play.left - back.right + 12, 24);
      expect(forward.left - play.right + 12, 24);

      final progress = tester.getRect(_key('listen-progress'));
      expect(progress.height, 42);
      expect(progress.left - card.left, 16);
      expect(play.top - progress.bottom, 12);
      final bar = tester.getRect(
        find.descendant(
          of: _key('listen-progress'),
          matching: find.byType(ClipRRect),
        ),
      );
      expect(bar.height, 8);
      expect(bar.top - progress.top, 8, reason: '4 + 4 above it');

      // The transcript: 128 of text, 16 under the title.
      final text = tester.getRect(
        find.text(_viewState(tester).sentences[0].text),
      );
      expect(text.top - title.bottom, 16);
      expect(text.left - card.left, 16);

      // Playback speed: 12 around, a 36 high row, then the 36 high chips.
      final label = tester.getRect(find.text('Playback speed'));
      expect(label.left - card.left, 12);
      expect(label.top - card.bottom, 12 + (36 - 20) / 2);
      final chips = [
        for (final speed in PlaybackSpeed.values)
          tester.getRect(_key('listen-speed-${speed.name}')),
      ];
      for (final chip in chips) {
        expect(chip.height, 36);
        expect(chip.width, 81);
        expect(chip.top - card.bottom, 12 + 36);
      }
      for (var i = 1; i < chips.length; i++) {
        expect(chips[i].left - chips[i - 1].right, 16);
      }
      expect(chips.first.left - card.left, 12);
      expect(tester.takeException(), isNull);
    });

    testWidgets('no label is cut short, at 428, 360 and text scale 1.3', (
      tester,
    ) async {
      tester.view
        ..physicalSize = const Size(600, 900)
        ..devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      for (final (width, scale) in const [
        (396.0, 1.0),
        (360.0 - 32, 1.0),
        (360.0 - 32, 1.3),
        (320.0 - 32, 1.0),
      ]) {
        await _pumpView(tester, width: width, height: 700, scale: scale);
        for (final speed in PlaybackSpeed.values) {
          final label = find.text(speed.label);
          expect(label, findsOneWidget);
          expect(
            tester.renderObject<RenderParagraph>(label).didExceedMaxLines,
            isFalse,
            reason: '${speed.label} at $width, scale $scale',
          );
          expect(tester.getRect(label).width, greaterThan(0));
        }
        expect(tester.takeException(), isNull, reason: '$width $scale');
      }
    });

    testWidgets('the chips share the width, or wrap when it is too little', (
      tester,
    ) async {
      tester.view
        ..physicalSize = const Size(600, 900)
        ..devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      Finder wrap() => find.descendant(
        of: find.byType(ReaderListenView),
        matching: find.byType(Wrap),
      );

      await _pumpView(tester, width: 396, height: 700);
      expect(wrap(), findsNothing);
      final wide = tester.getRect(_key('listen-speed-x1'));
      expect(wide.width, 81);

      // 360: the gap and the sides shrink, the chips still share the width.
      await _pumpView(tester, width: 328, height: 700);
      expect(wrap(), findsNothing);
      final chips = [
        for (final speed in PlaybackSpeed.values)
          tester.getRect(_key('listen-speed-${speed.name}')),
      ];
      expect(chips.map((c) => c.top).toSet(), hasLength(1), reason: 'one row');
      for (var i = 1; i < chips.length; i++) {
        expect(chips[i].left - chips[i - 1].right, 8);
      }
      expect(chips.last.right, lessThanOrEqualTo(328));

      // A large text scale: the chips take the width of their labels.
      await _pumpView(tester, width: 328, height: 700, scale: 1.5);
      expect(wrap(), findsOneWidget);
      final rows = {
        for (final speed in PlaybackSpeed.values)
          tester.getRect(_key('listen-speed-${speed.name}')).top,
      };
      expect(rows.length, greaterThan(1), reason: 'two rows');
    });

    testWidgets('the paragraph text is Grey-900 C1 12/16', (tester) async {
      tester.view
        ..physicalSize = const Size(600, 900)
        ..devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await _pumpView(tester, width: 396, height: 614, inset: 24);
      final text = tester.widget<Text>(
        find.text(_viewState(tester).sentences[1].text),
      );
      expect(text.style?.fontSize, 12);
      expect(text.style?.height, closeTo(16 / 12, 1e-9));
      expect(text.style?.color, AppColors.grey900);
    });
  });
}
