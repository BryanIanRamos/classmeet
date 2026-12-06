import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/assets/app_icons.dart';
import '../../../../core/router/routes.dart';
import '../../../../core/widgets/display/app_info_row.dart';
import '../../../../core/widgets/display/app_status_card.dart';
import '../../../../core/widgets/layout/status_scaffold.dart';
import '../../../../data/providers.dart';
import '../../application/session_controller.dart';

/// Where the school sign-in is (AH1–AH3).
enum SchoolSignInPhase {
  /// AH1: "Continue with Carsu", before leaving for the school's site.
  intro,

  /// AH2: the school confirmed the account.
  connected,

  /// AH3: the school sent no confirmation.
  interrupted,
}

/// School sign-in (AH1–AH3, replaces GAP-03's ComingSoon), from "Continue
/// with Carsu" on 95 and 3.1: one page whose state follows the sign-in.
///
/// - AH1 (Sage card, profile glyph): "Continue to Carsu" signs in with the
///   school (a fake until 11.5); "Use email instead" opens Log in (AP1).
/// - AH2 (Sprout card, check glyph): "Set up my profile" starts onboarding
///   (96) with the session on its first step, as after sign up.
/// - AH3 (Talon card, warning glyph): "Try again" returns to AH1, "Use email
///   instead" opens Log in.
///
/// Back on AH2 and AH3 returns to AH1 (their prototype links); on AH1 it
/// leaves. While the school answers, both buttons wait.
class SchoolSignInScreen extends ConsumerStatefulWidget {
  const SchoolSignInScreen({
    super.key,
    this.initialPhase = SchoolSignInPhase.intro,
  });

  /// Renders and the dev catalog open AH2 or AH3 directly.
  final SchoolSignInPhase initialPhase;

  static const title = 'School sign-in';
  static const schoolName = 'Caraga State University';

  static const introEyebrow = 'CARAGA STATE UNIVERSITY';
  static const introTitle = 'Continue with Carsu';
  static const introBody =
      'You’ll sign in on your school’s site, then return to '
      'ClassMeet.';
  static const accountTitle = 'School account';
  static const accountCaption = 'Use the email and password provided by CSU.';
  static const continueLabel = 'Continue to Carsu';
  static const emailLabel = 'Use email instead';

  static const connectedEyebrow = 'ACCOUNT CONNECTED';
  static const connectedTitle = 'Welcome back';
  static const connectedBody =
      'Your school account is connected. Set up your study profile to '
      'continue.';
  static const verifiedCaption = 'School account verified';
  static const setUpLabel = 'Set up my profile';

  static const interruptedEyebrow = 'SIGN-IN INTERRUPTED';
  static const interruptedTitle = 'Connection interrupted';
  static const interruptedBody =
      'ClassMeet didn’t receive a sign-in confirmation from your school.';
  static const tryTitle = 'What to try';
  static const tryCaption = 'Sign in again or use your email to continue.';
  static const tryAgainLabel = 'Try again';

  @override
  ConsumerState<SchoolSignInScreen> createState() => _SchoolSignInScreenState();
}

class _SchoolSignInScreenState extends ConsumerState<SchoolSignInScreen> {
  late var _phase = widget.initialPhase;
  bool _busy = false;

  Future<void> _signIn() async {
    setState(() => _busy = true);
    var connected = true;
    try {
      await ref.read(authRepositoryProvider).signInWithSchool();
    } on Exception {
      connected = false;
    }
    if (!mounted) return;
    setState(() {
      _busy = false;
      _phase = connected
          ? SchoolSignInPhase.connected
          : SchoolSignInPhase.interrupted;
    });
  }

  void _setUpProfile() {
    ref.read(sessionProvider.notifier).signedUp();
    // `go`: step 96 starts the flow, with no way back here.
    context.go(Routes.onboardingAcademic);
  }

  void _useEmail() => context.push(Routes.login);

  void _back() {
    if (_phase != SchoolSignInPhase.intro) {
      setState(() => _phase = SchoolSignInPhase.intro);
    } else if (context.canPop()) {
      context.pop();
    } else {
      context.go(Routes.welcome);
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: _phase == SchoolSignInPhase.intro,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _back();
      },
      child: switch (_phase) {
        SchoolSignInPhase.intro => StatusScaffold(
          title: SchoolSignInScreen.title,
          onBack: _back,
          card: const AppStatusCard(
            eyebrow: SchoolSignInScreen.introEyebrow,
            title: SchoolSignInScreen.introTitle,
            body: SchoolSignInScreen.introBody,
            icon: AppIcons.circleUser,
          ),
          primaryLabel: SchoolSignInScreen.continueLabel,
          onPrimary: _busy ? null : _signIn,
          secondaryLabel: SchoolSignInScreen.emailLabel,
          onSecondary: _busy ? null : _useEmail,
          children: const [
            AppInfoRow(
              title: SchoolSignInScreen.accountTitle,
              caption: SchoolSignInScreen.accountCaption,
            ),
          ],
        ),
        SchoolSignInPhase.connected => StatusScaffold(
          title: SchoolSignInScreen.title,
          onBack: _back,
          card: const AppStatusCard(
            eyebrow: SchoolSignInScreen.connectedEyebrow,
            title: SchoolSignInScreen.connectedTitle,
            body: SchoolSignInScreen.connectedBody,
            icon: AppIcons.circleCheck,
            tone: AppStatusTone.sprout,
          ),
          primaryLabel: SchoolSignInScreen.setUpLabel,
          onPrimary: _setUpProfile,
          children: const [
            AppInfoRow(
              title: SchoolSignInScreen.schoolName,
              caption: SchoolSignInScreen.verifiedCaption,
            ),
          ],
        ),
        SchoolSignInPhase.interrupted => StatusScaffold(
          title: SchoolSignInScreen.title,
          onBack: _back,
          card: const AppStatusCard(
            eyebrow: SchoolSignInScreen.interruptedEyebrow,
            title: SchoolSignInScreen.interruptedTitle,
            body: SchoolSignInScreen.interruptedBody,
            icon: AppIcons.triangleAlert,
            tone: AppStatusTone.talon,
          ),
          primaryLabel: SchoolSignInScreen.tryAgainLabel,
          onPrimary: () => setState(() => _phase = SchoolSignInPhase.intro),
          secondaryLabel: SchoolSignInScreen.emailLabel,
          onSecondary: _useEmail,
          children: const [
            AppInfoRow(
              title: SchoolSignInScreen.tryTitle,
              caption: SchoolSignInScreen.tryCaption,
            ),
          ],
        ),
      },
    );
  }
}
