import 'dart:async';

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

/// Password recovery · New password (AP3), in the look of Create account
/// (3.1, INC-44): "Change Password", "Enter and confirm your new password
/// below.", New Password and Confirm Password with lock icons, "Confirm".
///
/// The new password follows sign-up's rule and the two must match. Success
/// opens Log in (AP3's prototype link), which says the password changed; a
/// failure shows an error alert (GAP-47).
class NewPasswordScreen extends ConsumerStatefulWidget {
  const NewPasswordScreen({super.key, required this.token});

  /// From the checked reset code (AP2).
  final String token;

  static const barTitle = 'Password recovery';
  static const title = 'Change Password';
  static const caption = 'Enter and confirm your new password below.';
  static const newLabel = 'New Password';
  static const confirmLabel = 'Confirm Password';
  static const submitLabel = 'Confirm';
  static const mismatch = 'Passwords don’t match';
  static const failureTitle = 'Could not change your password';

  @override
  ConsumerState<NewPasswordScreen> createState() => _NewPasswordScreenState();
}

class _NewPasswordScreenState extends ConsumerState<NewPasswordScreen> {
  final _password = TextEditingController();
  final _confirm = TextEditingController();
  bool _attempted = false;
  bool _busy = false;
  bool _failed = false;

  @override
  void dispose() {
    _password.dispose();
    _confirm.dispose();
    super.dispose();
  }

  bool get _filled => _password.text.isNotEmpty && _confirm.text.isNotEmpty;

  String? get _passwordError =>
      _attempted ? AuthValidators.password(_password.text) : null;

  String? get _confirmError => _attempted && _confirm.text != _password.text
      ? NewPasswordScreen.mismatch
      : null;

  Future<void> _submit() async {
    setState(() => _attempted = true);
    if (_passwordError != null || _confirmError != null) return;
    setState(() {
      _busy = true;
      _failed = false;
    });
    try {
      await ref
          .read(authRepositoryProvider)
          .resetPassword(token: widget.token, newPassword: _password.text);
    } on Exception {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _failed = true;
      });
      return;
    }
    if (!mounted) return;
    context.go(Routes.loginPasswordChanged);
  }

  @override
  Widget build(BuildContext context) {
    return AuthScaffold(
      title: NewPasswordScreen.barTitle,
      heading: NewPasswordScreen.title,
      caption: NewPasswordScreen.caption,
      onBack: Navigator.canPop(context)
          ? () => Navigator.maybePop(context)
          : null,
      fields: [
        AppTextField.password(
          controller: _password,
          placeholder: NewPasswordScreen.newLabel,
          prefixIcon: AppIcons.lockKeyhole,
          accentColor: AuthScaffold.fieldAccent,
          errorText: _passwordError,
          textInputAction: TextInputAction.next,
          onChanged: (_) => setState(() {}),
        ),
        AppTextField.password(
          controller: _confirm,
          placeholder: NewPasswordScreen.confirmLabel,
          prefixIcon: AppIcons.lockKeyhole,
          accentColor: AuthScaffold.fieldAccent,
          errorText: _confirmError,
          textInputAction: TextInputAction.done,
          onChanged: (_) => setState(() {}),
          onSubmitted: (_) => _filled && !_busy ? _submit() : null,
        ),
      ],
      alert: _failed
          ? const AppAlert(
              title: NewPasswordScreen.failureTitle,
              message: 'Check your connection and try again.',
              tone: AppAlertTone.error,
              icon: AppIcons.circleX,
            )
          : null,
      primaryLabel: NewPasswordScreen.submitLabel,
      onPrimary: _filled && !_busy ? _submit : null,
      showCarsu: false,
    );
  }
}
