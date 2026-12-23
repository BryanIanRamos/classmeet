import 'dart:async';

import 'package:classmeet/data/fakes/fake_config.dart';
import 'package:classmeet/data/models/attempt.dart';
import 'package:classmeet/data/providers.dart';
import 'package:classmeet/data/repositories/attempt_repository.dart';
import 'package:classmeet/data/repositories/repository_exception.dart';
import 'package:classmeet/features/play/application/mistake_practice_starter.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

/// The app's attempt fake, whose practice starts can be held or failed.
class _Attempts implements AttemptRepository {
  _Attempts(this._inner);

  final AttemptRepository _inner;
  final classCodes = <String?>[];
  Completer<void>? gate;
  bool fail = false;

  @override
  Future<Attempt?> startMistakePractice({String? classCode}) async {
    classCodes.add(classCode);
    await gate?.future;
    if (fail) throw const RepositoryException('practice');
    return _inner.startMistakePractice(classCode: classCode);
  }

  @override
  Future<Attempt> fetchAttempt(String attemptId) =>
      _inner.fetchAttempt(attemptId);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  late ProviderContainer c;
  late _Attempts attempts;
  late ProviderSubscription<MistakePracticeStart> sub;

  /// The starter on the fakes of [config], listened to as the page does.
  void open({FakeConfig config = FakeConfig.instant}) {
    final fakes = ProviderContainer(
      overrides: [fakeConfigProvider.overrideWithValue(config)],
    );
    addTearDown(fakes.dispose);
    attempts = _Attempts(fakes.read(attemptRepositoryProvider));
    c = ProviderContainer(
      overrides: [
        fakeConfigProvider.overrideWithValue(config),
        attemptRepositoryProvider.overrideWithValue(attempts),
      ],
      retry: (_, _) => null,
    );
    addTearDown(c.dispose);
    sub = c.listen(mistakePracticeStarterProvider, (_, _) {});
  }

  MistakePracticeStarter starter() =>
      c.read(mistakePracticeStarterProvider.notifier);
  MistakePracticeStart state() => sub.read();

  test('starts idle', () {
    open();
    expect(state(), MistakePracticeStart.idle);
  });

  test('a start returns the practice attempt of the class chosen', () async {
    open();
    final id = await starter().start(classCode: 'ITE13');
    expect(id, isNotNull);
    expect(attempts.classCodes, ['ITE13']);
    expect(state(), MistakePracticeStart.idle);
    final attempt = await c.read(attemptRepositoryProvider).fetchAttempt(id!);
    expect(attempt.kind, AttemptKind.mistakePractice);
    expect(attempt.total, 1, reason: 'the sample RAM question');
  });

  test('All starts on every class', () async {
    open();
    expect(await starter().start(), isNotNull);
    expect(attempts.classCodes, [null]);
  });

  test('a class with nothing to practise says so; clear drops it', () async {
    open();
    expect(await starter().start(classCode: 'CSC126'), isNull);
    expect(state(), MistakePracticeStart.nothingToPractise);
    starter().clear();
    expect(state(), MistakePracticeStart.idle);
  });

  test('an empty bank has nothing to practise', () async {
    open(config: const FakeConfig(scenario: FakeScenario.empty));
    expect(await starter().start(), isNull);
    expect(state(), MistakePracticeStart.nothingToPractise);
  });

  test('a failed start says so; clear drops it, a new start works', () async {
    open();
    attempts.fail = true;
    expect(await starter().start(), isNull);
    expect(state(), MistakePracticeStart.failed);
    starter().clear();
    expect(state(), MistakePracticeStart.idle);

    expect(await starter().start(), isNull);
    expect(state(), MistakePracticeStart.failed);
    attempts.fail = false;
    expect(await starter().start(), isNotNull);
    expect(state(), MistakePracticeStart.idle);
  });

  test('the error scenario fails the start', () async {
    open(config: const FakeConfig(scenario: FakeScenario.error));
    expect(await starter().start(), isNull);
    expect(state(), MistakePracticeStart.failed);
  });

  test('one start at a time; clear leaves a running start', () async {
    open();
    attempts.gate = Completer<void>();
    final first = starter().start();
    expect(state(), MistakePracticeStart.starting);
    expect(await starter().start(), isNull, reason: 'the second tap');
    starter().clear();
    expect(state(), MistakePracticeStart.starting);

    attempts.gate!.complete();
    expect(await first, isNotNull);
    expect(attempts.classCodes, hasLength(1));
    expect(state(), MistakePracticeStart.idle);
  });

  test('a start that ends after the page is gone is dropped', () async {
    open();
    attempts.gate = Completer<void>();
    final first = starter().start();
    sub.close();
    await pumpEventQueue();
    expect(c.read(mistakePracticeStarterProvider.exists), isFalse);
    attempts.gate!.complete();
    expect(await first, isNull);
  });

  test('a failure after the page is gone is dropped too', () async {
    open();
    attempts
      ..gate = Completer<void>()
      ..fail = true;
    final first = starter().start();
    sub.close();
    await pumpEventQueue();
    attempts.gate!.complete();
    expect(await first, isNull);
  });
}
