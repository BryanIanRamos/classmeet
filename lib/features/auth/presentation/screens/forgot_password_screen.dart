import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/assets/app_icons.dart';
import '../../../../core/router/routes.dart';
import '../../../../core/widgets/feedback/app_alert.dart';
import '../../../../core/widgets/inputs/app_text_field.dart';
import '../../../../data/providers.dart';
import '../../application/auth_validators.dart';
import '../widgets/auth_scaffold.dart';

/// Forgot password: the email step before AP2. No frame shows it (AP1's
/// "Forgot password?" leads straight to AP2, which already knows the
/// email), so it stays provisional (GAP-02): the look of Create account
/// (3.1), one Email field filled with what Log in held, and "Send code".
/// Success opens AP2 in its place; a failure shows an error alert.
class ForgotPasswordScreen extends ConsumerStatefulWidget {
  const ForgotPasswordScreen({super.key, this.initialEmail = ''});

  final String initialEmail;

  static const title = 'Forgot password';
  static const caption =
      'Enter your email and we will send you a 5-digit code to reset your '
      'password.';
  static const sendLabel = 'Send code';
  static const failureTitle = 'Could not send the code';

  @override
  ConsumerState<ForgotPasswordScreen> createState() =>
      _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends ConsumerState<ForgotPasswordScreen> {
  late final _email = TextEditingController(text: widget.initialEmail);
  bool _attempted = false;
  bool _busy = false;
  bool _failed = false;

  @override
  void dispose() {
    _email.dispose();
    super.dispose();
  }

  bool get _filled => _email.text.trim().isNotEmpty;

  Future<void> _submit() async {
    setState(() => _attempted = true);
    if (AuthValidators.email(_email.text) != null) return;
    final email = _email.text.trim();
    setState(() {
      _busy = true;
      _failed = false;
    });
    try {
      await ref.read(authRepositoryProvider).requestPasswordReset(email);
    } on Exception {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _failed = true;
      });
      return;
    }
    if (!mounted) return;
    setState(() => _busy = false);
    context.pushReplacement(Routes.resetCode(email));
  }

  @override
  Widget build(BuildContext context) {
    return AuthScaffold(
      title: ForgotPasswordScreen.title,
      caption: ForgotPasswordScreen.caption,
      onBack: Navigator.canPop(context)
          ? () => Navigator.maybePop(context)
          : null,
      fields: [
        AppTextField(
          controller: _email,
          placeholder: 'Email',
          prefixIcon: AppIcons.mail,
          accentColor: AuthScaffold.fieldAccent,
          errorText: _attempted ? AuthValidators.email(_email.text) : null,
          textInputAction: TextInputAction.done,
          keyboardType: TextInputType.emailAddress,
          onChanged: (_) => setState(() {}),
          onSubmitted: (_) => _filled && !_busy ? _submit() : null,
        ),
      ],
      alert: _failed
          ? const AppAlert(
              title: ForgotPasswordScreen.failureTitle,
              message: 'Something went wrong. Please try again.',
              tone: AppAlertTone.error,
              icon: AppIcons.circleX,
            )
          : null,
      primaryLabel: ForgotPasswordScreen.sendLabel,
      onPrimary: _filled && !_busy ? _submit : null,
      showCarsu: false,
    );
  }
}
