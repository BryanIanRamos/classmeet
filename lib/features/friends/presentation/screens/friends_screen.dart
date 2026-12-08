import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/assets/app_icons.dart';
import '../../../../core/router/routes.dart';
import '../../../../core/theme/app_semantic_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/feedback/empty_state.dart';
import '../../../../core/widgets/navigation/app_navbar_item.dart';
import '../../../../core/widgets/selection/app_chip.dart';
import '../widgets/friends_tab.dart';
import '../widgets/shared_tab.dart';

/// Friends, the fourth tab (v2 CF8, CF10, CF11; GAP-06 closed): the
/// "Friends" heading with an add-friend action (→ CF9; the frame's action
/// slot is empty, INC-95), the Friends / Groups / Shared with me chips and
/// the chosen list.
///
/// The URL names the list, as on Study: `/friends` is friends
/// ([FriendsTab], CF8), `?tab=groups` the groups (CF11) and `?tab=shared`
/// what was shared ([SharedTab], CF10). A chip moves to its URL with `go`.
///
/// Lo-fi kit → tokens (INC-95): heading H5 (drawn 26/700), chips
/// `AppChip.choice` outline 8 apart, content padded 20 and 12 apart.
class FriendsScreen extends StatelessWidget {
  const FriendsScreen({super.key, this.tab});

  /// The `tab` query parameter.
  final String? tab;

  static const title = 'Friends';
  static const addFriendLabel = 'Add friend';
  static const friendsTab = 'friends';
  static const groupsTab = 'groups';
  static const sharedTab = 'shared';

  /// The chips, by `tab` value.
  static const tabs = {
    friendsTab: 'Friends',
    groupsTab: 'Groups',
    sharedTab: 'Shared with me',
  };

  /// The key of a chip.
  static Key tabKeyOf(String tab) => ValueKey('friends-tab-$tab');

  /// [tab] when it names a list, else friends.
  static String tabOf(String? tab) => tabs.containsKey(tab) ? tab! : friendsTab;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final current = tabOf(tab);
    return Material(
      color: colors.surfaceWhite,
      child: SafeArea(
        bottom: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.lg,
                AppSpacing.md,
                AppSpacing.lg,
                AppSpacing.sm,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Semantics(
                          header: true,
                          child: Text(
                            title,
                            style: AppTypography.h5.copyWith(
                              color: colors.textPrimary,
                            ),
                          ),
                        ),
                      ),
                      AppNavbarItem.icon(
                        icon: AppIcons.userPlus,
                        semanticLabel: addFriendLabel,
                        onTap: () => context.push(Routes.addFriend),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Wrap(
                    spacing: AppSpacing.xs,
                    runSpacing: AppSpacing.xs,
                    children: [
                      for (final MapEntry(key: value, value: label)
                          in tabs.entries)
                        AppChip.choice(
                          key: tabKeyOf(value),
                          label: label,
                          selected: current == value,
                          onSelected: (_) => context.go(
                            value == friendsTab
                                ? Routes.friends
                                : Routes.friendsTab(value),
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            ),
            Expanded(
              child: switch (current) {
                groupsTab => const _Soon(title: 'Groups'),
                sharedTab => const SharedTab(),
                _ => const FriendsTab(),
              },
            ),
          ],
        ),
      ),
    );
  }
}

/// A list built in a later step.
class _Soon extends StatelessWidget {
  const _Soon({required this.title});

  final String title;

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    padding: const EdgeInsets.all(AppSpacing.lg),
    child: EmptyState(title: title, message: 'Coming soon.'),
  );
}
