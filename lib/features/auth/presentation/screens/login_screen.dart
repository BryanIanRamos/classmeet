import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/assets/app_icons.dart';
import '../../../../core/router/routes.dart';
import '../../../../core/theme/app_semantic_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/feedback/app_alert.dart';
import '../../../../core/widgets/inputs/app_text_field.dart';
import '../../../../core/widgets/selection/app_checkbox.dart';
import '../../../../data/providers.dart';
import '../../application/auth_validators.dart';
import '../../application/session_controller.dart';
import '../widgets/auth_scaffold.dart';

/// Log in (AP1, replaces the provisional GAP-01 page), in the look of Create
/// account (3.1, INC-44): "Welcome Back" / "Login with your account", an
/// Email and a Password field with their icons, "Remember me" beside
/// "Forgot password?" (→ AP2), "Login", and "Don't have account yet? Sign
/// up" (→ 3.1) under the button. "Welcome Back" heads the panel, since the
/// owl covers the bar's title. No Carsu button: AP1 has none (95 and 3.1
/// keep theirs).
///
/// Success signs in and goes Home; the session is kept on the device only
/// with "Remember me" ticked (off, as in AP1: the next launch opens signed
/// out; INC-70). A failure shows an error alert and keeps the form.
/// "Forgot password?" takes the typed email along. After a new password
/// (AP3, [passwordChanged]) a notice says so (GAP-47); with nothing to go
/// back to, Back opens the welcome screen.
class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key, this.passwordChanged = false});

  final bool passwordChanged;

  static const changedTitle = 'Password changed';

  /// The bar's title, under the owl as in 3.1 (read by screen readers).
  static const barTitle = 'Log in';
  static const title = 'Welcome Back';
  static const caption = 'Login with your account';
  static const rememberLabel = 'Remember me';
  static const forgotLabel = 'Forgot password?';
  static const loginLabel = 'Login';
  static const noAccountText = 'Don’t have account yet? ';
  static const signUpLabel = 'Sign up';

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _email = TextEditingController();
  final _password = TextEditingController();
  late final TapGestureRecognizer _forgot = TapGestureRecognizer()
    ..onTap = () => context.push(Routes.forgotPasswordFor(_email.text.trim()));
  late final TapGestureRecognizer _signUp = TapGestureRecognizer()
    ..onTap = () => context.push(Routes.signUp);
  bool _remember = false;
  bool _attempted = false;
  bool _busy = false;
  bool _failed = false;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    _forgot.dispose();
    _signUp.dispose();
    super.dispose();
  }

  bool get _filled =>
      _email.text.trim().isNotEmpty && _password.text.isNotEmpty;

  Future<void> _submit() async {
    setState(() => _attempted = true);
    if (AuthValidators.email(_email.text) != null) return;
    setState(() {
      _busy = true;
      _failed = false;
    });
    try {
      await ref
          .read(authRepositoryProvider)
          .logIn(email: _email.text.trim(), password: _password.text);
    } on Exception {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _failed = true;
      });
      return;
    }
    if (!mounted) return;
    ref.read(sessionProvider.notifier).signedIn(remember: _remember);
    context.go(Routes.home);
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return AuthScaffold(
      title: LoginScreen.barTitle,
      heading: LoginScreen.title,
      caption: LoginScreen.caption,
      onBack: () =>
          context.canPop() ? context.pop() : context.go(Routes.welcome),
      fields: [
        AppTextField(
          controller: _email,
          placeholder: 'Email',
          prefixIcon: AppIcons.mail,
          accentColor: AuthScaffold.fieldAccent,
          errorText: _attempted ? AuthValidators.email(_email.text) : null,
          textInputAction: TextInputAction.next,
          keyboardType: TextInputType.emailAddress,
          onChanged: (_) => setState(() {}),
        ),
        AppTextField.password(
          controller: _password,
          placeholder: 'Password',
          prefixIcon: AppIcons.lockKeyhole,
          accentColor: AuthScaffold.fieldAccent,
          textInputAction: TextInputAction.done,
          onChanged: (_) => setState(() {}),
          onSubmitted: (_) => _filled && !_busy ? _submit() : null,
        ),
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: AppSpacing.md,
          runSpacing: AppSpacing.sm,
          children: [
            AppCheckbox(
              value: _remember,
              label: LoginScreen.rememberLabel,
              onChanged: (value) => setState(() => _remember = value),
            ),
            Text.rich(
              TextSpan(
                text: LoginScreen.forgotLabel,
                recognizer: _forgot,
                style: AppTypography.b3Bold.copyWith(color: colors.textLinks),
              ),
            ),
          ],
        ),
      ],
      alert: _failed
          ? const AppAlert(
              title: 'Could not log you in',
              message: 'Something went wrong. Please try again.',
              tone: AppAlertTone.error,
              icon: AppIcons.circleX,
            )
          : widget.passwordChanged
          ? const AppAlert(
              title: LoginScreen.changedTitle,
              message: 'Log in with your new password.',
              tone: AppAlertTone.success,
              icon: AppIcons.circleCheck,
            )
          : null,
      primaryLabel: LoginScreen.loginLabel,
      onPrimary: _filled && !_busy ? _submit : null,
      showCarsu: false,
      belowPrimary: Text.rich(
        TextSpan(
          text: LoginScreen.noAccountText,
          style: AppTypography.b4.copyWith(color: colors.textPrimary),
          children: [
            TextSpan(
              text: LoginScreen.signUpLabel,
              recognizer: _signUp,
              style: AppTypography.b4.copyWith(color: colors.textLinks),
            ),
          ],
        ),
        textAlign: TextAlign.center,
      ),
    );
  }
}
