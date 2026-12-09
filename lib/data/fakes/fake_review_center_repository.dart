import '../models/review_center.dart';
import '../repositories/repository_exception.dart';
import '../repositories/review_center_repository.dart';
import 'fake_config.dart';
import 'samples/review_center_samples.dart';

/// In-memory [ReviewCenterRepository] with CF7's "CPA Review Butuan". The
/// empty scenario has no review center (and still finds this one by id, as
/// a deep link would). Dates come from [clock] when the fake is made; a
/// mock-exam reminder sticks for the life of the fake.
class FakeReviewCenterRepository implements ReviewCenterRepository {
  FakeReviewCenterRepository(this._config, {DateTime Function()? clock})
    : _center = cpaReviewButuanAt((clock ?? DateTime.now)());

  final FakeConfig _config;
  ReviewCenter _center;

  ReviewCenter _find(String centerId) {
    if (centerId == _center.id) return _center;
    throw RepositoryException('Unknown review center: $centerId');
  }

  @override
  Future<List<ReviewCenter>> fetchReviewCenters() =>
      _config.answerList('fetchReviewCenters', () => [_center]);

  @override
  Future<ReviewCenter> fetchReviewCenter(String centerId) =>
      _config.answer('fetchReviewCenter', () => _find(centerId));

  @override
  Future<ReviewMockExam> setMockExamReminder(
    String centerId,
    String examId, {
    required bool on,
  }) => _config.answer('setMockExamReminder', () {
    final center = _find(centerId);
    final exam = center.nextMockExam;
    if (exam == null || exam.id != examId) {
      throw RepositoryException('Unknown mock exam: $examId');
    }
    final updated = exam.copyWith(reminderSet: on);
    _center = center.copyWith(nextMockExam: updated);
    return updated;
  });
}
