import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/router/app_router.dart';
import 'core/theme/app_colors.dart';
import 'core/theme/app_theme.dart';
import 'features/profile/application/accessibility_controller.dart';
import 'features/profile/application/theme_mode_controller.dart';

class ClassMeetApp extends ConsumerStatefulWidget {
  const ClassMeetApp({super.key});

  @override
  ConsumerState<ClassMeetApp> createState() => _ClassMeetAppState();
}

class _ClassMeetAppState extends ConsumerState<ClassMeetApp> {
  /// The mode the pages on screen were built in.
  bool? _built;

  @override
  Widget build(BuildContext context) {
    final a11y = ref.watch(accessibilityProvider);
    final dark = ref.watch(darkModeProvider);
    // The palette reads this when painted (D-53).
    AppBrightness.dark = dark;
    if (_built != null && _built != dark) {
      // The mode changed: one empty frame first, so every page is torn down
      // and built again in the new mode. A new key alone is not enough: the
      // navigators have global keys, so their pages would move over with
      // text and icons still drawn in the old mode's colours. The router
      // keeps the page the student is on.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) setState(() => _built = dark);
      });
      return const ColoredBox(color: AppColors.white);
    }
    _built = dark;
    return MaterialApp.router(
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
