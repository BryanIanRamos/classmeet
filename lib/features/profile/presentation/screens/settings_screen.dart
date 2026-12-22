import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/assets/app_icons.dart';
import '../../../../core/router/routes.dart';
import '../../../../core/theme/app_semantic_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/feedback/app_loader.dart';
import '../../../../core/widgets/feedback/error_state.dart';
import '../../../../core/widgets/navigation/app_navbar_top.dart';
import '../../../../data/device/study_reminders.dart';
import '../../../../data/models/onboarding_prefs.dart';
import '../../../../data/providers.dart';
import '../../../auth/application/session_controller.dart';
import '../../../planner/presentation/widgets/plan_row.dart';
import '../../../study/presentation/widgets/materials_format.dart';
import '../../application/profile_providers.dart';

/// The rows of the settings page (PP4), in order. [slug] names the page a
/// row opens under `/profile/settings/`; downloads and log out have none.
enum SettingsLink {
  account('Account', AppIcons.circleUser, null),
  language('Language', AppIcons.languages, 'language'),
  notifications('Notifications', AppIcons.bell, 'notifications'),
  downloads('Downloads and storage', AppIcons.fileDown, null),
  accessibility('Accessibility', AppIcons.accessibility, 'accessibility'),
  privacy('Privacy and data', AppIcons.shieldCheck, 'privacy'),
  help('Help and feedback', AppIcons.info, 'help'),
  logOut('Log out', AppIcons.logOut, null);

  const SettingsLink(this.title, this.icon, this.slug);

  final String title;
  final IconData icon;
  final String? slug;

  /// The title of the placeholder page for [slug] (GAP-74), "Settings" for a
  /// slug no row has.
  static String titleOf(String slug) {
    for (final link in values) {
      if (link.slug == slug) return link.title;
    }
    return SettingsScreen.title;
  }
}

/// Settings (v2 PP4, `/profile/settings`), from the gear on Profile.
///
/// Eight rows in the planner's list style ([PlanRow]): Account, Language
/// ("Explanations in Taglish", from the onboarding choice), Notifications
/// ("Reminders at 7 PM", from the study routine), Downloads and storage
/// ("120 MB used · Wi-Fi only", opens Downloads), Accessibility, Privacy and
/// data, Help and feedback, and Log out ("Signed in as …"), which signs the
/// student out at once. Account opens Edit profile; the other rows open
/// placeholder pages (GAP-74).
///
/// Loading shows an [AppLoader]; a failed load shows an [ErrorState] whose
/// retry loads again. Back pops, or goes to Profile on a deep link.
class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  static const title = 'Settings';

  /// Fixed subtitles (PP4).
  static const accountLine = 'Name, school, program, year level';

  /// PP4 names dark mode and a dyslexia-friendly font too; the app has
  /// neither yet (INC-128).
  static const accessibilityLine = 'Text size, motion and bold text';
  static const privacyLine = 'Download or delete my data (RA 10173)';
  static const helpLine = 'Report a wrong answer';

  /// "Explanations in Taglish"; English until the student picks one (99).
  static String languageLineOf(LearningLanguage? language) =>
      'Explanations in ${(language ?? LearningLanguage.english).label}';

  /// "Reminders at 7 PM" for the evening routine, "Reminders off" when the
  /// student chose no reminder time or turned the reminders off.
  static String remindersLineOf(OnboardingPrefs prefs) {
    final time = prefs.reminderTime;
    if (time == null || !prefs.studyReminders) return 'Reminders off';
    return 'Reminders at ${hourOf(time)}';
  }

  /// "7 PM": when the reminders of [time] go off.
  static String hourOf(ReminderTime time) {
    final hour = ReminderPlan.of(StudyFrequency.everyDay, time).hour;
    final shown = hour % 12 == 0 ? 12 : hour % 12;
    return '$shown ${hour < 12 ? 'AM' : 'PM'}';
  }

  /// "120 MB used · Wi-Fi only" (or "· Any network").
  static String storageLineOf(int usedBytes, {required bool wifiOnly}) =>
      '${sizeLabel(usedBytes)} used · ${wifiOnly ? 'Wi-Fi only' : 'Any network'}';

  /// "Signed in as bryan@email.com".
  static String signedInOf(String email) => 'Signed in as $email';

  void _back(BuildContext context) {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(Routes.profile);
    }
  }

  Future<void> _logOut(WidgetRef ref) async {
    // Read both before the await: the screen may be gone once the session
    // changes and the router moves away.
    final auth = ref.read(authRepositoryProvider);
    final session = ref.read(sessionProvider.notifier);
    await auth.logOut();
    session.signOut();
  }

  void _open(BuildContext context, WidgetRef ref, SettingsLink link) {
    switch (link) {
      case SettingsLink.account:
        context.push(Routes.editProfile);
      case SettingsLink.downloads:
        context.push(Routes.downloads);
      case SettingsLink.logOut:
        _logOut(ref);
      default:
        context.push(Routes.settingsPage(link.slug!));
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final view = ref.watch(settingsPageProvider);
    final page = view.value;

    final Widget body;
    if (page != null) {
      String lineOf(SettingsLink link) => switch (link) {
        SettingsLink.account => accountLine,
        SettingsLink.language => languageLineOf(page.prefs.language),
        SettingsLink.notifications => remindersLineOf(page.prefs),
        SettingsLink.downloads => storageLineOf(
          page.storage.usedBytes,
          wifiOnly: page.downloads.wifiOnly,
        ),
        SettingsLink.accessibility => accessibilityLine,
        SettingsLink.privacy => privacyLine,
        SettingsLink.help => helpLine,
        SettingsLink.logOut => signedInOf(page.user.email),
      };
      body = ListView.separated(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.lg,
          vertical: AppSpacing.md,
        ),
        itemCount: SettingsLink.values.length,
        separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.xxs),
        itemBuilder: (context, i) {
          final link = SettingsLink.values[i];
          return PlanRow(
            icon: link.icon,
            title: link.title,
            subtitle: lineOf(link),
            onTap: () => _open(context, ref, link),
          );
        },
      );
    } else if (view.hasError && !view.isLoading) {
      body = Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: ErrorState(
            onRetry: () => ref.invalidate(settingsPageProvider),
          ),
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
          children: [
            AppNavbarTop(title: title, onBack: () => _back(context)),
            Expanded(child: body),
          ],
        ),
      ),
    );
  }
}
