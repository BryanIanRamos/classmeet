import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/buttons/app_button.dart';
import '../../../../core/widgets/inputs/app_text_field.dart';
import '../../../../core/widgets/layout/app_sheet.dart';
import '../../../../data/models/friends.dart';
import '../../../../data/providers.dart';
import '../../../../data/repositories/repository_exception.dart';

/// "Scan a friend's QR" (CF9) until the camera arrives (10.4, GAP-68): a
/// sheet to type the code a friend's QR holds, with "Try sample code" as
/// on Scan class QR (CS1). "Find" looks the code up and pops with the
/// student; an unknown code stays with an error under the field.
Future<PersonSuggestion?> showFriendCodeSheet(BuildContext context) =>
    showAppSheet<PersonSuggestion>(
      context,
      builder: (context) => const FriendCodeSheet(),
    );

class FriendCodeSheet extends ConsumerStatefulWidget {
  const FriendCodeSheet({super.key});

  static const title = 'Add by friend code';
  static const label = 'Friend code';
  static const placeholder = '@username';
  static const findLabel = 'Find';
  static const sampleLabel = 'Try sample code';
  static const unknownCode = 'No one has this code. Check it and try again.';

  /// The code "Try sample code" fills in.
  static const sampleCode = '@carla.m';

  @override
  ConsumerState<FriendCodeSheet> createState() => _FriendCodeSheetState();
}

class _FriendCodeSheetState extends ConsumerState<FriendCodeSheet> {
  final _controller = TextEditingController();
  var _finding = false;
  var _unknown = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  String get _code => _controller.text.trim();

  Future<void> _find() async {
    if (_code.isEmpty || _finding) return;
    setState(() {
      _finding = true;
      _unknown = false;
    });
    try {
      final person = await ref
          .read(friendsRepositoryProvider)
          .findByCode(_code);
      if (mounted) Navigator.pop(context, person);
    } on RepositoryException {
      if (mounted) {
        setState(() {
          _finding = false;
          _unknown = true;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: AppSheet(
        title: FriendCodeSheet.title,
        onClose: () => Navigator.pop(context),
        footer: ListenableBuilder(
          listenable: _controller,
          builder: (context, _) => Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              AppButton(
                label: FriendCodeSheet.findLabel,
                expand: true,
                onPressed: _code.isEmpty || _finding ? null : _find,
              ),
              const SizedBox(height: AppSpacing.xs),
              AppButton(
                label: FriendCodeSheet.sampleLabel,
                style: AppButtonStyle.clear,
                expand: true,
                onPressed: _finding
                    ? null
                    : () => _controller.text = FriendCodeSheet.sampleCode,
              ),
            ],
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.only(bottom: AppSpacing.xxs),
          child: AppTextField(
            controller: _controller,
            label: FriendCodeSheet.label,
            placeholder: FriendCodeSheet.placeholder,
            errorText: _unknown ? FriendCodeSheet.unknownCode : null,
            status: _unknown
                ? AppTextFieldStatus.error
                : AppTextFieldStatus.none,
            autocorrect: false,
            enableSuggestions: false,
            textInputAction: TextInputAction.search,
            onChanged: (_) {
              if (_unknown) setState(() => _unknown = false);
            },
            onSubmitted: (_) => _find(),
          ),
        ),
      ),
    );
  }
}
