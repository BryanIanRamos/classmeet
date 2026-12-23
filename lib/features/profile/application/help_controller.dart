import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/models/support.dart';
import '../../../data/providers.dart';
import '../../../data/repositories/profile_repository.dart';

/// Settings → Help and feedback (GAP-74): the message being written, and
/// whether it is sending, was sent or failed.
final class HelpState {
  const HelpState({
    this.topic = FeedbackTopic.wrongAnswer,
    this.message = '',
    this.sending = false,
    this.sent = false,
    this.showErrors = false,
    this.failure,
  });

  final FeedbackTopic topic;
  final String message;
  final bool sending;

  /// The last message went through; cleared when the student writes again.
  final bool sent;

  /// Send was tapped with a message too short: show why.
  final bool showErrors;
  final String? failure;

  bool get valid => message.trim().length >= minFeedbackLength;

  String? get messageError =>
      showErrors && !valid ? HelpController.messageShort : null;

  HelpState copyWith({
    FeedbackTopic? topic,
    String? message,
    bool? sending,
    bool? sent,
    bool? showErrors,
    String? Function()? failure,
  }) => HelpState(
    topic: topic ?? this.topic,
    message: message ?? this.message,
    sending: sending ?? this.sending,
    sent: sent ?? this.sent,
    showErrors: showErrors ?? this.showErrors,
    failure: failure == null ? this.failure : failure(),
  );
}

class HelpController extends Notifier<HelpState> {
  static const messageShort =
      'Tell us a bit more (at least $minFeedbackLength characters)';
  static const sendFailed = "Your message didn't send. Try again.";

  @override
  HelpState build() => const HelpState();

  void setTopic(FeedbackTopic topic) =>
      state = state.copyWith(topic: topic, sent: false);

  void setMessage(String message) =>
      state = state.copyWith(message: message, sent: false);

  /// Sends the message; true when it went through (the screen then clears
  /// its field). A short message only shows its error.
  Future<bool> send() async {
    final current = state;
    if (current.sending) return false;
    if (!current.valid) {
      state = current.copyWith(showErrors: true);
      return false;
    }
    state = current.copyWith(sending: true, failure: () => null);
    try {
      await ref
          .read(profileRepositoryProvider)
          .sendFeedback(topic: current.topic, message: current.message);
    } on Object {
      if (ref.mounted) {
        state = current.copyWith(failure: () => sendFailed);
      }
      return false;
    }
    if (!ref.mounted) return false;
    state = HelpState(topic: current.topic, sent: true);
    return true;
  }

  void dismissFailure() => state = state.copyWith(failure: () => null);
}

final helpProvider = NotifierProvider.autoDispose<HelpController, HelpState>(
  HelpController.new,
);
