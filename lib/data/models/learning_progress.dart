/// How the student is doing (v2 Account and planning, AP9–AP11): progress
/// over time, mastery per topic and the weekly recap.
library;

/// The time span AP9 shows ("This week", "Month", "Semester").
enum ProgressRange {
  week('This week'),
  month('Month'),
  semester('Semester');

  const ProgressRange(this.label);

  final String label;
}

/// How well the student knows one topic: "Trees 45% · needs review" (AP9),
/// "Networks 30%" (AP10).
final class TopicMastery {
  const TopicMastery({required this.name, this.score = 0});

  /// Topics below this need review (AP9 "needs review", AP10 "Review weak
  /// topics"). Provisional: the designs mark 45% and keep 74% and up.
  static const reviewBelow = 0.6;

  final String name;

  /// 0..1 from the student's quiz results.
  final double score;

  bool get needsReview => score < reviewBelow;

  TopicMastery copyWith({String? name, double? score}) =>
      TopicMastery(name: name ?? this.name, score: score ?? this.score);
}

/// The study mode that helps the student most: "Visual mind maps: +18% quiz
/// scores", "Based on your last 12 quizzes" (AP10).
final class StudyModeInsight {
  const StudyModeInsight({
    required this.mode,
    required this.gain,
    required this.quizzes,
  });

  /// "Visual mind maps".
  final String mode;

  /// 0..1, how much higher the quiz scores are after it (0.18).
  final double gain;

  /// How many quizzes it is based on.
  final int quizzes;

  StudyModeInsight copyWith({String? mode, double? gain, int? quizzes}) =>
      StudyModeInsight(
        mode: mode ?? this.mode,
        gain: gain ?? this.gain,
        quizzes: quizzes ?? this.quizzes,
      );
}

/// A subject's topics and how well each is known (AP10 "ITE 13 mastery").
final class SubjectMastery {
  const SubjectMastery({
    required this.subjectId,
    required this.title,
    this.topics = const [],
    this.bestMode,
  });

  final String subjectId;

  /// "ITE 13": the bar title is "ITE 13 mastery".
  final String title;

  /// In syllabus order.
  final List<TopicMastery> topics;

  /// Null until there are enough quizzes to tell.
  final StudyModeInsight? bestMode;

  /// The topics that need review, weakest first.
  List<TopicMastery> get weakTopics => [
    for (final topic in topics)
      if (topic.needsReview) topic,
  ]..sort((a, b) => a.score.compareTo(b.score));

  /// The score of [name], or 0 when the subject has no such topic.
  double scoreOf(String name) {
    for (final topic in topics) {
      if (topic.name == name) return topic.score;
    }
    return 0;
  }

  SubjectMastery copyWith({
    String? subjectId,
    String? title,
    List<TopicMastery>? topics,
    StudyModeInsight? bestMode,
  }) => SubjectMastery(
    subjectId: subjectId ?? this.subjectId,
    title: title ?? this.title,
    topics: topics ?? this.topics,
    bestMode: bestMode ?? this.bestMode,
  );
}

/// One bar of AP9's "Mastery trend": "W3", 52%.
final class TrendPoint {
  const TrendPoint({required this.label, required this.score});

  /// "W1", or a weekday ("Mon") for a week.
  final String label;

  /// 0..1.
  final double score;

  TrendPoint copyWith({String? label, double? score}) =>
      TrendPoint(label: label ?? this.label, score: score ?? this.score);
}

/// "You now get linked lists right 4 out of 5 times." (AP9).
final class ProgressHighlight {
  const ProgressHighlight({
    required this.topic,
    required this.right,
    required this.outOf,
  });

  /// "linked lists", lowercase for the sentence.
  final String topic;
  final int right;
  final int outOf;

  ProgressHighlight copyWith({String? topic, int? right, int? outOf}) =>
      ProgressHighlight(
        topic: topic ?? this.topic,
        right: right ?? this.right,
        outOf: outOf ?? this.outOf,
      );
}

/// Progress over one [range] (AP9): "Before vs now · Data Structures",
/// "Week 1 48%", "Now 76%", and the mastery trend.
final class LearningProgress {
  const LearningProgress({
    required this.range,
    this.subjectId,
    this.subjectName = '',
    this.startLabel = '',
    this.startScore = 0,
    this.nowScore = 0,
    this.trend = const [],
    this.trendUnit = '',
    this.highlight,
  });

  final ProgressRange range;

  /// The subject compared; null before any quiz results.
  final String? subjectId;

  /// "Data Structures".
  final String subjectName;

  /// "Week 1".
  final String startLabel;
  final double startScore;
  final double nowScore;

  /// Oldest first.
  final List<TrendPoint> trend;

  /// "per week".
  final String trendUnit;
  final ProgressHighlight? highlight;

  /// Whether there is anything to compare yet.
  bool get hasData => subjectId != null && trend.isNotEmpty;

  /// "+28 points": the change in whole percentage points.
  int get deltaPoints => ((nowScore - startScore) * 100).round();

  LearningProgress copyWith({
    ProgressRange? range,
    String? subjectId,
    String? subjectName,
    String? startLabel,
    double? startScore,
    double? nowScore,
    List<TrendPoint>? trend,
    String? trendUnit,
    ProgressHighlight? highlight,
  }) => LearningProgress(
    range: range ?? this.range,
    subjectId: subjectId ?? this.subjectId,
    subjectName: subjectName ?? this.subjectName,
    startLabel: startLabel ?? this.startLabel,
    startScore: startScore ?? this.startScore,
    nowScore: nowScore ?? this.nowScore,
    trend: trend ?? this.trend,
    trendUnit: trendUnit ?? this.trendUnit,
    highlight: highlight ?? this.highlight,
  );
}

/// "Biggest improvement": "Linked lists: 52% → 81%", "You fixed 9 mistakes
/// from your mistake bank." (AP11).
final class RecapImprovement {
  const RecapImprovement({
    required this.topic,
    required this.from,
    required this.to,
    this.mistakesFixed = 0,
  });

  final String topic;
  final double from;
  final double to;
  final int mistakesFixed;

  RecapImprovement copyWith({
    String? topic,
    double? from,
    double? to,
    int? mistakesFixed,
  }) => RecapImprovement(
    topic: topic ?? this.topic,
    from: from ?? this.from,
    to: to ?? this.to,
    mistakesFixed: mistakesFixed ?? this.mistakesFixed,
  );
}

/// "You helped": "12 classmates studied your DS Week 6 Reviewer", "4 of them
/// said it helped. 31 comments marked helpful." (AP11).
final class RecapHelped {
  const RecapHelped({
    required this.classmates,
    required this.materialTitle,
    this.saidHelped = 0,
    this.helpfulComments = 0,
  });

  final int classmates;

  /// "DS Week 6 Reviewer".
  final String materialTitle;
  final int saidHelped;
  final int helpfulComments;

  RecapHelped copyWith({
    int? classmates,
    String? materialTitle,
    int? saidHelped,
    int? helpfulComments,
  }) => RecapHelped(
    classmates: classmates ?? this.classmates,
    materialTitle: materialTitle ?? this.materialTitle,
    saidHelped: saidHelped ?? this.saidHelped,
    helpfulComments: helpfulComments ?? this.helpfulComments,
  );
}

/// The last seven days in one card (AP11 "Your week", "Oct 3 – Oct 9").
final class WeeklyRecap {
  const WeeklyRecap({
    required this.start,
    required this.end,
    this.studyMinutes = 0,
    this.questions = 0,
    this.accuracy = 0,
    this.improvement,
    this.helped,
  });

  /// The first and last day (midnight), both included.
  final DateTime start;
  final DateTime end;

  /// "3h 40m".
  final int studyMinutes;

  /// "186 Questions".
  final int questions;

  /// 0..1 ("78% Accuracy").
  final double accuracy;
  final RecapImprovement? improvement;
  final RecapHelped? helped;

  /// Whether the student studied at all this week.
  bool get hasActivity => studyMinutes > 0 || questions > 0;

  WeeklyRecap copyWith({
    DateTime? start,
    DateTime? end,
    int? studyMinutes,
    int? questions,
    double? accuracy,
    RecapImprovement? improvement,
    RecapHelped? helped,
  }) => WeeklyRecap(
    start: start ?? this.start,
    end: end ?? this.end,
    studyMinutes: studyMinutes ?? this.studyMinutes,
    questions: questions ?? this.questions,
    accuracy: accuracy ?? this.accuracy,
    improvement: improvement ?? this.improvement,
    helped: helped ?? this.helped,
  );
}
