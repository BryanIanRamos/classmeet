import 'package:flutter/material.dart';

import '../../../../core/assets/app_icons.dart';
import '../../../../core/theme/app_radii.dart';
import '../../../../core/theme/app_semantic_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/buttons/app_button.dart';
import '../../../../core/widgets/feedback/app_loader.dart';
import '../../../../core/widgets/inputs/app_text_field.dart';

/// The composer at the bottom of the discussion sheet (frame 128, "Frame 15"):
/// a 40-tall input, "Share a helpful explanation...", with the 40 square Sage
/// send button 12 after it, and the note "Be kind and explain why. Comments are
/// visible to other students." (C3 Grey-400) 8 below.
///
/// The input is the core [AppTextField] in its Medium size, the 40-tall one
/// (INC-39: the design draws a 40-tall input with radius 12 and 12/16 text,
/// which no core size is: Large is 48 tall, Medium has radius 8 and 14/20 text).
/// The send button is the core icon [AppButton] with the design's radius 8 in
/// place of the DS pill (INC-39), its `send-horizontal` icon 24.
///
/// The send button is Sage whether or not something is typed (the design draws
/// it so, with an empty field). It waits while [busy] (a comment is being
/// posted), when it shows a loader instead of the icon, and while the composer
/// is not [enabled]; the keyboard's send key does the same as the button.
/// [onSend] is called with the text still in [controller]; the owner ignores an
/// empty one (spaces do not count), clears the field once the comment is posted
/// and keeps the text if posting fails.
class DiscussionComposer extends StatelessWidget {
  const DiscussionComposer({
    super.key,
    required this.controller,
    required this.focusNode,
    required this.onSend,
    this.busy = false,
    this.enabled = true,
  });

  final TextEditingController controller;
  final FocusNode focusNode;
  final VoidCallback onSend;

  /// A comment is being posted: the send button waits.
  final bool busy;

  /// False keeps the send button off (the sheet has not loaded yet).
  final bool enabled;

  static const placeholder = 'Share a helpful explanation...';
  static const note =
      'Be kind and explain why. Comments are visible to other students.';
  static const sendLabel = 'Post comment';
  static const busyLabel = 'Posting comment';

  /// Key of the send button.
  static const sendKey = ValueKey('discussion-send');

  /// Gap between the input and the send button (spec 128: 12), and between
  /// the row and the note (8).
  static const gap = AppSpacing.sm;
  static const noteGap = AppSpacing.xs;

  /// Corner radius of the send button (spec 128: 8).
  static const buttonRadius = AppRadii.xs;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: AppTextField(
                controller: controller,
                focusNode: focusNode,
                placeholder: placeholder,
                size: AppTextFieldSize.medium,
                keyboardType: TextInputType.text,
                textInputAction: TextInputAction.send,
                textCapitalization: TextCapitalization.sentences,
                onSubmitted: (_) => onSend(),
              ),
            ),
            const SizedBox(width: gap),
            _SendButton(
              busy: busy,
              onPressed: enabled && !busy ? onSend : null,
            ),
          ],
        ),
        const SizedBox(height: noteGap),
        Text(
          note,
          style: AppTypography.c3.copyWith(color: context.colors.textGrey),
        ),
      ],
    );
  }
}

/// The 40 square send button: the core icon button's states and size, with the
/// design's radius 8. [busy] swaps the icon for the loader.
class _SendButton extends StatelessWidget {
  const _SendButton({required this.onPressed, required this.busy});

  final VoidCallback? onPressed;
  final bool busy;

  @override
  Widget build(BuildContext context) {
    final label = busy
        ? DiscussionComposer.busyLabel
        : DiscussionComposer.sendLabel;
    final style =
        AppButton.icon(
              icon: AppIcons.sendHorizontal,
              semanticLabel: label,
              onPressed: onPressed,
              size: AppButtonSize.medium,
            )
            .buttonStyle(context.colors)
            .copyWith(
              shape: const WidgetStatePropertyAll(
                RoundedRectangleBorder(
                  borderRadius: BorderRadius.all(
                    Radius.circular(DiscussionComposer.buttonRadius),
                  ),
                ),
              ),
            );
    return TextButton(
      key: DiscussionComposer.sendKey,
      onPressed: onPressed,
      style: style,
      child: busy
          ? AppLoader(size: AppLoaderSize.tiny, semanticLabel: label)
          : Icon(AppIcons.sendHorizontal, semanticLabel: label),
    );
  }
}
