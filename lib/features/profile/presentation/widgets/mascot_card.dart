import 'package:flutter/material.dart';

import '../../../../core/assets/app_icons.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radii.dart';
import '../../../../core/theme/app_semantic_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/buttons/app_button.dart';
import '../../../../core/widgets/display/app_badge.dart';
import '../../../../data/models/mascot.dart';
import 'owl_copy.dart';
import 'owl_view.dart';

/// Someone's owl mascot on a profile (D-44): the owl in its look, beside
/// [title], the motto, the study vibes they picked, their favourite subject
/// and the traits the app gives. Someone who said nothing gets [emptyLine].
///
/// With [onCustomize] (the student's own profile) a "Customize" button
/// opens the editor.
class MascotCard extends StatelessWidget {
  const MascotCard({
    super.key,
    required this.mascot,
    required this.title,
    this.onCustomize,
  });

  final Mascot mascot;
  final String title;
  final VoidCallback? onCustomize;

  static const customizeLabel = 'Customize';
  static const emptyLine = 'No study vibe shared yet.';
  static const owlSize = 112.0;

  /// "Favourite: Data Structures".
  static String subjectOf(String subject) => 'Favourite: $subject';

  /// The motto in quotes.
  static String mottoOf(String motto) => '“$motto”';

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final m = mascot;
    final subject = m.favouriteSubject;
    return Container(
      padding: const EdgeInsets.all(AppSpacing.sm),
      decoration: BoxDecoration(
        color: AppColors.sage50,
        borderRadius: BorderRadius.circular(AppRadii.md),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          OwlView(look: m.look, size: owlSize, semanticLabel: title),
          const SizedBox(width: AppSpacing.xs),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Semantics(
                  header: true,
                  child: Text(
                    title,
                    style: AppTypography.s2.copyWith(color: colors.textPrimary),
                  ),
                ),
                if (m.motto.isNotEmpty) ...[
                  const SizedBox(height: AppSpacing.xxs),
                  Text(
                    mottoOf(m.motto),
                    style: AppTypography.b3.copyWith(
                      color: colors.textPrimary,
                      fontStyle: FontStyle.italic,
                    ),
                  ),
                ],
                if (m.vibes.isNotEmpty || m.traits.isNotEmpty) ...[
                  const SizedBox(height: AppSpacing.xs),
                  Wrap(
                    spacing: AppSpacing.xxs,
                    runSpacing: AppSpacing.xxs,
                    children: [
                      for (final vibe in m.vibes)
                        AppBadge(label: OwlCopy.vibeOf(vibe)),
                      for (final trait in m.traits)
                        AppBadge(
                          label: OwlCopy.traitOf(trait),
                          tone: AppBadgeTone.success,
                          leadingIcon: AppIcons.sparkles,
                        ),
                    ],
                  ),
                ],
                if (subject != null) ...[
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    subjectOf(subject),
                    style: AppTypography.c1.copyWith(
                      color: colors.textSecondary,
                    ),
                  ),
                ],
                if (m.saysNothing) ...[
                  const SizedBox(height: AppSpacing.xxs),
                  Text(
                    emptyLine,
                    style: AppTypography.c1.copyWith(
                      color: colors.textSecondary,
                    ),
                  ),
                ],
                if (onCustomize != null) ...[
                  const SizedBox(height: AppSpacing.xs),
                  AppButton(
                    label: customizeLabel,
                    size: AppButtonSize.small,
                    style: AppButtonStyle.outline,
                    leadingIcon: AppIcons.palette,
                    onPressed: onCustomize,
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
