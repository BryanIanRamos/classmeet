import '../../models/work_feedback.dart';
import 'people_samples.dart';
import 'profile_samples.dart';
import 'sharing_samples.dart';

/// Likes on shared work before the student's own (D-43), by link code: the
/// student's quiz and reviewer, and what others shared.
const Map<String, int> sampleWorkLikes = {
  sampleShareCode: 12,
  sampleReviewerShareCode: 8,
  'R7DA': 24,
  'R3VC': 15,
  'W3HW': 31,
  'W1CB': 40,
};

/// Comments and replies on shared work (D-43), dated back from [now].
/// Friends comment on the student's quiz and reviewer (one reply is the
/// student's, so they can delete it), and the student has one comment on
/// Ara Matias's reviewer. `canDelete` and `likedByMe` are left for the fake.
List<WorkComment> sampleWorkComments(DateTime now) {
  DateTime ago({int days = 0, int hours = 0}) =>
      now.subtract(Duration(days: days, hours: hours));
  WorkComment c(
    String id,
    String code,
    String authorId,
    DateTime postedAt,
    String body, {
    String? replyTo,
    int likes = 0,
  }) => WorkComment(
    id: id,
    code: code,
    author: briefOf(samplePersonOf(authorId)!),
    postedAt: postedAt,
    body: body,
    replyToId: replyTo,
    likes: likes,
  );

  return [
    // The student's Intro to Computing Quiz.
    c(
      'wc-1',
      sampleShareCode,
      'ara-dela-cruz',
      ago(hours: 2),
      'Question 7 tricked me, good one!',
      likes: 3,
    ),
    c(
      'wc-2',
      sampleShareCode,
      sampleUser.id,
      ago(hours: 1),
      'Haha, that one gets everyone. Read the explanation after.',
      replyTo: 'wc-1',
      likes: 1,
    ),
    c(
      'wc-3',
      sampleShareCode,
      'kim-navarro',
      ago(days: 1),
      'Used this before our long quiz and it really helped.',
      likes: 5,
    ),
    c(
      'wc-4',
      sampleShareCode,
      'joshua-reyes',
      ago(hours: 20),
      'Same here. The identification part was the hardest.',
      replyTo: 'wc-3',
      likes: 1,
    ),
    c(
      'wc-5',
      sampleShareCode,
      'mika-ramos',
      ago(days: 3),
      'Can you make one for Week 3 too?',
      likes: 2,
    ),
    // The student's Data Structure Reviewer.
    c(
      'wc-6',
      sampleReviewerShareCode,
      'eya-santos',
      ago(hours: 5),
      'The stack vs queue part is so clear, thanks!',
      likes: 4,
    ),
    c(
      'wc-7',
      sampleReviewerShareCode,
      'leo-santos',
      ago(days: 2),
      'Saving this for finals.',
    ),
    // Others' reviewers.
    c(
      'wc-8',
      'R7DA',
      'kim-navarro',
      ago(days: 4),
      'The Big-O examples saved me.',
      likes: 6,
    ),
    c(
      'wc-9',
      'R7DA',
      araMatiasId,
      ago(days: 4, hours: -3),
      'Glad it helped!',
      replyTo: 'wc-8',
      likes: 2,
    ),
    c(
      'wc-10',
      'R7DA',
      sampleUser.id,
      ago(days: 2),
      'Short and clear. Thank you for sharing!',
      likes: 1,
    ),
    c(
      'wc-11',
      'R3VC',
      'carla-mendoza',
      ago(days: 1, hours: 6),
      'Is this for the CSC126 midterm?',
    ),
    c(
      'wc-12',
      'R3VC',
      joshuaBeteId,
      ago(days: 1),
      'Yes, chapters 1 to 3.',
      replyTo: 'wc-11',
      likes: 3,
    ),
    c('wc-13', 'W1CB', 'bea-lim', ago(days: 6), 'Thank you, Prof!', likes: 9),
  ];
}
