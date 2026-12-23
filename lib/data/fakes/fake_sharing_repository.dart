import '../models/people.dart';
import '../models/sharing.dart';
import '../repositories/repository_exception.dart';
import '../repositories/sharing_repository.dart';
import 'fake_config.dart';
import 'fake_me.dart';
import 'samples/people_samples.dart';
import 'samples/profile_samples.dart';
import 'samples/sharing_samples.dart';

/// In-memory [SharingRepository] over the CF10, CF14–CF16 sample world:
/// five shared items, the sample quiz shared by link (ranking and
/// challenge on) with its stats, the AI quiz not shared, and the student's
/// two reviewers (one by link, one private, D-35). A link's code finds the
/// student's shares first, then what others shared ([sampleSharedWorks]),
/// credited to its owner. The empty scenario shares nothing with the
/// student and the quiz has no plays. Times come from [clock] when the fake
/// is made.
class FakeSharingRepository implements SharingRepository {
  FakeSharingRepository(this._config, {DateTime Function()? clock, MeOf? me})
    : _now = (clock ?? DateTime.now)(),
      _meOf = me ?? sampleMe;

  final FakeConfig _config;
  final DateTime _now;

  /// The signed-in student, read on each call (D-46): the author of their
  /// shares and the owner on their links.
  final MeOf _meOf;
  final _settings = <String, ShareSettings>{
    for (final s in [
      sampleShareSettings,
      numberSystemsShareSettings,
      sampleReviewerShareSettings,
      privateReviewerShareSettings,
    ])
      s.itemId: s,
  };

  /// What the student shares beyond Private, as rows of their public
  /// profile (D-43). Fake-only: the people and feedback fakes read it.
  List<SharedWork> get myWorks => [
    for (final s in _settings.values)
      if (s.access != ShareAccess.private)
        SharedWork(
          ownerId: sampleUser.id,
          kind: s.kind,
          itemId: s.itemId,
          title: s.title,
          code: shareCodeOf(s.link),
          classCode: s.classCode,
          itemCount: s.itemCount,
        ),
  ];

  ShareSettings _settingsOf(String itemId) {
    final settings = _settings[itemId];
    if (settings == null) throw RepositoryException('Unknown item: $itemId');
    return settings.copyWith(author: _meOf().username);
  }

  /// [players] with the sample student's row under their current name.
  List<LinkPlayer> _named(List<LinkPlayer> players) => [
    for (final p in players)
      p.name == sampleUser.username ? p.copyWith(name: _meOf().username) : p,
  ];

  /// The stats of the student's quiz [quizId]; a reviewer has none.
  CreatorStats _statsOf(String quizId) {
    final settings = _settingsOf(quizId);
    if (settings.kind != SharedKind.quiz) {
      throw RepositoryException('Not a quiz: $quizId');
    }
    final base = quizId == sampleCreatorStats.quizId && !_config.isEmpty
        ? sampleCreatorStats
        : CreatorStats(quizId: quizId, title: settings.title);
    return base.copyWith(showRanking: settings.showRanking);
  }

  @override
  Future<List<SharedItem>> fetchSharedWithMe() =>
      _config.answerList('fetchSharedWithMe', () => sharedWithMeSample(_now));

  @override
  Future<ShareSettings> fetchShareSettings(String itemId) =>
      _config.answer('fetchShareSettings', () => _settingsOf(itemId));

  @override
  Future<ShareSettings> saveShareSettings(ShareSettings settings) =>
      _config.answer('saveShareSettings', () {
        final before = _settingsOf(settings.itemId);
        if (settings.kind != before.kind) {
          throw const RepositoryException("A share can't change its kind");
        }
        if (settings.kind != SharedKind.quiz &&
            (settings.showRanking || settings.challengeMode)) {
          throw const RepositoryException('Only quizzes rank or challenge');
        }
        if (settings.challengeMode && settings.bestCorrect == null) {
          throw const RepositoryException('Play the quiz before a challenge');
        }
        return _settings[settings.itemId] = settings;
      });

  @override
  Future<SharedLinkPreview> fetchLinkPreview(String code) =>
      _config.answer('fetchLinkPreview', () {
        final key = code.trim().toUpperCase();
        for (final settings in _settings.values) {
          if (shareCodeOf(settings.link) != key) continue;
          if (settings.access == ShareAccess.private) break;
          return SharedLinkPreview(
            code: key,
            link: settings.link,
            owner: briefOf(personOfProfile(_meOf())),
            kind: settings.kind,
            itemId: settings.itemId,
            title: settings.title,
            itemCount: settings.itemCount,
            classCode: settings.classCode,
            scoreToBeat: settings.challengeMode ? settings.bestCorrect : null,
            topPlayers: settings.showRanking && !_config.isEmpty
                ? _named(sampleTopPlayers)
                : const [],
          );
        }
        for (final work in sampleSharedWorks) {
          if (work.code != key) continue;
          return SharedLinkPreview(
            code: key,
            link: shareLinkOf(key, kind: work.kind),
            owner: briefOf(samplePersonOf(work.ownerId)!),
            kind: work.kind,
            itemId: work.itemId,
            title: work.title,
            itemCount: work.itemCount,
            classCode: work.classCode,
          );
        }
        throw RepositoryException('Unknown link: $code');
      });

  @override
  Future<CreatorStats> fetchCreatorStats(String quizId) =>
      _config.answer('fetchCreatorStats', () => _statsOf(quizId));

  @override
  Future<CreatorStats> setShowRanking(String quizId, {required bool show}) =>
      _config.answer('setShowRanking', () {
        _settings[quizId] = _settingsOf(quizId).copyWith(showRanking: show);
        return _statsOf(quizId);
      });
}
