import 'package:classmeet/data/fakes/fake_config.dart';
import 'package:classmeet/data/fakes/fake_mascot_repository.dart';
import 'package:classmeet/data/fakes/samples/mascot_samples.dart';
import 'package:classmeet/data/fakes/samples/profile_samples.dart';
import 'package:classmeet/data/models/mascot.dart';
import 'package:classmeet/data/repositories/repository_exception.dart';
import 'package:flutter_test/flutter_test.dart';

const _empty = FakeConfig(scenario: FakeScenario.empty, latency: Duration.zero);
const _error = FakeConfig(scenario: FakeScenario.error, latency: Duration.zero);

void main() {
  var points = 300;
  late FakeMascotRepository repo;

  setUp(() {
    points = 300;
    repo = FakeMascotRepository(FakeConfig.instant, studyPoints: () => points);
  });

  test("the student's owl: the sample, with traits from activity", () async {
    final mine = await repo.fetchMine();
    expect(mine.look.hat, OwlHat.gradCap);
    expect(mine.vibes, sampleMyMascot.vibes);
    expect(mine.motto, sampleMyMascot.motto);
    expect(mine.traits, [
      StudyTrait.streakKeeper,
      StudyTrait.helper,
      StudyTrait.sharer,
      StudyTrait.comebackKid,
    ]);
  });

  test('progress: points, best streak and earned badges', () async {
    final progress = await repo.fetchProgress();
    expect(progress.studyPoints, 300);
    expect(progress.bestStreakDays, sampleProfileSummary.bestStreakDays);
    expect(progress.badgeIds, {
      'badge-comeback',
      'badge-helper',
      'badge-exam-ready',
    });
  });

  test('unlocks: free, points, streak and badge rules', () async {
    final progress = await repo.fetchProgress();
    bool open(OwlPiece piece) => piece.unlock.isMetBy(progress);
    expect(open(OwlFeathers.ocean), isTrue);
    expect(open(OwlFeathers.berry), isTrue, reason: '200 points');
    expect(open(OwlFeathers.slate), isFalse, reason: '500 points');
    expect(open(OwlFeathers.sunset), isTrue, reason: '7-day streak');
    expect(open(OwlHat.crown), isFalse, reason: '30-day streak');
    expect(open(OwlFeathers.gold), isTrue, reason: 'Exam ready badge');
    expect(open(OwlGlasses.starShades), isFalse, reason: 'not earned');
  });

  test('a save keeps the look and words, trims the motto', () async {
    const look = OwlLook(
      feathers: OwlFeathers.berry,
      accent: OwlAccent.ember,
      hat: OwlHat.beanie,
      glasses: OwlGlasses.square,
      neckwear: OwlNeckwear.scarf,
    );
    final saved = await repo.saveMine(
      const Mascot(
        look: look,
        vibes: [StudyVibe.nightOwl],
        motto: '  Stay curious.  ',
        favouriteSubject: 'Database Management Systems',
        traits: [StudyTrait.helper],
      ),
    );
    expect(saved.motto, 'Stay curious.');
    expect(saved.traits, (await repo.fetchMine()).traits);
    final again = await repo.fetchMine();
    expect(again.look.hat, OwlHat.beanie);
    expect(again.look.feathers, OwlFeathers.berry);
    expect(again.vibes, [StudyVibe.nightOwl]);
    expect(again.favouriteSubject, 'Database Management Systems');
    expect((await repo.fetchFor(sampleUser.id)).look.hat, OwlHat.beanie);
  });

  test('a save refuses a piece not earned yet', () async {
    expect(
      () => repo.saveMine(const Mascot(look: OwlLook(hat: OwlHat.wizard))),
      throwsA(isA<RepositoryException>()),
    );
    points = 500;
    final saved = await repo.saveMine(
      const Mascot(look: OwlLook(hat: OwlHat.wizard)),
    );
    expect(saved.look.hat, OwlHat.wizard);
  });

  test('a save refuses four vibes or a long motto', () async {
    expect(
      () => repo.saveMine(
        const Mascot(
          vibes: [
            StudyVibe.nightOwl,
            StudyVibe.earlyBird,
            StudyVibe.deepDiver,
            StudyVibe.teamPlayer,
          ],
        ),
      ),
      throwsA(isA<RepositoryException>()),
    );
    expect(
      () => repo.saveMine(Mascot(motto: 'x' * (Mascot.maxMottoLength + 1))),
      throwsA(isA<RepositoryException>()),
    );
  });

  test("others' owls: samples, starter for the rest", () async {
    final ara = await repo.fetchFor('ara-dela-cruz');
    expect(ara.look.hat, OwlHat.beanie);
    expect(ara.vibes, hasLength(3));
    final kim = await repo.fetchFor('kim-navarro');
    expect(kim.look.hat, OwlHat.gradCap);
    expect(kim.saysNothing, isTrue);
    expect(() => repo.fetchFor('nobody'), throwsA(isA<RepositoryException>()));
  });

  test('empty: a new student with nothing earned', () async {
    final empty = FakeMascotRepository(_empty, studyPoints: () => 300);
    final mine = await empty.fetchMine();
    expect(mine.saysNothing, isTrue);
    expect((await empty.fetchProgress()).studyPoints, 0);
    expect((await empty.fetchFor('ara-dela-cruz')).saysNothing, isTrue);
  });

  test('error: every call throws', () async {
    final failing = FakeMascotRepository(_error);
    expect(failing.fetchMine(), throwsA(isA<RepositoryException>()));
    expect(failing.fetchProgress(), throwsA(isA<RepositoryException>()));
  });
}
