import 'package:flutter/material.dart';

import '../../../../core/assets/app_icons.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/display/section_header.dart';
import '../../../../core/widgets/feedback/app_alert.dart';
import '../../../../data/models/study_class.dart';
import '../../application/add_reviewer_controller.dart';
import 'add_reviewer_save_picker.dart';

/// The "Save to" section of Add reviewer (frame 86): the title with "Your
/// reviewer will be saved here", the class picker 8 below, and a Grey-200 line
/// under it with 24 above the line.
///
/// While the classes load the picker is disabled with a loader. When they
/// fail an error alert with "Try again" takes the picker's place (provisional,
/// GAP-21): the rest of the screen keeps working, only Continue waits for a
/// class. When the student is in no class yet a notice says to "Join a class
/// first" with a link to it (provisional, GAP-21). Classes that were loaded
/// stay in the picker while a reload runs.
///
/// [missing] (the reviewer editor's Save was tapped without a class, D-41,
/// INC-116): the "Join a class first" notice turns to the error tone, and a
/// picker with nothing picked gets [missingText] under it in C1 Ember-700.
class AddReviewerSaveTo extends StatelessWidget {
  const AddReviewerSaveTo({
    super.key,
    required this.status,
    required this.classes,
    required this.selectedId,
    required this.onSelected,
    required this.onRetry,
    required this.onJoin,
    this.missing = false,
  });

  final ClassesStatus status;
  final List<StudyClass> classes;
  final String? selectedId;
  final ValueChanged<String> onSelected;

  /// "Try again" on a failed load.
  final VoidCallback onRetry;

  /// "Join a class" when there are no classes.
  final VoidCallback onJoin;

  /// A class is needed and none is picked.
  final bool missing;

  static const title = 'Save to';
  static const subtitle = 'Your reviewer will be saved here';
  static const failedTitle = "Couldn't load your classes";
  static const failedMessage = 'Please check your connection and try again.';
  static const emptyTitle = 'Join a class first';
  static const emptyMessage = 'Your reviewer is saved to one of your classes.';
  static const missingText = 'Choose a class to save it to.';

  @override
  Widget build(BuildContext context) {
    // A Container, so the line takes layout space under the 24, as in Figma.
    return Container(
      padding: const EdgeInsets.only(bottom: AppSpacing.xl),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: AppColors.grey200)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SectionHeader(title: title, subtitle: subtitle),
          const SizedBox(height: AppSpacing.xs),
          _body(),
        ],
      ),
    );
  }

  Widget _body() {
    if (classes.isNotEmpty) {
      final picker = AddReviewerSavePicker(
        classes: classes,
        selectedId: selectedId,
        onChanged: onSelected,
      );
      if (!missing || selectedId != null) return picker;
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          picker,
          const SizedBox(height: AppSpacing.xxs),
          Text(
            missingText,
            style: AppTypography.c1.copyWith(color: AppColors.ember700),
          ),
        ],
      );
    }
    return switch (status) {
      ClassesStatus.loading => AddReviewerSavePicker(
        classes: classes,
        selectedId: selectedId,
        onChanged: null,
        loading: true,
      ),
      ClassesStatus.failed => AppAlert(
        title: failedTitle,
        message: failedMessage,
        tone: AppAlertTone.error,
        icon: AppIcons.circleX,
        actionLabel: 'Try again',
        onAction: onRetry,
      ),
      ClassesStatus.ready => AppAlert(
        title: emptyTitle,
        message: emptyMessage,
        tone: missing ? AppAlertTone.error : AppAlertTone.info,
        icon: missing ? AppIcons.circleX : AppIcons.info,
        actionLabel: 'Join a class',
        onAction: onJoin,
      ),
    };
  }
}
