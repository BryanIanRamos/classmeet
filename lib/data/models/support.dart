/// Help and feedback (GAP-74): what a student's message is about.
library;

/// The topic chips of Settings → Help and feedback.
enum FeedbackTopic {
  wrongAnswer('A wrong answer'),
  bug('Something broke'),
  idea('An idea'),
  other('Something else');

  const FeedbackTopic(this.label);

  final String label;
}
