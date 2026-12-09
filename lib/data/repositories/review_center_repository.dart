import '../models/review_center.dart';

/// The board-exam review centers the student is enrolled in (v2 CF7).
abstract interface class ReviewCenterRepository {
  /// Every review center the student is in (the "Review centers" rows on
  /// My Classes, 93).
  Future<List<ReviewCenter>> fetchReviewCenters();

  /// One review center (CF7). Throws a `RepositoryException` for an unknown
  /// center.
  Future<ReviewCenter> fetchReviewCenter(String centerId);

  /// Turns the reminder for the mock exam [examId] of [centerId] on or off
  /// ("Set reminder") and returns the exam as it is now. Throws for an
  /// unknown center or exam.
  Future<ReviewMockExam> setMockExamReminder(
    String centerId,
    String examId, {
    required bool on,
  });
}
