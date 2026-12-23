import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radii.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/buttons/app_button.dart';
import '../../../../core/widgets/inputs/app_text_field.dart';
import '../../../../core/widgets/layout/app_sheet.dart';
import '../../../../data/providers.dart';
import '../../../../data/repositories/repository_exception.dart';
import '../../application/rush_room_controller.dart';

/// "Join a room" (Semester Rush online, D-36; built like CF9's friend code
/// sheet): type the room code, or point the camera at a room's QR on a
/// phone (the camera shows above the field and a code it reads is tried at
/// once). Join takes a seat and pops with the room's code; a code with no
/// open room, or a full one, stays with an error under the field. "Try
/// sample code" fills in a sample room, as on the other code sheets.
Future<String?> showRushJoinSheet(BuildContext context) =>
    showAppSheet<String>(context, builder: (_) => const RushJoinSheet());

class RushJoinSheet extends ConsumerStatefulWidget {
  const RushJoinSheet({super.key});

  static const title = 'Join a room';
  static const label = 'Room code';
  static const placeholder = 'e.g. QZ7M4';
  static const joinLabel = 'Join';
  static const sampleLabel = 'Try sample code';
  static const cantJoin =
      "Can't join this room. Check the code; the room may be full or "
      'playing already.';
  static const cameraLabel = 'Camera viewfinder';
  static const cameraHeight = 144.0;

  /// The code "Try sample code" fills in: the sample room Joshua hosts.
  static const sampleCode = 'QZ7M4';

  @override
  ConsumerState<RushJoinSheet> createState() => _RushJoinSheetState();
}

class _RushJoinSheetState extends ConsumerState<RushJoinSheet> {
  final _controller = TextEditingController();
  var _joining = false;
  var _failed = false;
  var _cameraOff = false;

  /// The last code the camera read, not tried again while in view.
  String? _lastRead;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  String get _code => rushCodeOf(_controller.text);

  Future<void> _join() async {
    final code = _code;
    if (code.isEmpty || _joining) return;
    setState(() {
      _joining = true;
      _failed = false;
    });
    try {
      await ref.read(rushRoomRepositoryProvider).joinRoom(code);
      ref.invalidate(rushInvitesProvider);
      if (mounted) Navigator.pop(context, code);
    } on RepositoryException {
      if (mounted) {
        setState(() {
          _joining = false;
          _failed = true;
        });
      }
    }
  }

  void _read(String text) {
    final code = rushCodeOf(text);
    if (_joining || code == _lastRead) return;
    _lastRead = code;
    _controller.text = code;
    _join();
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
        title: RushJoinSheet.title,
        onClose: () => Navigator.pop(context),
        footer: ListenableBuilder(
          listenable: _controller,
          builder: (context, _) => Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              AppButton(
                label: RushJoinSheet.joinLabel,
                expand: true,
                onPressed: _code.isEmpty || _joining ? null : _join,
              ),
              const SizedBox(height: AppSpacing.xs),
              AppButton(
                label: RushJoinSheet.sampleLabel,
                style: AppButtonStyle.clear,
                expand: true,
                onPressed: _joining
                    ? null
                    : () => _controller.text = RushJoinSheet.sampleCode,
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
                  height: RushJoinSheet.cameraHeight,
                  child: Semantics(
                    label: RushJoinSheet.cameraLabel,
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
                label: RushJoinSheet.label,
                placeholder: RushJoinSheet.placeholder,
                errorText: _failed ? RushJoinSheet.cantJoin : null,
                status: _failed
                    ? AppTextFieldStatus.error
                    : AppTextFieldStatus.none,
                autocorrect: false,
                enableSuggestions: false,
                textCapitalization: TextCapitalization.characters,
                textInputAction: TextInputAction.go,
                onChanged: (_) {
                  if (_failed) setState(() => _failed = false);
                },
                onSubmitted: (_) => _join(),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
