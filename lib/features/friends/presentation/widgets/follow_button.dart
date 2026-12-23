import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/assets/app_icons.dart';
import '../../../../core/widgets/buttons/app_button.dart';
import '../../../../data/models/people.dart';
import '../../application/people_providers.dart';

/// Follow / Following for [person] (D-35): a filled "Follow" with the
/// user-plus glyph, or an outline "Following" with a check once the student
/// follows them. A tap toggles at once (no confirm) and saves; a failed save
/// flips it back ([followingProvider]). Off until the student's follows
/// load. Never shown for the student themselves.
class FollowButton extends ConsumerWidget {
  const FollowButton({
    super.key,
    required this.person,
    this.size = AppButtonSize.small,
    this.expand = false,
  });

  final PersonBrief person;
  final AppButtonSize size;
  final bool expand;

  static const followLabel = 'Follow';
  static const followingLabel = 'Following';

  /// The key of [personId]'s button.
  static Key keyOf(String personId) => ValueKey('follow-$personId');

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ids = ref.watch(followingProvider).value;
    final following = ids?.contains(person.id) ?? false;
    return AppButton(
      key: keyOf(person.id),
      label: following ? followingLabel : followLabel,
      size: size,
      expand: expand,
      style: following ? AppButtonStyle.outline : AppButtonStyle.filled,
      leadingIcon: following ? AppIcons.check : AppIcons.userPlus,
      onPressed: ids == null
          ? null
          : () => ref
                .read(followingProvider.notifier)
                .setFollowing(person, follow: !following),
    );
  }
}
