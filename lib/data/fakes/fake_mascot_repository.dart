import '../models/mascot.dart';
import '../models/profile.dart';
import '../repositories/mascot_repository.dart';
import '../repositories/repository_exception.dart';
import 'fake_config.dart';
import 'samples/mascot_samples.dart';
import 'samples/people_samples.dart';
import 'samples/profile_samples.dart';

/// In-memory [MascotRepository] (D-44). The student's owl starts as
/// [sampleMyMascot] and a save lasts as long as the fake; everyone else's
/// comes from [sampleMascots]. Unlocks follow [sampleProfileSummary]
/// (streak, badges) and [studyPoints], read on each call so points earned
/// later count. The empty scenario is a new student: starter owl, nothing
/// said, nothing earned.
class FakeMascotRepository implements MascotRepository {
  FakeMascotRepository(this._config, {int Function()? studyPoints})
    : _studyPoints = studyPoints ?? (() => 300),
      _mine = _config.isEmpty ? const Mascot() : sampleMyMascot;

  final FakeConfig _config;
  final int Function() _studyPoints;
  Mascot _mine;

  static String get _me => sampleUser.id;

  ProfileSummary get _summary =>
      _config.isEmpty ? const ProfileSummary() : sampleProfileSummary;

  OwlProgress get _progress => OwlProgress(
    studyPoints: _config.isEmpty ? 0 : _studyPoints(),
    bestStreakDays: _summary.bestStreakDays,
    badgeIds: {
      for (final badge in _summary.badges)
        if (badge.earned) badge.id,
    },
  );

  /// What the student's activity says about them.
  List<StudyTrait> get _myTraits {
    final summary = _summary;
    final progress = _progress;
    return [
      if (summary.bestStreakDays >= 7) StudyTrait.streakKeeper,
      if (summary.helpedClassmates >= 10) StudyTrait.helper,
      if (summary.reviewersShared >= 5) StudyTrait.sharer,
      if (progress.badgeIds.contains('badge-comeback')) StudyTrait.comebackKid,
    ];
  }

  Mascot get _mineWithTraits => _mine.copyWith(traits: _myTraits);

  @override
  Future<Mascot> fetchMine() => _config.answer('fetchMine', () {
    return _mineWithTraits;
  });

  @override
  Future<Mascot> saveMine(Mascot mascot) => _config.answer('saveMine', () {
    if (mascot.look.lockedFor(_progress) case final piece?) {
      throw RepositoryException('Not unlocked yet: $piece');
    }
    if (mascot.vibes.length > Mascot.maxVibes) {
      throw RepositoryException(
        'At most ${Mascot.maxVibes} vibes (${mascot.vibes.length} given)',
      );
    }
    final motto = mascot.motto.trim();
    if (motto.length > Mascot.maxMottoLength) {
      throw const RepositoryException(
        'Motto longer than ${Mascot.maxMottoLength} characters',
      );
    }
    _mine = mascot.copyWith(motto: motto, traits: const []);
    return _mineWithTraits;
  });

  @override
  Future<Mascot> fetchFor(String personId) => _config.answer('fetchFor', () {
    if (personId == _me) return _mineWithTraits;
    if (!samplePersons.any((person) => person.id == personId)) {
      throw RepositoryException('Unknown person: $personId');
    }
    if (_config.isEmpty) return const Mascot();
    return sampleMascots[personId] ?? const Mascot();
  });

  @override
  Future<OwlProgress> fetchProgress() =>
      _config.answer('fetchProgress', () => _progress);
}
