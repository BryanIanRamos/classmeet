import 'package:go_router/go_router.dart';

import '../../core/router/routes.dart';
import 'presentation/screens/accessibility_settings_screen.dart';
import 'presentation/screens/badges_screen.dart';
import 'presentation/screens/edit_profile_screen.dart';
import 'presentation/screens/help_settings_screen.dart';
import 'presentation/screens/language_settings_screen.dart';
import 'presentation/screens/mascot_editor_screen.dart';
import 'presentation/screens/notification_settings_screen.dart';
import 'presentation/screens/premium_screen.dart';
import 'presentation/screens/privacy_settings_screen.dart';
import 'presentation/screens/profile_screen.dart';
import 'presentation/screens/settings_screen.dart';
import 'presentation/screens/wallet_screen.dart';

/// Profile (PP1), Edit profile (GAP-72), Badges (GAP-73), the owl mascot (D-44), wallet
/// (PP2), Premium (PP3) and settings (PP4), opened from the avatar. Each
/// Settings row has its page (GAP-74).
final profileRoutes = <RouteBase>[
  GoRoute(
    path: Routes.profile,
    builder: (_, _) => const ProfileScreen(),
    routes: [
      GoRoute(path: 'edit', builder: (_, _) => const EditProfileScreen()),
      GoRoute(path: 'badges', builder: (_, _) => const BadgesScreen()),
      GoRoute(path: 'owl', builder: (_, _) => const MascotEditorScreen()),
      GoRoute(path: 'wallet', builder: (_, _) => const WalletScreen()),
      GoRoute(path: 'premium', builder: (_, _) => const PremiumScreen()),
      GoRoute(
        path: 'settings',
        builder: (_, _) => const SettingsScreen(),
        routes: [
          GoRoute(
            path: 'language',
            builder: (_, _) => const LanguageSettingsScreen(),
          ),
          GoRoute(
            path: 'notifications',
            builder: (_, _) => const NotificationSettingsScreen(),
          ),
          GoRoute(
            path: 'accessibility',
            builder: (_, _) => const AccessibilitySettingsScreen(),
          ),
          GoRoute(
            path: 'privacy',
            builder: (_, _) => const PrivacySettingsScreen(),
          ),
          GoRoute(path: 'help', builder: (_, _) => const HelpSettingsScreen()),
        ],
      ),
    ],
  ),
];
