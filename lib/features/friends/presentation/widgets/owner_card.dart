import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/router/routes.dart';
import '../../../../core/theme/app_semantic_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/display/app_card.dart';
import '../../../../data/models/people.dart';
import '../../application/people_providers.dart';
import 'follow_button.dart';
import 'person_row.dart';

/// Credits the owner of a shared reviewer or quiz (D-35): a card with their
/// picture, name and "@ara.m · BSCS 3A · CSU", and Follow at the end. The
/// person opens their profile (the student's own opens PP1, with "You" in
/// place of Follow).
class OwnerCard extends StatelessWidget {
  const OwnerCard({super.key, required this.owner});

  final PersonBrief owner;

  static const youLabel = 'You';

  /// The key of the tappable person part.
  static const personKey = ValueKey('owner-card-person');

  /// What a screen reader says for the person part.
  static String semanticLabelOf(PersonBrief owner) =>
      'Made by ${owner.name}, ${personLineOf(owner)}. Opens their profile';

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return AppCard(
      padding: const EdgeInsets.all(AppSpacing.sm),
      child: Row(
        children: [
          Expanded(
            child: Semantics(
              button: true,
              label: semanticLabelOf(owner),
              excludeSemantics: true,
              child: GestureDetector(
                key: personKey,
                behavior: HitTestBehavior.opaque,
                onTap: () => context.push(
                  owner.isMe ? Routes.profile : Routes.person(owner.id),
                ),
                child: PersonRow(name: owner.name, line: personLineOf(owner)),
              ),
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          if (owner.isMe)
            Text(
              youLabel,
              style: AppTypography.b3Bold.copyWith(color: colors.textSecondary),
            )
          else
            FollowButton(person: owner),
        ],
      ),
    );
  }
}
