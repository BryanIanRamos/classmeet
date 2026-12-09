import 'package:classmeet/data/fakes/fake_config.dart';
import 'package:classmeet/data/fakes/samples/class_samples.dart';
import 'package:classmeet/data/providers.dart';
import 'package:classmeet/features/home/presentation/screens/join_class_preview_screen.dart';
import 'package:classmeet/features/home/presentation/screens/joined_class_screen.dart';
import 'package:classmeet/features/home/presentation/screens/scan_class_screen.dart';
import 'package:classmeet/features/study/presentation/screens/class_page_screen.dart';
import 'package:classmeet/features/study/presentation/screens/class_quiz_screen.dart';
import 'package:classmeet/features/study/presentation/screens/review_center_screen.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'render_harness.dart';

/// The join flow v2 (20.2): scan (CS1, CS2), preview (CF1), joined (CS3);
/// the class page (20.3–20.5): stream (CF2), materials (CF3), quizzes (CF4),
/// people (CF6) and an assigned quiz (CF5); a review center (CF7, 20.6).
void main() {
  for (final (name, page) in <(String, Widget)>[
    (
      'classes-study/CS1_scan_class_qr_scan_your_class_code',
      const ScanClassScreen(),
    ),
    (
      'classes-study/CS2_scan_class_qr_try_another_class_code',
      // An unknown code, as if scanned.
      const ScanClassScreen(scannedCode: 'NOPE-0000'),
    ),
    (
      'bf-classes-friends/CF1_join_class_preview',
      const JoinClassPreviewScreen(code: joinableClassCode),
    ),
    (
      'classes-study/CS3_join_a_class_you_re_in',
      const JoinedClassScreen(classId: 'ite16'),
    ),
    (
      'bf-classes-friends/CF2_class_stream',
      const ClassPageScreen(classId: 'ite13'),
    ),
    (
      'bf-classes-friends/CF3_class_materials',
      const ClassPageScreen(classId: 'ite13', tab: 'materials'),
    ),
    (
      'bf-classes-friends/CF4_class_quizzes',
      const ClassPageScreen(classId: 'ite13', tab: 'quizzes'),
    ),
    (
      'bf-classes-friends/CF6_class_people',
      const ClassPageScreen(classId: 'ite13', tab: 'people'),
    ),
    (
      'bf-classes-friends/CF5_assigned_quiz',
      const ClassQuizScreen(classId: 'ite13', classQuizId: 'ite13-quiz-4'),
    ),
    (
      'bf-classes-friends/CF7_review_center',
      const ReviewCenterScreen(centerId: 'cpa-review-butuan'),
    ),
  ]) {
    testWidgets(name, (tester) async {
      await renderScreen(
        tester,
        name,
        page,
        overrides: [fakeConfigProvider.overrideWithValue(FakeConfig.instant)],
      );
    });
  }
}
