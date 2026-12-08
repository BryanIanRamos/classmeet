import '../models/sharing.dart';
import '../repositories/repository_exception.dart';
import '../repositories/sharing_repository.dart';
import 'fake_config.dart';
import 'samples/sharing_samples.dart';

/// In-memory [SharingRepository] over the CF10, CF14–CF16 sample world:
/// five shared items, the sample quiz shared by link (ranking and
/// challenge on) with its stats, the AI quiz not shared. The empty
/// scenario shares nothing with the student and the quiz has no plays.
/// Times come from [clock] when the fake is made.
class FakeSharingRepository implements SharingRepository {
  FakeSharingRepository(this._config, {DateTime Function()? clock})
    : _now = (clock ?? DateTime.now)();

  final FakeConfig _config;
  final DateTime _now;
  final _settings = <String, ShareSettings>{
    for (final s in [sampleShareSettings, numberSystemsShareSettings])
      s.quizId: s,
  };

  ShareSettings _settingsOf(String quizId) {
    final settings = _settings[quizId];
    if (settings == null) throw RepositoryException('Unknown quiz: $quizId');
    return settings;
  }

  CreatorStats _statsOf(String quizId) {
    final settings = _settingsOf(quizId);
    final base = quizId == sampleCreatorStats.quizId && !_config.isEmpty
        ? sampleCreatorStats
        : CreatorStats(quizId: quizId, title: settings.title);
    return base.copyWith(showRanking: settings.showRanking);
  }

  @override
  Future<List<SharedItem>> fetchSharedWithMe() =>
      _config.answerList('fetchSharedWithMe', () => sharedWithMeSample(_now));

  @override
  Future<ShareSettings> fetchShareSettings(String quizId) =>
      _config.answer('fetchShareSettings', () => _settingsOf(quizId));

  @override
  Future<ShareSettings> saveShareSettings(ShareSettings settings) =>
      _config.answer('saveShareSettings', () {
        _settingsOf(settings.quizId);
        if (settings.challengeMode && settings.bestCorrect == null) {
          throw const RepositoryException('Play the quiz before a challenge');
        }
        return _settings[settings.quizId] = settings;
      });

  @override
  Future<SharedLinkPreview> fetchLinkPreview(String code) =>
      _config.answer('fetchLinkPreview', () {
        final link = shareLinkOf(code.trim().toUpperCase());
        final settings = _settings.values.firstWhere(
          (s) => s.link == link && s.access != ShareAccess.private,
          orElse: () => throw RepositoryException('Unknown link: $code'),
        );
        return SharedLinkPreview(
          code: code.trim().toUpperCase(),
          link: link,
          sharer: settings.author,
          quizId: settings.quizId,
          title: settings.title,
          questionCount: settings.questionCount,
          scoreToBeat: settings.challengeMode ? settings.bestCorrect : null,
          topPlayers: settings.showRanking && !_config.isEmpty
              ? sampleTopPlayers
              : const [],
        );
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
