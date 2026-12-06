import 'package:go_router/go_router.dart';

import '../../core/router/coming_soon_route.dart';
import '../../core/router/routes.dart';
import 'presentation/screens/forgot_password_screen.dart';
import 'presentation/screens/login_screen.dart';
import 'presentation/screens/new_password_screen.dart';
import 'presentation/screens/reset_code_screen.dart';
import 'presentation/screens/school_sign_in_screen.dart';
import 'presentation/screens/sign_up_screen.dart';

/// Sign up (3.1/3.2), Log in (AP1), password recovery (the email step, AP2,
/// AP3), school sign-in (AH1–AH3), and the not-yet-designed legal pages.
final authRoutes = <RouteBase>[
  GoRoute(path: Routes.signUp, builder: (_, _) => const SignUpScreen()),
  GoRoute(
    path: Routes.login,
    builder: (_, state) => LoginScreen(
      passwordChanged: state.uri.queryParameters['reset'] == 'done',
    ),
  ),
  GoRoute(
    path: Routes.forgotPassword,
    builder: (_, state) => ForgotPasswordScreen(
      initialEmail: state.uri.queryParameters['email'] ?? '',
    ),
    routes: [
      GoRoute(
        path: 'code',
        builder: (_, state) =>
            ResetCodeScreen(email: state.uri.queryParameters['email'] ?? ''),
      ),
      GoRoute(
        path: 'new',
        builder: (_, state) =>
            NewPasswordScreen(token: state.uri.queryParameters['token'] ?? ''),
      ),
    ],
  ),
  GoRoute(
    path: Routes.carsuSignIn,
    builder: (_, _) => const SchoolSignInScreen(),
  ),
  comingSoonRoute(Routes.terms, title: 'Terms', gapId: 'GAP-04'),
  comingSoonRoute(Routes.privacy, title: 'Privacy Policy', gapId: 'GAP-04'),
];
