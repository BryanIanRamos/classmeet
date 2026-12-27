import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/router/app_router.dart';
import 'core/theme/app_colors.dart';
import 'core/theme/app_theme.dart';
import 'features/profile/application/accessibility_controller.dart';
import 'features/profile/application/theme_mode_controller.dart';

class ClassMeetApp extends ConsumerWidget {
  const ClassMeetApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final a11y = ref.watch(accessibilityProvider);
    final dark = ref.watch(darkModeProvider);
    // The palette reads this when painted (D-53). A new key rebuilds every
    // page from scratch, so nothing keeps the other mode's colours; the
    // router keeps the page the student is on.
    AppBrightness.dark = dark;
    return MaterialApp.router(
      key: ValueKey(dark),
      title: 'ClassMeet',
      debugShowCheckedModeBanner: false,
      theme: dark ? AppTheme.dark : AppTheme.light,
      routerConfig: ref.watch(routerProvider),
      // Settings → Accessibility, on top of the phone's own settings.
      builder: (context, child) => MediaQuery(
        data: a11y.applyTo(MediaQuery.of(context)),
        child: child ?? const SizedBox.shrink(),
      ),
    );
  }
}
