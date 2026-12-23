/// A board-exam review center the student is enrolled in (v2 CF7, "Review
/// center"): its programs and the next mock exam.
library;

/// How a review program is taught (CF7 draws a person glyph for FAR and
/// AFAR and a book for Taxation; INC-106).
enum ReviewProgramFormat {
  /// Lectures by a reviewer ("Prof. Dela Peña"): the person glyph.
  lectures,

  /// Modules to read on one's own: the book glyph.
  modules,
}

/// One subject a review center covers (CF7 Programs): "FAR · Financial
/// Accounting", "Prof. Dela Peña · 12 modules · 40% done".
final class ReviewProgram {
  const ReviewProgram({
    required this.id,
    required this.title,
    required this.reviewer,
    required this.moduleCount,
    required this.progress,
    required this.format,
    this.code,
  });

  final String id;

  /// "FAR"; null when the subject has no short code ("Taxation").
  final String? code;

  /// "Financial Accounting".
  final String title;

  /// "Prof. Dela Peña".
  final String reviewer;
  final int moduleCount;

  /// Share done, 0–1; 0 is "Not started".
  final double progress;
  final ReviewProgramFormat format;

  ReviewProgram copyWith({
    String? id,
    String? code,
    String? title,
    String? reviewer,
    int? moduleCount,
    double? progress,
    ReviewProgramFormat? format,
  }) => ReviewProgram(
    id: id ?? this.id,
    code: code ?? this.code,
    title: title ?? this.title,
    reviewer: reviewer ?? this.reviewer,
    moduleCount: moduleCount ?? this.moduleCount,
    progress: progress ?? this.progress,
    format: format ?? this.format,
  );
}

/// A mock board exam a review center gives (CF7 "Next: Mock board exam 2").
final class ReviewMockExam {
  const ReviewMockExam({
    required this.id,
    required this.title,
    required this.startsAt,
    required this.venue,
    required this.itemCount,
    this.reminderSet = false,
  });

  final String id;

  /// "Mock board exam 2".
  final String title;
  final DateTime startsAt;

  /// "On-site or in the app".
  final String venue;
  final int itemCount;

  /// Whether the student asked to be reminded ("Set reminder").
  final bool reminderSet;

  ReviewMockExam copyWith({
    String? id,
    String? title,
    DateTime? startsAt,
    String? venue,
    int? itemCount,
    bool? reminderSet,
  }) => ReviewMockExam(
    id: id ?? this.id,
    title: title ?? this.title,
    startsAt: startsAt ?? this.startsAt,
    venue: venue ?? this.venue,
    itemCount: itemCount ?? this.itemCount,
    reminderSet: reminderSet ?? this.reminderSet,
  );
}

/// A review center (CF7): "CPA Review Butuan", "Organization · Batch 2027 ·
/// May board exam", verified, the board exam date, mock exams taken,
/// readiness, its programs and the next mock exam.
final class ReviewCenter {
  const ReviewCenter({
    required this.id,
    required this.name,
    required this.kind,
    required this.batch,
    required this.exam,
    required this.boardExamOn,
    required this.mockExamsTaken,
    required this.mockExamsTotal,
    required this.readiness,
    this.verified = false,
    this.programs = const [],
    this.nextMockExam,
  });

  final String id;

  /// "CPA Review Butuan".
  final String name;

  /// "Organization".
  final String kind;

  /// "Batch 2027".
  final String batch;

  /// "May board exam".
  final String exam;

  /// The day of the board exam ("214 Days to board").
  final DateTime boardExamOn;
  final int mockExamsTaken;
  final int mockExamsTotal;

  /// How ready the student is, 0–1 ("58% Readiness").
  final double readiness;
  final bool verified;
  final List<ReviewProgram> programs;

  /// The next mock exam; null when none is planned.
  final ReviewMockExam? nextMockExam;

  ReviewCenter copyWith({
    String? id,
    String? name,
    String? kind,
    String? batch,
    String? exam,
    DateTime? boardExamOn,
    int? mockExamsTaken,
    int? mockExamsTotal,
    double? readiness,
    bool? verified,
    List<ReviewProgram>? programs,
    ReviewMockExam? nextMockExam,
  }) => ReviewCenter(
    id: id ?? this.id,
    name: name ?? this.name,
    kind: kind ?? this.kind,
    batch: batch ?? this.batch,
    exam: exam ?? this.exam,
    boardExamOn: boardExamOn ?? this.boardExamOn,
    mockExamsTaken: mockExamsTaken ?? this.mockExamsTaken,
    mockExamsTotal: mockExamsTotal ?? this.mockExamsTotal,
    readiness: readiness ?? this.readiness,
    verified: verified ?? this.verified,
    programs: programs ?? this.programs,
    nextMockExam: nextMockExam ?? this.nextMockExam,
  );
}
