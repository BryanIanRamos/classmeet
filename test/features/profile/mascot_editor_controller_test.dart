import 'package:classmeet/data/fakes/fake_config.dart';
import 'package:classmeet/data/fakes/fake_mascot_repository.dart';
import 'package:classmeet/data/fakes/samples/mascot_samples.dart';
import 'package:classmeet/data/models/mascot.dart';
import 'package:classmeet/data/providers.dart';
import 'package:classmeet/data/repositories/repository_exception.dart';
import 'package:classmeet/features/profile/application/mascot_providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

/// Mascots whose save fails while [failing] is set.
class _Flaky extends FakeMascotRepository {
  _Flaky() : super(FakeConfig.instant);

  bool failing = true;

  @override
  Future<Mascot> saveMine(Mascot mascot) => failing
      ? Future.error(const RepositoryException('down'))
      : super.saveMine(mascot);
}

void main() {
  ProviderContainer make({List<Object> overrides = const []}) {
    final container = ProviderContainer(
      overrides: [
        fakeConfigProvider.overrideWithValue(FakeConfig.instant),
        ...overrides.cast(),
      ],
      retry: (_, _) => null,
    );
    addTearDown(container.dispose);
    return container;
  }

  Future<MascotEditorState> load(ProviderContainer c) {
    c.listen(mascotEditorProvider, (_, _) {});
    return c.read(mascotEditorProvider.future);
  }

  MascotEditorState now(ProviderContainer c) =>
      c.read(mascotEditorProvider).requireValue;

  test('loads the owl, what is earned and the subjects', () async {
    final c = make();
    final s = await load(c);
    expect(s.draft.vibes, sampleMyMascot.vibes);
    expect(s.changed, isFalse);
    expect(s.subjects, contains('Introduction to Computing'));
    expect(s.owns(OwlHat.beanie), isTrue);
    expect(s.owns(OwlHat.crown), isFalse);
  });

  test('wear puts on earned pieces only', () async {
    final c = make();
    await load(c);
    final editor = c.read(mascotEditorProvider.notifier);
    editor
      ..wear(OwlHat.beanie)
      ..wear(OwlFeathers.forest)
      ..wear(OwlHat.crown);
    expect(now(c).draft.look.hat, OwlHat.beanie);
    expect(now(c).draft.look.feathers, OwlFeathers.forest);
    expect(now(c).changed, isTrue);
  });

  test('vibes: up to three, a tap again drops one', () async {
    final c = make();
    await load(c);
    final editor = c.read(mascotEditorProvider.notifier);
    editor
      ..toggleVibe(StudyVibe.nightOwl)
      ..toggleVibe(StudyVibe.deepDiver);
    expect(now(c).draft.vibes, hasLength(3));
    expect(now(c).draft.vibes, isNot(contains(StudyVibe.deepDiver)));
    editor.toggleVibe(StudyVibe.quizGrinder);
    expect(now(c).draft.vibes, [StudyVibe.noteTaker, StudyVibe.nightOwl]);
  });

  test('save stores the draft and refreshes my owl', () async {
    final c = make();
    await load(c);
    c.listen(myMascotProvider, (_, _) {});
    await c.read(myMascotProvider.future);
    final editor = c.read(mascotEditorProvider.notifier)
      ..wear(OwlGlasses.square)
      ..setMotto('  Keep going.  ')
      ..setSubject(null);
    expect(await editor.save(), isTrue);
    expect(now(c).changed, isFalse);
    expect(now(c).saved.motto, 'Keep going.');
    final mine = await c.read(myMascotProvider.future);
    expect(mine.look.glasses, OwlGlasses.square);
    expect(mine.favouriteSubject, isNull);
    expect(c.read(myOwlLookProvider).glasses, OwlGlasses.square);
  });

  test('a failed save keeps the draft and says so', () async {
    final flaky = _Flaky();
    final c = make(
      overrides: [mascotRepositoryProvider.overrideWithValue(flaky)],
    );
    await load(c);
    final editor = c.read(mascotEditorProvider.notifier)..wear(OwlHat.none);
    expect(await editor.save(), isFalse);
    expect(now(c).failure, MascotEditorController.saveFailed);
    expect(now(c).draft.look.hat, OwlHat.none);
    expect(now(c).saving, isFalse);
    flaky.failing = false;
    expect(await editor.save(), isTrue);
    expect(now(c).failure, isNull);
  });

  test("someone's look: theirs, or the starter owl", () async {
    final c = make();
    c.listen(mascotOfProvider('ara-dela-cruz'), (_, _) {});
    await c.read(mascotOfProvider('ara-dela-cruz').future);
    expect(c.read(owlLookOfProvider('ara-dela-cruz')).hat, OwlHat.beanie);
    expect(c.read(owlLookOfProvider('nobody')).hat, OwlHat.gradCap);
  });
}
