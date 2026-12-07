import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/assets/app_icons.dart';
import '../../../../core/router/routes.dart';
import '../../../../core/widgets/display/app_info_row.dart';
import '../../../../core/widgets/display/app_status_card.dart';
import '../../../../core/widgets/layout/status_scaffold.dart';

/// "You're in" (v2 CS3, `/home/join/done/:classId`): what "Join class" on
/// the class preview (CF1) opens in its place once the student joined.
///
/// A status page: a Sage card ("CLASS JOINED", "You're in", the class
/// glyph), the "My Classes" row (→ the class's page), then "Open My
/// Classes" (→ My Classes, 93). Back, the bar's or the system's, opens My
/// Classes too, as the prototype does: the join pages are done with.
class JoinedClassScreen extends StatelessWidget {
  const JoinedClassScreen({super.key, required this.classId});

  final String classId;

  static const title = 'Join a class';
  static const eyebrow = 'CLASS JOINED';
  static const heading = "You're in";
  static const body =
      'You now have access to your class materials and '
      'quizzes.';
  static const classesTitle = 'My Classes';
  static const classesCaption = 'View class announcements and shared work';
  static const openClassesLabel = 'Open My Classes';

  @override
  Widget build(BuildContext context) {
    void openClasses() => context.go(Routes.studyClasses);
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) openClasses();
      },
      child: StatusScaffold(
        title: title,
        onBack: openClasses,
        card: const AppStatusCard(
          eyebrow: eyebrow,
          title: heading,
          body: body,
          icon: AppIcons.graduationCap,
        ),
        primaryLabel: openClassesLabel,
        onPrimary: openClasses,
        children: [
          AppInfoRow(
            title: classesTitle,
            caption: classesCaption,
            // The class page; CF2 takes its place in 20.3 (INC-51).
            onTap: () => context.go(Routes.course(classId)),
          ),
        ],
      ),
    );
  }
}
