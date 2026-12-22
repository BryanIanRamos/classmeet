import 'dart:async';

import 'package:classmeet/core/clock.dart';
import 'package:classmeet/data/fakes/fake_config.dart';
import 'package:classmeet/data/fakes/samples/people_samples.dart';
import 'package:classmeet/data/fakes/samples/profile_samples.dart';
import 'package:classmeet/data/providers.dart';
import 'package:classmeet/features/friends/application/work_feedback_providers.dart';
import 'package:classmeet/features/friends/presentation/screens/follow_list_screen.dart';
import 'package:classmeet/features/friends/presentation/screens/person_profile_screen.dart';
import 'package:classmeet/features/friends/presentation/screens/shared_link_screen.dart';
import 'package:classmeet/features/friends/presentation/widgets/share_sheet.dart';
import 'package:classmeet/features/profile/presentation/screens/profile_screen.dart';
import 'package:classmeet/features/study/presentation/screens/reader_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'render_harness.dart';

/// Share reviewers and follow creators (Phase 28, D-35; no Figma frames):
/// reviewer links with the owner card, the share sheet over the reader,
/// person profiles, the follow lists, the reader's credit and PP1's counts.
void main() {
  final thursday = DateTime(2026, 11, 26, 9, 41);
  final overrides = [
    fakeConfigProvider.overrideWithValue(FakeConfig.instant),
    clockProvider.overrideWithValue(() => thursday),
  ];
  for (final (name, page) in <(String, Widget)>[
    ('people/01_reviewer_link_by_ara', const SharedLinkScreen(code: 'R7DA')),
    ('people/02_own_reviewer_link', const SharedLinkScreen(code: 'R4DS')),
    (
      'people/04_person_ara_matias',
      const PersonProfileScreen(personId: araMatiasId),
    ),
    (
      'people/05_person_follows_you',
      const PersonProfileScreen(personId: 'ara-dela-cruz'),
    ),
    (
      'people/06_person_teacher',
      const PersonProfileScreen(personId: rheaSantosId),
    ),
    (
      'people/07_followers',
      const FollowListScreen(personId: araMatiasId, list: FollowList.followers),
    ),
    (
      'people/08_following',
      const FollowListScreen(personId: araMatiasId, list: FollowList.following),
    ),
    (
      'people/09_reader_credit',
      const ReaderScreen(materialId: 'data-structures-algorithms'),
    ),
    ('people/10_profile_counts', const ProfileScreen()),
  ]) {
    testWidgets(name, (tester) async {
      await renderScreen(tester, name, page, overrides: overrides);
    });
  }

  // Likes and comments (D-43), whole pages.
  for (final (name, page) in <(String, Widget)>[
    ('people/11_link_comments_on_mine', const SharedLinkScreen(code: '7HX2')),
    ('people/12_link_comments_by_others', const SharedLinkScreen(code: 'R7DA')),
    ('people/13_friend_deck_link', const SharedLinkScreen(code: 'F3OS')),
    (
      'people/14_my_public_profile',
      PersonProfileScreen(personId: sampleUser.id),
    ),
  ]) {
    testWidgets(name, (tester) async {
      await renderScreen(
        tester,
        name,
        page,
        overrides: overrides,
        fullPage: true,
      );
    });
  }

  testWidgets('15 replying', (tester) async {
    await renderScreen(
      tester,
      'people/15_replying',
      const SharedLinkScreen(code: 'R7DA'),
      overrides: overrides,
      fullPage: true,
      prepare: (tester) async {
        // The full page is taller than the window, so no tap: answer Kim's
        // comment through the page's controller.
        final container = ProviderScope.containerOf(
          tester.element(find.byType(SharedLinkScreen)),
        );
        final comments = container.read(workCommentsProvider('R7DA')).value!;
        container
            .read(workFeedbackControllerProvider('R7DA').notifier)
            .replyTo(comments.firstWhere((c) => c.id == 'wc-8'));
        await tester.pumpAndSettle();
      },
    );
  });

  testWidgets('03 share reviewer', (tester) async {
    await renderScreen(
      tester,
      'people/03_share_reviewer',
      const ReaderScreen(materialId: 'data-structure-reviewer'),
      overrides: overrides,
      prepare: (tester) async {
        unawaited(
          showShareSheet(
            tester.element(find.byType(ReaderScreen)),
            'data-structure-reviewer',
          ),
        );
        await tester.pumpAndSettle();
      },
    );
  });
}
