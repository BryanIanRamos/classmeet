import '../models/mistake.dart';
import '../models/quiz.dart';
import '../repositories/mistake_repository.dart';
import '../repositories/repository_exception.dart';
import 'fake_config.dart';
import 'samples/mistake_samples.dart';

/// In-memory [MistakeRepository]. The attempt fake feeds it through
/// [recordMiss] and [notePractice], and builds mistake practice from
/// [practiceSet].
class FakeMistakeRepository implements MistakeRepository {
  FakeMistakeRepository(this._config);

  final FakeConfig _config;
  final List<MistakeEntry> _entries = List.of(sampleMistakes);

  /// The question behind each entry that can be practised, by question id.
  final Map<String, Question> _questions = Map.of(sampleMistakeQuestions);

  /// Most questions in one practice session.
  static const practiceSize = 10;

  /// Adds a missed question, or counts another miss and restarts its streak.
  /// Fake-only; called by the attempt fake for wrong and revealed answers.
  /// With [question], the entry can be practised (a question already known
  /// keeps its first version).
  void recordMiss({
    required String questionId,
    required String prompt,
    required String classCode,
    Question? question,
  }) {
    if (question != null) _questions.putIfAbsent(questionId, () => question);
    final i = _entries.indexWhere((e) => e.questionId == questionId);
    if (i < 0) {
      _entries.add(
        MistakeEntry(
          questionId: questionId,
          prompt: prompt,
          classCode: classCode,
        ),
      );
    } else {
      _entries[i] = _entries[i].copyWith(
        missCount: _entries[i].missCount + 1,
        correctStreak: 0,
      );
    }
  }

  @override
  Future<void> recordMisses({
    required String classCode,
    required List<Question> questions,
  }) => _config.answer('recordMisses', () {
    for (final q in questions) {
      recordMiss(
        questionId: q.id,
        prompt: q.prompt,
        classCode: classCode,
        question: q,
      );
    }
  });

  @override
  Future<List<MistakeEntry>> fetchMistakes({String? classCode}) =>
      _config.answerList('fetchMistakes', () {
        final list = _entries
            .where((e) => classCode == null || e.classCode == classCode)
            .toList();
        // Not yet mastered first; each group keeps its order.
        return [
          ...list.where((e) => !e.isMastered),
          ...list.where((e) => e.isMastered),
        ];
      });

  @override
  Future<MistakeBankSummary> fetchSummary() => _config.answer(
    'fetchSummary',
    () => MistakeBankSummary(
      total: _entries.length,
      mastered: _entries.where((e) => e.isMastered).length,
    ),
    empty: () => const MistakeBankSummary(total: 0, mastered: 0),
  );

  @override
  Future<MistakeDetail> fetchMistake(String questionId) => _config.answer(
    'fetchMistake',
    () {
      for (final entry in _entries) {
        if (entry.questionId == questionId) {
          return MistakeDetail(entry: entry, question: _questions[questionId]);
        }
      }
      throw const RepositoryException('That question is not in the bank');
    },
  );

  /// The questions to practise, with their entries: the entries of
  /// [classCode] (null: all) still to master that have a question, in the
  /// bank's order, at most [practiceSize]. Fake-only (the attempt fake's
  /// mistake practice).
  List<(MistakeEntry, Question)> practiceSet({String? classCode}) => [
    for (final e in _entries)
      if (!e.isMastered && (classCode == null || e.classCode == classCode))
        if (_questions[e.questionId] case final question?) (e, question),
  ].take(practiceSize).toList();

  /// [recordPractice] without the fake's latency or scenario, and null for a
  /// question the bank does not hold. Fake-only.
  MistakeEntry? notePractice(String questionId, {required bool correct}) {
    final i = _entries.indexWhere((e) => e.questionId == questionId);
    if (i < 0) return null;
    final e = _entries[i];
    return _entries[i] = correct
        ? e.copyWith(correctStreak: e.correctStreak + 1)
        : e.copyWith(missCount: e.missCount + 1, correctStreak: 0);
  }

  /// A correct practice answer adds one to the streak (two in a row master
  /// the question); a wrong one counts as another miss and restarts it.
  @override
  Future<MistakeEntry> recordPractice(
    String questionId, {
    required bool correct,
  }) => _config.answer(
    'recordPractice',
    () =>
        notePractice(questionId, correct: correct) ??
        (throw RepositoryException(
          'Question "$questionId" is not in the bank',
        )),
  );
}
