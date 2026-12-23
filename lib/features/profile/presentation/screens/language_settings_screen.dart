import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/feedback/app_alert.dart';
import '../../../../core/widgets/selection/selectable_card.dart';
import '../../../../data/models/onboarding_prefs.dart';
import '../../application/study_prefs_controller.dart';
import '../widgets/settings_page.dart';

/// Settings → Language (GAP-74, `/profile/settings/language`, no frame):
/// the language of explanations, summaries and the tutor, as in the
/// onboarding (99). A choice saves at once; a failed save puts the old one
/// back with an alert.
class LanguageSettingsScreen extends ConsumerWidget {
  const LanguageSettingsScreen({super.key});

  static const title = 'Language';
  static const groupTitle = 'Explanations';
  static const groupLine =
      'Explanations, summaries and the tutor use this language. '
      "The app's menus stay in English.";

  /// What each choice reads like.
  static String exampleOf(LearningLanguage language) => switch (language) {
    LearningLanguage.english => 'A variable stores a value.',
    LearningLanguage.tagalog => 'Ang variable ay nag-iimbak ng halaga.',
    LearningLanguage.taglish => 'Ang variable ay nag-store ng value.',
  };

  static Key optionKeyOf(LearningLanguage language) =>
      ValueKey('language-$language');

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final editor = ref.read(studyPrefsProvider.notifier);
    return SettingsPage<StudyPrefsState>(
      title: title,
      view: ref.watch(studyPrefsProvider),
      onRetry: () => ref.invalidate(studyPrefsProvider),
      content: (state) {
        final chosen = state.prefs.language ?? LearningLanguage.english;
        final failure = state.failure;
        return [
          const SettingsGroupTitle(title: groupTitle, line: groupLine),
          for (final language in LearningLanguage.values) ...[
            SelectableCard(
              key: optionKeyOf(language),
              title: language.label,
              description: exampleOf(language),
              selected: language == chosen,
              indicator: SelectableCardIndicator.radio,
              onTap: () => editor.setLanguage(language),
            ),
            const SizedBox(height: AppSpacing.xs),
          ],
          if (failure != null) ...[
            const SizedBox(height: AppSpacing.xs),
            AppAlert(
              title: failure,
              tone: AppAlertTone.error,
              onClose: editor.dismissFailure,
            ),
          ],
        ];
      },
    );
  }
}
