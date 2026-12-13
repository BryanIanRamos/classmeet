import 'dart:async';

import 'package:classmeet/core/clock.dart';
import 'package:classmeet/data/fakes/fake_config.dart';
import 'package:classmeet/data/fakes/samples/people_samples.dart';
import 'package:classmeet/data/providers.dart';
import 'package:classmeet/features/friends/presentation/screens/follow_list_screen.dart';
import 'package:classmeet/features/friends/presentation/screens/person_profile_screen.dart';
import 'package:classmeet/features/friends/presentation/screens/shared_link_screen.dart';
import 'package:classmeet/features/friends/presentation/widgets/share_sheet.dart';
import 'package:classmeet/features/profile/presentation/screens/profile_screen.dart';
import 'package:classmeet/features/study/presentation/screens/reader_screen.dart';
import 'package:flutter/material.dart';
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
