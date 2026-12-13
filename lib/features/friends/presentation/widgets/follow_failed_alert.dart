import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/widgets/feedback/app_alert.dart';
import '../../application/people_providers.dart';

/// The error alert for a follow or unfollow that didn't save ("Couldn't
/// follow Ara Matias"), on the pages that show Follow; nothing otherwise.
/// Closing it clears the failure.
class FollowFailedAlert extends ConsumerWidget {
  const FollowFailedAlert({super.key, this.padding = EdgeInsets.zero});

  /// Around the alert when it shows.
  final EdgeInsetsGeometry padding;

  static const message = 'Check your connection and try again.';

  /// "Couldn't follow Ara Matias", "Couldn't unfollow Ara Matias".
  static String titleOf(FollowFailure failure) =>
      "Couldn't ${failure.follow ? 'follow' : 'unfollow'} ${failure.name}";

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final failure = ref.watch(followFailureProvider);
    if (failure == null) return const SizedBox.shrink();
    return Padding(
      padding: padding,
      child: AppAlert(
        title: titleOf(failure),
        message: message,
        tone: AppAlertTone.error,
        onClose: () => ref.read(followFailureProvider.notifier).clear(),
      ),
    );
  }
}
