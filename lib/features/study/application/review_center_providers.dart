import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/models/review_center.dart';
import '../../../data/providers.dart';

/// The tabs of a review center (CF7). Only Programs is designed; the others
/// show "Coming soon" (GAP-77).
enum ReviewCenterTab {
  programs('Programs'),
  schedule('Schedule'),
  mockExams('Mock exams'),
  news('News');

  const ReviewCenterTab(this.label);

  final String label;
}

/// The review centers the student is in (the "Review centers" rows on My
/// Classes, 93).
final reviewCentersProvider = FutureProvider.autoDispose<List<ReviewCenter>>(
  (ref) => ref.watch(reviewCenterRepositoryProvider).fetchReviewCenters(),
);

/// One review center (CF7).
final reviewCenterProvider = FutureProvider.autoDispose
    .family<ReviewCenter, String>(
      (ref, centerId) =>
          ref.watch(reviewCenterRepositoryProvider).fetchReviewCenter(centerId),
    );

/// "Set reminder" on CF7 for one review center: the reminder state the last
/// change came back with, whether a change is on its way, and whether the
/// last one failed.
final class MockExamReminderState {
  const MockExamReminderState({
    this.reminderSet,
    this.saving = false,
    this.failed = false,
  });

  /// What the last change returned; null before any change.
  final bool? reminderSet;
  final bool saving;
  final bool failed;

  /// Whether [exam]'s reminder is on, as the screen shows it.
  bool isSet(ReviewMockExam exam) => reminderSet ?? exam.reminderSet;
}

/// Turns the next mock exam's reminder on or off for the review center
/// [centerId]. The change sticks in the repository, so a reload reads it
/// back.
class MockExamReminderController extends Notifier<MockExamReminderState> {
  MockExamReminderController(this.centerId);

  final String centerId;

  @override
  MockExamReminderState build() => const MockExamReminderState();

  /// Sets [exam]'s reminder to [on]; ignored while a change is on its way.
  Future<void> set(ReviewMockExam exam, {required bool on}) async {
    if (state.saving) return;
    final keepAlive = ref.keepAlive();
    state = MockExamReminderState(reminderSet: state.reminderSet, saving: true);
    try {
      final updated = await ref
          .read(reviewCenterRepositoryProvider)
          .setMockExamReminder(centerId, exam.id, on: on);
      if (!ref.mounted) return;
      state = MockExamReminderState(reminderSet: updated.reminderSet);
    } on Object {
      if (ref.mounted) {
        state = MockExamReminderState(
          reminderSet: state.reminderSet,
          failed: true,
        );
      }
    } finally {
      keepAlive.close();
    }
  }

  /// Hides the failure notice.
  void dismissFailure() =>
      state = MockExamReminderState(reminderSet: state.reminderSet);
}

final mockExamReminderControllerProvider = NotifierProvider.autoDispose
    .family<MockExamReminderController, MockExamReminderState, String>(
      MockExamReminderController.new,
    );
