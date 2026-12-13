import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/router/routes.dart';
import '../../../../core/theme/app_semantic_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../data/models/people.dart';
import '../../application/people_providers.dart';
import 'follow_button.dart';
import 'person_row.dart';

/// A person with Follow at the end (D-35): the follow lists' rows and the
/// owner card's content. The person part ([PersonRow]: picture, name,
/// "@ara.m · BSCS 3A · CSU") opens their profile, or PP1 for the student,
/// whose row reads "You" in place of Follow.
class PersonFollowRow extends StatelessWidget {
  const PersonFollowRow({
    super.key,
    required this.person,
    this.personKey,
    this.semanticLabel,
  });

  final PersonBrief person;

  /// The key of the tappable person part.
  final Key? personKey;

  /// What a screen reader says for the person part; by default
  /// "Ara Matias, @ara.m · BSCS 3A · CSU. Opens their profile".
  final String? semanticLabel;

  static const youLabel = 'You';

  /// The default screen-reader label of [person]'s part.
  static String semanticLabelOf(PersonBrief person) =>
      '${person.name}, ${personLineOf(person)}. Opens their profile';

  /// The key of [personId]'s person part in a list.
  static Key personKeyOf(String personId) => ValueKey('person-row-$personId');

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Row(
      children: [
        Expanded(
          child: Semantics(
            button: true,
            label: semanticLabel ?? semanticLabelOf(person),
            excludeSemantics: true,
            child: GestureDetector(
              key: personKey ?? personKeyOf(person.id),
              behavior: HitTestBehavior.opaque,
              onTap: () => context.push(
                person.isMe ? Routes.profile : Routes.person(person.id),
              ),
              child: PersonRow(name: person.name, line: personLineOf(person)),
            ),
          ),
        ),
        const SizedBox(width: AppSpacing.sm),
        if (person.isMe)
          Text(
            youLabel,
            style: AppTypography.b3Bold.copyWith(color: colors.textSecondary),
          )
        else
          FollowButton(person: person),
      ],
    );
  }
}
