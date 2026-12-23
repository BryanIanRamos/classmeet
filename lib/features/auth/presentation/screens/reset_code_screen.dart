import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/assets/app_icons.dart';
import '../../../../core/router/routes.dart';
import '../../../../core/theme/app_semantic_colors.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/feedback/app_alert.dart';
import '../../../../data/providers.dart';
import '../widgets/auth_scaffold.dart';
import '../widgets/reset_code_field.dart';

/// Password recovery · Email (AP2), in the look of Create account (3.1,
/// INC-44): "Check your email", where the 5-digit code went (the address
/// masked, "bryan***@gmail.com"), the code boxes, "Verify code", and
/// "Haven't got the email yet? Resend email".
///
/// A right code opens AP3 in this page's place; a wrong one says so under
/// the boxes. "Resend email" sends a new code and says so. AP2's button
/// reads "Login" and its prototype links it to AP1 (INC-71); the notices
/// are provisional (GAP-47).
class ResetCodeScreen extends ConsumerStatefulWidget {
  const ResetCodeScreen({super.key, required this.email});

  final String email;

  static const barTitle = 'Password recovery';
  static const title = 'Check your email';
  static const verifyLabel = 'Verify code';
  static const resendText = 'Haven’t got the email yet? ';
  static const resendLabel = 'Resend email';
  static const wrongCode = 'That code is not right. Check the email again.';
  static const verifyFailure = 'Could not check the code';
  static const resentTitle = 'Email sent again';
  static const resendFailure = 'Could not resend the email';

  /// Where the code went, as AP2 words it.
  static String captionOf(String email) =>
      'Check your email at ${maskEmail(email)} and enter the 5-digit code to '
      'reset your password.';

  /// [email] with the end of its name hidden: up to the first five
  /// characters of the name, at most half of it, then "***"
  /// ("bryanramos@gmail.com" → "bryan***@gmail.com").
  static String maskEmail(String email) {
    final at = email.indexOf('@');
    if (at <= 0) return email;
    final name = email.substring(0, at);
    final shown = ((name.length + 1) ~/ 2).clamp(1, 5);
    return '${name.substring(0, shown)}***${email.substring(at)}';
  }

  @override
  ConsumerState<ResetCodeScreen> createState() => _ResetCodeScreenState();
}

enum _Notice { wrongCode, verifyFailed, resent, resendFailed }

class _ResetCodeScreenState extends ConsumerState<ResetCodeScreen> {
  final _code = TextEditingController();
  late final TapGestureRecognizer _resend = TapGestureRecognizer()
    ..onTap = _resendEmail;
  bool _busy = false;
  _Notice? _notice;

  @override
  void dispose() {
    _code.dispose();
    _resend.dispose();
    super.dispose();
  }

  bool get _complete => _code.text.length == ResetCodeField.length;

  Future<void> _verify() async {
    setState(() {
      _busy = true;
      _notice = null;
    });
    final String? token;
    try {
      token = await ref
          .read(authRepositoryProvider)
          .verifyResetCode(email: widget.email, code: _code.text);
    } on Exception {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _notice = _Notice.verifyFailed;
      });
      return;
    }
    if (!mounted) return;
    setState(() {
      _busy = false;
      if (token == null) _notice = _Notice.wrongCode;
    });
    if (token != null) context.pushReplacement(Routes.newPassword(token));
  }

  Future<void> _resendEmail() async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _notice = null;
    });
    var sent = true;
    try {
      await ref.read(authRepositoryProvider).requestPasswordReset(widget.email);
    } on Exception {
      sent = false;
    }
    if (!mounted) return;
    setState(() {
      _busy = false;
      _notice = sent ? _Notice.resent : _Notice.resendFailed;
    });
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return AuthScaffold(
      title: ResetCodeScreen.barTitle,
      heading: ResetCodeScreen.title,
      caption: ResetCodeScreen.captionOf(widget.email),
      onBack: Navigator.canPop(context)
          ? () => Navigator.maybePop(context)
          : null,
      fields: [
        ResetCodeField(
          controller: _code,
          errorText: _notice == _Notice.wrongCode
              ? ResetCodeScreen.wrongCode
              : null,
          onChanged: (_) => setState(() {
            if (_notice == _Notice.wrongCode) _notice = null;
          }),
          onSubmitted: (_) => _complete && !_busy ? _verify() : null,
        ),
      ],
      alert: switch (_notice) {
        _Notice.verifyFailed => const AppAlert(
          title: ResetCodeScreen.verifyFailure,
          message: 'Check your connection and try again.',
          tone: AppAlertTone.error,
          icon: AppIcons.circleX,
        ),
        _Notice.resent => AppAlert(
          title: ResetCodeScreen.resentTitle,
          message:
              'A new code is on its way to '
              '${ResetCodeScreen.maskEmail(widget.email)}.',
          tone: AppAlertTone.success,
          icon: AppIcons.circleCheck,
        ),
        _Notice.resendFailed => const AppAlert(
          title: ResetCodeScreen.resendFailure,
          message: 'Check your connection and try again.',
          tone: AppAlertTone.error,
          icon: AppIcons.circleX,
        ),
        _Notice.wrongCode || null => null,
      },
      primaryLabel: ResetCodeScreen.verifyLabel,
      onPrimary: _complete && !_busy ? _verify : null,
      showCarsu: false,
      belowPrimary: Text.rich(
        TextSpan(
          text: ResetCodeScreen.resendText,
          style: AppTypography.b4.copyWith(color: colors.textPrimary),
          children: [
            TextSpan(
              text: ResetCodeScreen.resendLabel,
              recognizer: _resend,
              style: AppTypography.b3Bold.copyWith(color: colors.textLinks),
            ),
          ],
        ),
        textAlign: TextAlign.center,
      ),
    );
  }
}
