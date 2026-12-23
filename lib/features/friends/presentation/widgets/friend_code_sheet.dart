import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radii.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/buttons/app_button.dart';
import '../../../../core/widgets/inputs/app_text_field.dart';
import '../../../../core/widgets/layout/app_sheet.dart';
import '../../../../data/device/code_scanner.dart';
import '../../../../data/models/friends.dart';
import '../../../../data/providers.dart';
import '../../../../data/repositories/repository_exception.dart';

/// "Scan a friend's QR" (CF9, GAP-68): a sheet to type the code a friend's
/// QR holds, with "Try sample code" as on Scan class QR (CS1). "Find" looks
/// the code up and pops with the student; an unknown code stays with an
/// error under the field.
///
/// On a phone the camera shows above the field (10.4, INC-102), the panel
/// width by 144, radius 12: a code it reads ([CodeScanner.codeIn]) fills the
/// field and is looked up at once. Reads wait while a code is looked up,
/// and an unknown code is not looked up again until another one is read. A
/// camera that cannot start leaves the field alone.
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

  static const cameraLabel = 'Camera viewfinder';
  static const cameraHeight = 144.0;

  @override
  ConsumerState<FriendCodeSheet> createState() => _FriendCodeSheetState();
}

class _FriendCodeSheetState extends ConsumerState<FriendCodeSheet> {
  final _controller = TextEditingController();
  var _finding = false;
  var _unknown = false;
  var _cameraOff = false;

  /// The last code the camera read, not looked up again while in view.
  String? _lastRead;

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

  void _read(String text) {
    final code = CodeScanner.codeIn(text);
    if (_finding || code == _lastRead) return;
    _lastRead = code;
    _controller.text = code;
    _find();
  }

  void _cameraUnavailable() {
    if (mounted && !_cameraOff) setState(() => _cameraOff = true);
  }

  @override
  Widget build(BuildContext context) {
    final scanner = ref.watch(codeScannerProvider);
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
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (scanner.hasCamera && !_cameraOff) ...[
                SizedBox(
                  height: FriendCodeSheet.cameraHeight,
                  child: Semantics(
                    label: FriendCodeSheet.cameraLabel,
                    image: true,
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(AppRadii.sm),
                      child: ColoredBox(
                        color: AppColors.plume500,
                        child: scanner.preview(
                          onCode: _read,
                          onUnavailable: _cameraUnavailable,
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
              ],
              AppTextField(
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
            ],
          ),
        ),
      ),
    );
  }
}
