import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/router/routes.dart';
import '../../../../core/theme/app_semantic_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/navigation/app_navbar_top.dart';

/// The two legal pages (GAP-04). The text is ClassMeet's plain-language
/// draft until the school's counsel gives the final one (INC-118).
enum LegalDoc {
  terms('Terms of Use', [
    (
      'Who can use ClassMeet',
      'ClassMeet is for students reviewing for their classes and board '
          'exams. You need an account, and you keep your password to '
          'yourself.',
    ),
    (
      'What you post',
      'Reviewers, quizzes, flashcards and comments you make stay yours. '
          'When you share one, the people you share it with can open it, '
          'play it and comment on it. You can make it private again at any '
          'time.',
    ),
    (
      'Be kind and honest',
      "No cheating on graded work, no copying other people's work as your "
          'own, and no rude, hurtful or misleading comments. Reported '
          'comments that break these rules are taken down.',
    ),
    (
      'Talons and Premium',
      'Talons come only with Premium or a purchase, and pay for the AI '
          'tools. Games give study points, not Talons. Talons you bought '
          'are not refunded once spent.',
    ),
    (
      'AI answers',
      'AI explanations, summaries and quizzes can be wrong. Check them '
          'against your reviewer and your teacher, and report a wrong '
          'answer in Help and feedback.',
    ),
    (
      'Changes',
      'If these terms change, the app tells you before the new ones apply.',
    ),
  ]),
  privacy('Privacy Policy', [
    (
      'What we keep',
      'Your name, username, email, school, program and year level; what you '
          'study, your scores and your mistakes; and the settings you choose.',
    ),
    (
      'Why we keep it',
      'To show your progress, plan your reviews, rank you on leaderboards '
          'the way you chose, and send the reminders you asked for.',
    ),
    (
      'Who sees it',
      'Your class sees your name on rankings the way you chose in Privacy '
          'and data. Materials you share are seen by the people you share '
          'them with. We never sell your data.',
    ),
    (
      'On this phone',
      'Settings like text size and reminders are kept on this device only.',
    ),
    (
      'Your rights (RA 10173)',
      'Under the Data Privacy Act you can see, correct, download and delete '
          'your data. Download a copy or delete your account in Settings → '
          'Privacy and data.',
    ),
    (
      'Contact',
      'Questions about your data? Send us a message in Settings → Help and '
          'feedback.',
    ),
  ]);

  const LegalDoc(this.title, this.sections);

  final String title;

  /// Each section's heading and text.
  final List<(String, String)> sections;
}

/// Terms of Use and the Privacy Policy (GAP-04, `/legal/terms` and
/// `/legal/privacy`, no frame), from sign up, the privacy consent step and
/// Settings → Privacy and data.
///
/// The back bar with the [LegalDoc]'s title, then "Last updated" and its
/// sections: an S1 heading over B3 text, 20 apart, 24 at the sides. Back
/// pops, or goes to sign up on a deep link.
class LegalScreen extends StatelessWidget {
  const LegalScreen({super.key, required this.doc});

  final LegalDoc doc;

  static const updated = 'Last updated Dec 22, 2026';

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Scaffold(
      backgroundColor: colors.surfaceWhite,
      body: SafeArea(
        child: Column(
          children: [
            AppNavbarTop(
              title: doc.title,
              onBack: () {
                if (context.canPop()) {
                  context.pop();
                } else {
                  context.go(Routes.signUp);
                }
              },
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.xl,
                  vertical: AppSpacing.md,
                ),
                children: [
                  Text(
                    updated,
                    style: AppTypography.c1.copyWith(
                      color: colors.textSecondary,
                    ),
                  ),
                  for (final (heading, text) in doc.sections) ...[
                    const SizedBox(height: AppSpacing.lg),
                    Semantics(
                      header: true,
                      child: Text(
                        heading,
                        style: AppTypography.s1.copyWith(
                          color: colors.textPrimary,
                        ),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      text,
                      style: AppTypography.b3.copyWith(
                        color: colors.textSecondary,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
