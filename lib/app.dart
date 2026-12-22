import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/router/app_router.dart';
import 'core/theme/app_theme.dart';
import 'features/profile/application/accessibility_controller.dart';

class ClassMeetApp extends ConsumerWidget {
  const ClassMeetApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final a11y = ref.watch(accessibilityProvider);
    return MaterialApp.router(
      title: 'ClassMeet',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      routerConfig: ref.watch(routerProvider),
      // Settings → Accessibility, on top of the phone's own settings.
      builder: (context, child) => MediaQuery(
        data: a11y.applyTo(MediaQuery.of(context)),
        child: child ?? const SizedBox.shrink(),
      ),
    );
  }
}
