import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/router/routes.dart';
import '../../../../core/theme/app_semantic_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/feedback/app_loader.dart';
import '../../../../core/widgets/feedback/empty_state.dart';
import '../../../../core/widgets/feedback/error_state.dart';
import '../../../../core/widgets/navigation/app_navbar_top.dart';
import '../../../../core/widgets/navigation/app_tabs.dart';
import '../../../../data/models/people.dart';
import '../../application/people_providers.dart';
import '../widgets/follow_failed_alert.dart';
import '../widgets/person_follow_row.dart';

/// Which list [FollowListScreen] shows; the last segment of its route.
enum FollowList {
  followers('Followers', 'No followers yet'),
  following('Following', 'Not following anyone yet');

  const FollowList(this.label, this.emptyTitle);

  /// The tab: "Followers".
  final String label;

  /// What an empty list says.
  final String emptyTitle;
}

/// Who follows someone and whom they follow (D-35,
/// `/friends/person/:id/followers|following`; no Figma frame), from the
/// counts on their profile or on PP1.
///
/// The bar shows their name; Followers / Following tabs (with the counts)
/// switch the list in place. Each row ([PersonFollowRow]) opens that
/// person's profile and has Follow, so the student can follow whom others
/// follow; the student's own row reads "You" and opens PP1. A follow that
/// fails shows a [FollowFailedAlert] above the list. Empty, loading and
/// failed lists show an [EmptyState], an [AppLoader] and an [ErrorState]
/// with retry. Back pops, or goes to the person's profile on a deep link.
class FollowListScreen extends ConsumerStatefulWidget {
  const FollowListScreen({
    super.key,
    required this.personId,
    required this.list,
  });

  final String personId;
  final FollowList list;

  @override
  ConsumerState<FollowListScreen> createState() => _FollowListScreenState();
}

class _FollowListScreenState extends ConsumerState<FollowListScreen> {
  late FollowList _list = widget.list;

  FutureProvider<List<PersonBrief>> get _provider => switch (_list) {
    FollowList.followers => followersProvider(widget.personId),
    FollowList.following => followingListProvider(widget.personId),
  };

  @override
  Widget build(BuildContext context) {
    final profile = ref.watch(personProvider(widget.personId)).value;
    final view = ref.watch(_provider);
    final failed = ref.watch(followFailureProvider) != null;

    final Widget body;
    if (view.value case final people?) {
      body = people.isEmpty
          ? Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(AppSpacing.lg),
                child: EmptyState(title: _list.emptyTitle),
              ),
            )
          : ListView.separated(
              padding: const EdgeInsets.all(AppSpacing.lg),
              itemCount: people.length,
              separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.md),
              itemBuilder: (_, i) => PersonFollowRow(person: people[i]),
            );
    } else if (view.hasError && !view.isLoading) {
      body = Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: ErrorState(onRetry: () => ref.invalidate(_provider)),
        ),
      );
    } else {
      body = const Center(child: AppLoader());
    }

    return Scaffold(
      backgroundColor: context.colors.surfaceWhite,
      body: SafeArea(
        bottom: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AppNavbarTop(
              title: profile?.person.name,
              onBack: () {
                if (context.canPop()) {
                  context.pop();
                } else {
                  context.go(Routes.person(widget.personId));
                }
              },
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
              child: AppTabs(
                tabs: [
                  for (final list in FollowList.values)
                    AppTabItem(
                      label: list.label,
                      count: switch (list) {
                        FollowList.followers => profile?.followers,
                        FollowList.following => profile?.following,
                      },
                    ),
                ],
                selectedIndex: _list.index,
                onChanged: (i) => setState(() => _list = FollowList.values[i]),
              ),
            ),
            if (failed)
              const FollowFailedAlert(
                padding: EdgeInsets.fromLTRB(
                  AppSpacing.lg,
                  AppSpacing.md,
                  AppSpacing.lg,
                  0,
                ),
              ),
            Expanded(child: body),
          ],
        ),
      ),
    );
  }
}
