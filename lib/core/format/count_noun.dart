/// The noun for [count]: [singular] for 1, else [plural] (default: an "s"
/// added), as in "1 day" and "6 days".
String nounFor(int count, String singular, [String? plural]) =>
    count == 1 ? singular : (plural ?? '${singular}s');

/// A count with its noun: "1 new update", "2 new updates", "8 quizzes".
/// [plural] defaults to [singular] with an "s".
String countNoun(int count, String singular, [String? plural]) =>
    '$count ${nounFor(count, singular, plural)}';
