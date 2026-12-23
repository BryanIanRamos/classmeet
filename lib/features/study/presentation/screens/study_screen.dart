import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/router/routes.dart';
import '../../../../core/theme/app_semantic_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/layout/screen_background.dart';
import '../../../../core/widgets/navigation/app_tabs.dart';
import '../../../profile/presentation/widgets/profile_header.dart';
import '../widgets/materials_tab.dart';
import '../widgets/my_classes_tab.dart';

/// Study (frames 92 and 93), the second tab: the greeting header, the
/// "My Materials | My Classes" tab bar and the selected tab on the doodle
/// background.
///
/// The URL names the tab: `/study` is My Materials ([MaterialsTab], 92) and
/// `/study?tab=classes` is My Classes ([MyClassesTab], 93). Tapping a tab
/// moves to its URL with `go`, so a deep link, the tab bar and the back button
/// agree. Any other [tab] value shows My Materials.
class StudyScreen extends StatelessWidget {
  const StudyScreen({super.key, this.tab});

  /// The `tab` query parameter.
  final String? tab;

  /// The `tab` value of My Classes.
  static const classesTab = 'classes';

  /// Space above the tab bar (spec 92, "Items": pad 8 above the 48 tabs).
  static const _tabBarTop = AppSpacing.xs;

  @override
  Widget build(BuildContext context) {
    final classes = tab == classesTab;
    return Scaffold(
      backgroundColor: context.colors.surfaceWhite,
      body: Column(
        children: [
          const ProfileHeader(),
          ColoredBox(
            color: context.colors.surfaceWhite,
            child: Padding(
              padding: const EdgeInsets.only(top: _tabBarTop),
              child: AppTabs(
                tabs: const [
                  AppTabItem(label: 'My Materials'),
                  AppTabItem(label: 'My Classes'),
                ],
                selectedIndex: classes ? 1 : 0,
                onChanged: (index) =>
                    context.go(index == 1 ? Routes.studyClasses : Routes.study),
              ),
            ),
          ),
          Expanded(
            child: ScreenBackground(
              child: classes ? const MyClassesTab() : const MaterialsTab(),
            ),
          ),
        ],
      ),
    );
  }
}
