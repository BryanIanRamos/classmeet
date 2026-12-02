import 'dart:async';

import 'package:classmeet/data/models/mistake.dart';
import 'package:classmeet/features/play/application/mistake_bank_controller.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'mistake_bank_test_helpers.dart';

MistakeBankData _data({
  int total = 38,
  int mastered = 12,
  String? classCode,
  List<String> classCodes = sampleClassCodes,
}) => MistakeBankData(
  summary: MistakeBankSummary(total: total, mastered: mastered),
  classCodes: classCodes,
  entries: const [],
  classCode: classCode,
);

/// The question ids of [data]'s list, in order.
List<String> _ids(MistakeBankData data) => [
  for (final entry in data.entries) entry.questionId,
];

void main() {
  group('the page data', () {
    test('mistakeClassCodes lists each class once, as they first appear', () {
      final entries = [
        due('a', 'A', 'CSC126'),
        due('b', 'B', 'ITE13'),
        due('c', 'C', 'CSC126'),
        due('d', 'D', 'IS109'),
        due('e', 'E', 'ITE13'),
      ];
      expect(mistakeClassCodes(entries), ['CSC126', 'ITE13', 'IS109']);
      expect(mistakeClassCodes(const []), isEmpty);
    });

    test('dueCount is what is left to master in the whole bank', () {
      expect(_data().dueCount, 26);
      expect(_data(total: 5, mastered: 5).dueCount, 0);
      expect(_data(total: 3, mastered: 5).dueCount, 0, reason: 'not negative');
      expect(_data(total: 0, mastered: 0).dueCount, 0);
    });

    test('copyWith keeps the chosen class, unless a new one is given', () {
      final data = _data(classCode: 'ITE13');
      expect(data.copyWith().classCode, 'ITE13');
      expect(data.copyWith(classCode: () => 'IS109').classCode, 'IS109');
      expect(
        data.copyWith(classCode: () => null).classCode,
        isNull,
        reason: 'All',
      );
      expect(
        data.copyWith(listStatus: MistakeListStatus.failed).classCode,
        'ITE13',
      );
    });
  });

  group('MistakeBankController: the first load', () {
    test('loads the summary and the whole list together', () async {
      final mistakes = StubMistakes();
      final h = await MistakeBankControllerHarness.open(mistakes: mistakes);
      expect(h.state.hasValue, isTrue);
      expect(h.data.summary.total, 38);
      expect(h.data.summary.mastered, 12);
      expect(h.data.dueCount, 26);
      expect(h.data.classCodes, sampleClassCodes);
      expect(h.data.classCode, isNull, reason: 'All');
      expect(h.data.listStatus, MistakeListStatus.ready);
      expect(h.data.entries, hasLength(38));
      expect(mistakes.summaryCalls, 1);
      expect(mistakes.listCalls, [null]);
    });

    test('lists what is still to master first, then the mastered', () async {
      final h = await MistakeBankControllerHarness.open();
      final mastered = [for (final e in h.data.entries) e.isMastered];
      expect(mastered.take(26), everyElement(isFalse));
      expect(mastered.skip(26), everyElement(isTrue));
      // The design's questions lead.
      expect(
        [for (final e in h.data.entries.take(5)) e.prompt],
        [for (final row in designRows) row.$1],
      );
    });

    test('stays loading until the summary has answered', () async {
      final gate = Completer<void>();
      final mistakes = StubMistakes()..beforeFetchSummary = (_) => gate.future;
      final h = await MistakeBankControllerHarness.open(mistakes: mistakes);
      expect(
        h.state.isLoading,
        isTrue,
        reason: 'the list is in, not the summary',
      );
      expect(h.state.hasValue, isFalse);

      gate.complete();
      await pumpEventQueue();
      expect(h.state.hasValue, isTrue);
      expect(h.data.entries, hasLength(38));
    });

    test('stays loading until the list has answered', () async {
      final gate = Completer<void>();
      final mistakes = StubMistakes()
        ..beforeFetchMistakes = holdListCalls({1: gate});
      final h = await MistakeBankControllerHarness.open(mistakes: mistakes);
      expect(
        h.state.isLoading,
        isTrue,
        reason: 'the summary is in, not the list',
      );
      expect(h.state.hasValue, isFalse);

      gate.complete();
      await pumpEventQueue();
      expect(h.state.hasValue, isTrue);
      expect(h.data.summary.total, 38);
    });

    test('a failed list fails the page, and reload loads it again', () async {
      final mistakes = StubMistakes()..beforeFetchMistakes = failListCalls({1});
      final h = await MistakeBankControllerHarness.open(mistakes: mistakes);
      expect(h.state.hasError, isTrue);
      expect(h.state.hasValue, isFalse);

      unawaited(h.controller.reload());
      expect(h.state.isLoading, isTrue);
      await pumpEventQueue();
      expect(h.state.hasValue, isTrue);
      expect(h.data.entries, hasLength(38));
      expect(mistakes.summaryCalls, 2, reason: 'both are loaded again');
      expect(mistakes.listCalls, [null, null]);
    });

    test(
      'a failed summary fails the page, and reload loads it again',
      () async {
        final mistakes = StubMistakes()
          ..beforeFetchSummary = (call) async {
            if (call == 1) throw stubFailure;
          };
        final h = await MistakeBankControllerHarness.open(mistakes: mistakes);
        expect(h.state.hasError, isTrue);

        await h.controller.reload();
        expect(h.state.hasValue, isTrue);
        expect(h.data.summary.total, 38);
        expect(mistakes.listCalls, [null, null]);
      },
    );

    test('a reload that fails again stays failed', () async {
      final h = await MistakeBankControllerHarness.open(config: errorConfig);
      expect(h.state.hasError, isTrue);
      await h.controller.reload();
      expect(h.state.hasError, isTrue);
      expect(h.state.isLoading, isFalse);
    });

    test('an empty bank has no summary counts and no classes', () async {
      final h = await MistakeBankControllerHarness.open(config: emptyConfig);
      expect(h.state.hasValue, isTrue);
      expect(h.data.summary.total, 0);
      expect(h.data.dueCount, 0);
      expect(h.data.classCodes, isEmpty);
      expect(h.data.entries, isEmpty);
    });

    test(
      'the answer of an older reload does not replace a newer one',
      () async {
        final gate = Completer<void>();
        final mistakes = StubMistakes()
          ..beforeFetchMistakes = (call, classCode) async {
            if (call == 1) throw stubFailure;
            if (call == 2) await gate.future;
          };
        final h = await MistakeBankControllerHarness.open(mistakes: mistakes);
        expect(h.state.hasError, isTrue);

        // The first reload's list is held with the whole bank in it. The bank
        // shrinks behind its back, and is loaded again.
        unawaited(h.controller.reload());
        await pumpEventQueue();
        expect(mistakes.listCalls, hasLength(2));
        mistakes.entries.removeWhere((e) => e.classCode != 'ITE13');
        await h.controller.reload();
        expect(mistakes.listCalls, hasLength(3));
        expect(h.data.entries, hasLength(14));
        expect(h.data.classCodes, ['ITE13']);

        // The first reload answers last, with the old bank.
        gate.complete();
        await pumpEventQueue();
        expect(h.data.entries, hasLength(14), reason: 'the old answer');
        expect(h.data.classCodes, ['ITE13']);
        expect(h.data.summary.total, 14);
      },
    );
  });

  group('MistakeBankController: the class chips', () {
    test('a chip shows at once and loads its list under it', () async {
      final gate = Completer<void>();
      final mistakes = StubMistakes()
        ..beforeFetchMistakes = holdListCalls({2: gate});
      final h = await MistakeBankControllerHarness.open(mistakes: mistakes);

      unawaited(h.controller.selectClass('ITE13'));
      expect(h.data.classCode, 'ITE13', reason: 'at once');
      expect(h.data.listStatus, MistakeListStatus.loading);
      expect(h.data.summary.total, 38, reason: 'the summary stays');
      expect(h.data.classCodes, sampleClassCodes, reason: 'so do the chips');

      gate.complete();
      await pumpEventQueue();
      expect(h.data.listStatus, MistakeListStatus.ready);
      expect(h.data.classCode, 'ITE13');
      expect(h.data.entries, hasLength(14));
      expect(h.data.entries.map((e) => e.classCode).toSet(), {'ITE13'});
      expect(h.data.summary.total, 38);
      expect(h.data.summary.mastered, 12);
      expect(mistakes.listCalls, [null, 'ITE13']);
      expect(
        mistakes.summaryCalls,
        1,
        reason: 'the summary is not loaded again',
      );
    });

    test('All loads the whole list again', () async {
      final mistakes = StubMistakes();
      final h = await MistakeBankControllerHarness.open(mistakes: mistakes);
      await h.controller.selectClass('CSC126');
      expect(h.data.entries, hasLength(12));

      await h.controller.selectClass(null);
      expect(h.data.classCode, isNull);
      expect(h.data.entries, hasLength(38));
      expect(h.data.listStatus, MistakeListStatus.ready);
      expect(mistakes.listCalls, [null, 'CSC126', null]);
    });

    test('a tap on the chosen chip does nothing', () async {
      final mistakes = StubMistakes();
      final h = await MistakeBankControllerHarness.open(mistakes: mistakes);
      await h.controller.selectClass(null);
      expect(mistakes.listCalls, [null], reason: 'All is chosen already');

      await h.controller.selectClass('IS109');
      await h.controller.selectClass('IS109');
      expect(mistakes.listCalls, [null, 'IS109']);
      expect(h.data.listStatus, MistakeListStatus.ready);
    });

    test('a class with no questions has an empty list', () async {
      final mistakes = StubMistakes();
      final h = await MistakeBankControllerHarness.open(mistakes: mistakes);
      mistakes.entries.removeWhere((e) => e.classCode == 'IS109');
      await h.controller.selectClass('IS109');
      expect(h.data.listStatus, MistakeListStatus.ready);
      expect(h.data.entries, isEmpty);
      expect(h.data.classCodes, sampleClassCodes, reason: 'the chip stays');
    });

    test(
      'a failed list is flagged; the chip, summary and chips stay',
      () async {
        final mistakes = StubMistakes()
          ..beforeFetchMistakes = failListCalls({2});
        final h = await MistakeBankControllerHarness.open(mistakes: mistakes);
        await h.controller.selectClass('ITE13');
        expect(h.state.hasError, isFalse, reason: 'the page is not failed');
        expect(h.data.listStatus, MistakeListStatus.failed);
        expect(h.data.classCode, 'ITE13');
        expect(h.data.summary.total, 38);
        expect(h.data.classCodes, sampleClassCodes);
      },
    );

    test('retryList loads the list of the chosen chip again', () async {
      final mistakes = StubMistakes()..beforeFetchMistakes = failListCalls({2});
      final h = await MistakeBankControllerHarness.open(mistakes: mistakes);
      await h.controller.selectClass('ITE13');
      expect(h.data.listStatus, MistakeListStatus.failed);

      unawaited(h.controller.retryList());
      expect(h.data.listStatus, MistakeListStatus.loading);
      await pumpEventQueue();
      expect(h.data.listStatus, MistakeListStatus.ready);
      expect(h.data.classCode, 'ITE13');
      expect(h.data.entries, hasLength(14));
      expect(mistakes.listCalls, [null, 'ITE13', 'ITE13']);
    });

    test('a tap on the chosen chip tries its failed list again', () async {
      final mistakes = StubMistakes()..beforeFetchMistakes = failListCalls({2});
      final h = await MistakeBankControllerHarness.open(mistakes: mistakes);
      await h.controller.selectClass('ITE13');
      expect(h.data.listStatus, MistakeListStatus.failed);

      await h.controller.selectClass('ITE13');
      expect(h.data.listStatus, MistakeListStatus.ready);
      expect(mistakes.listCalls, [null, 'ITE13', 'ITE13']);
    });

    test('retryList while the list loads does not ask again', () async {
      final gate = Completer<void>();
      final mistakes = StubMistakes()
        ..beforeFetchMistakes = holdListCalls({2: gate});
      final h = await MistakeBankControllerHarness.open(mistakes: mistakes);
      unawaited(h.controller.selectClass('ITE13'));
      await h.controller.retryList();
      expect(mistakes.listCalls, [null, 'ITE13']);
      expect(h.data.listStatus, MistakeListStatus.loading);

      gate.complete();
      await pumpEventQueue();
      expect(h.data.listStatus, MistakeListStatus.ready);
    });

    test('another chip can be chosen after a failure', () async {
      final mistakes = StubMistakes()..beforeFetchMistakes = failListCalls({2});
      final h = await MistakeBankControllerHarness.open(mistakes: mistakes);
      await h.controller.selectClass('ITE13');
      await h.controller.selectClass('IS109');
      expect(h.data.listStatus, MistakeListStatus.ready);
      expect(h.data.classCode, 'IS109');
      expect(h.data.entries.map((e) => e.classCode).toSet(), {'IS109'});
    });

    test('nothing happens before the first load has finished', () async {
      final gate = Completer<void>();
      final mistakes = StubMistakes()
        ..beforeFetchMistakes = holdListCalls({1: gate});
      final h = await MistakeBankControllerHarness.open(mistakes: mistakes);
      expect(h.state.isLoading, isTrue);
      await h.controller.selectClass('ITE13');
      expect(mistakes.listCalls, [null], reason: 'only the first load');

      gate.complete();
      await pumpEventQueue();
      expect(h.data.classCode, isNull);
      expect(h.data.entries, hasLength(38));
      expect(mistakes.listCalls, [null]);
    });

    test('nothing happens while the page loads again', () async {
      final gate = Completer<void>();
      final mistakes = StubMistakes()
        ..beforeFetchMistakes = (call, classCode) async {
          if (call == 1) throw stubFailure;
          if (call == 2) await gate.future;
        };
      final h = await MistakeBankControllerHarness.open(mistakes: mistakes);
      unawaited(h.controller.reload());
      await pumpEventQueue();
      expect(h.state.isLoading, isTrue);

      await h.controller.selectClass('ITE13');
      expect(mistakes.listCalls, [null, null], reason: 'no chip request');
      gate.complete();
      await pumpEventQueue();
      expect(h.data.classCode, isNull);
    });

    test('an older, slower list does not replace the newest chip', () async {
      final slow = Completer<void>();
      final mistakes = StubMistakes()
        ..beforeFetchMistakes = holdListCalls({2: slow});
      final h = await MistakeBankControllerHarness.open(mistakes: mistakes);

      unawaited(h.controller.selectClass('ITE13')); // held
      await h.controller.selectClass('CSC126'); // answers at once
      expect(h.data.classCode, 'CSC126');
      expect(h.data.listStatus, MistakeListStatus.ready);
      expect(h.data.entries.map((e) => e.classCode).toSet(), {'CSC126'});

      // The ITE13 list comes in last.
      final before = _ids(h.data);
      slow.complete();
      await pumpEventQueue();
      expect(h.data.classCode, 'CSC126');
      expect(h.data.listStatus, MistakeListStatus.ready);
      expect(_ids(h.data), before, reason: 'still the CSC126 list');
    });

    test('an older, slower failure does not mark the newest list', () async {
      final slow = Completer<void>();
      final mistakes = StubMistakes()
        ..beforeFetchMistakes = holdListCalls({2: slow});
      final h = await MistakeBankControllerHarness.open(mistakes: mistakes);

      unawaited(h.controller.selectClass('ITE13')); // held
      await h.controller.selectClass('CSC126');
      slow.completeError(stubFailure);
      await pumpEventQueue();
      expect(h.data.listStatus, MistakeListStatus.ready);
      expect(h.data.classCode, 'CSC126');
      expect(h.data.entries, hasLength(12));
    });

    test('a list that is on its way is dropped when All is chosen', () async {
      final slow = Completer<void>();
      final mistakes = StubMistakes()
        ..beforeFetchMistakes = holdListCalls({2: slow});
      final h = await MistakeBankControllerHarness.open(mistakes: mistakes);

      unawaited(h.controller.selectClass('ITE13')); // held
      await h.controller.selectClass(null); // back to All, at once
      expect(h.data.classCode, isNull);
      expect(h.data.entries, hasLength(38));

      slow.complete();
      await pumpEventQueue();
      expect(h.data.classCode, isNull);
      expect(h.data.entries, hasLength(38));
      expect(h.data.listStatus, MistakeListStatus.ready);
    });

    test('a reload makes the list on its way stale', () async {
      final slow = Completer<void>();
      final mistakes = StubMistakes()
        ..beforeFetchMistakes = holdListCalls({2: slow});
      final h = await MistakeBankControllerHarness.open(mistakes: mistakes);

      unawaited(h.controller.selectClass('ITE13')); // held
      await h.controller.reload(); // loads the whole page again
      expect(h.data.classCode, isNull, reason: 'a fresh page');
      expect(h.data.entries, hasLength(38));

      slow.complete();
      await pumpEventQueue();
      expect(h.data.classCode, isNull);
      expect(h.data.entries, hasLength(38));
    });
  });

  group('MistakeBankController: leaving', () {
    test('while the first load runs, the late answer is dropped', () async {
      final gate = Completer<void>();
      final mistakes = StubMistakes()
        ..beforeFetchMistakes = holdListCalls({1: gate});
      final h = await MistakeBankControllerHarness.open(mistakes: mistakes);
      h.leave();
      await pumpEventQueue();
      expect(h.exists, isFalse, reason: 'auto-disposed');

      gate.complete();
      await pumpEventQueue();
      expect(h.exists, isFalse);
    });

    test('while a list loads, the late answer is dropped', () async {
      final gate = Completer<void>();
      final mistakes = StubMistakes()
        ..beforeFetchMistakes = holdListCalls({2: gate});
      final h = await MistakeBankControllerHarness.open(mistakes: mistakes);
      unawaited(h.controller.selectClass('ITE13'));
      h.leave();
      await pumpEventQueue();
      expect(h.exists, isFalse);

      gate.complete();
      await pumpEventQueue(); // a late state would throw here
      expect(h.exists, isFalse);
    });

    test('while a list loads, a late failure is dropped', () async {
      final gate = Completer<void>();
      final mistakes = StubMistakes()
        ..beforeFetchMistakes = holdListCalls({2: gate});
      final h = await MistakeBankControllerHarness.open(mistakes: mistakes);
      unawaited(h.controller.selectClass('ITE13'));
      h.leave();
      await pumpEventQueue();

      gate.completeError(stubFailure);
      await pumpEventQueue();
      expect(h.exists, isFalse);
    });

    test('while the page loads again, the late answer is dropped', () async {
      final gate = Completer<void>();
      final mistakes = StubMistakes()
        ..beforeFetchMistakes = (call, classCode) async {
          if (call == 1) throw stubFailure;
          if (call == 2) await gate.future;
        };
      final h = await MistakeBankControllerHarness.open(mistakes: mistakes);
      unawaited(h.controller.reload());
      await pumpEventQueue();
      h.leave();
      await pumpEventQueue();
      expect(h.exists, isFalse);

      gate.complete();
      await pumpEventQueue();
      expect(h.exists, isFalse);
    });
  });
}
