import 'package:flutter/material.dart';

import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/display/app_card.dart';
import '../../../../data/models/people.dart';
import '../../application/people_providers.dart';
import 'person_follow_row.dart';

/// Credits the owner of a shared reviewer or quiz (D-35): a card with their
/// picture, name and "@ara.m · BSCS 3A · CSU", and Follow at the end
/// ([PersonFollowRow]). The person opens their profile (the student's own
/// opens PP1, with "You" in place of Follow).
class OwnerCard extends StatelessWidget {
  const OwnerCard({super.key, required this.owner});

  final PersonBrief owner;

  static const youLabel = PersonFollowRow.youLabel;

  /// The key of the tappable person part.
  static const personKey = ValueKey('owner-card-person');

  /// What a screen reader says for the person part.
  static String semanticLabelOf(PersonBrief owner) =>
      'Made by ${owner.name}, ${personLineOf(owner)}. Opens their profile';

  @override
  Widget build(BuildContext context) => AppCard(
    padding: const EdgeInsets.all(AppSpacing.sm),
    child: PersonFollowRow(
      person: owner,
      personKey: personKey,
      semanticLabel: semanticLabelOf(owner),
    ),
  );
}
