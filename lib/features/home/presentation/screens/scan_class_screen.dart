import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/assets/app_icons.dart';
import '../../../../core/router/page_stack.dart';
import '../../../../core/router/routes.dart';
import '../../../../core/widgets/display/app_status_card.dart';
import '../../../../core/widgets/layout/status_scaffold.dart';
import '../../../../data/device/code_scanner.dart';
import '../../../../data/providers.dart';
import '../../application/scan_class_controller.dart';
import '../widgets/scan_viewfinder.dart';

/// Scan class QR (v2 CS1, `/home/join/scan`), from the scan card on Join a
/// class (13.1), with "Try another class code" (CS2) as its state.
///
/// CS1 is a status page: a Sage card ("JOIN A CLASS", "Scan your class
/// code", the scan-QR glyph), the viewfinder panel, then "Try sample code"
/// over "Enter code instead". "Try sample code" opens the preview (CF1) of
/// the sample class, as the prototype does.
///
/// On a phone the viewfinder shows the camera (10.4, `codeScannerProvider`)
/// while the page is on top, and a code it reads is checked
/// ([CodeScanner.codeIn]): a known code opens its preview, an
/// unknown one (or a failed check) turns the page into CS2. Reads wait while
/// a code is being checked or opened, and the code of a preview just closed
/// waits 2 seconds more (INC-102). A camera that cannot start brings the
/// glyph back over "Camera unavailable". Elsewhere a `?code=` link
/// ([scannedCode]) stands in for a scan.
///
/// CS2: a Talon card ("CODE NOT RECOGNIZED", "Try another class code", the
/// warning triangle), "Scan again" (→ CS1) over "Enter code instead". Back,
/// the bar's or the system's, returns to CS1 too. "Enter code instead" and
/// CS1's Back return to Join a class.
class ScanClassScreen extends ConsumerStatefulWidget {
  const ScanClassScreen({super.key, this.scannedCode});

  /// A code read as if scanned, from `?code=`.
  final String? scannedCode;

  static const title = 'Scan class QR';
  static const scanEyebrow = 'JOIN A CLASS';
  static const scanHeading = 'Scan your class code';
  static const scanBody =
      'Center the QR code shared by your instructor in the viewfinder.';
  static const checkingLabel = 'Checking the code…';
  static const cameraOffLabel = 'Camera unavailable';
  static const sampleLabel = 'Try sample code';
  static const enterCodeLabel = 'Enter code instead';
  static const unknownEyebrow = 'CODE NOT RECOGNIZED';
  static const unknownHeading = 'Try another class code';
  static const unknownBody =
      'This code is invalid or has expired. Ask your instructor for a current '
      'code.';
  static const scanAgainLabel = 'Scan again';

  @override
  ConsumerState<ScanClassScreen> createState() => _ScanClassScreenState();
}

class _ScanClassScreenState extends ConsumerState<ScanClassScreen> {
  /// The camera could not start: the drawn viewfinder stays.
  bool _cameraOff = false;

  /// A found class's preview is opening or open: reads wait.
  bool _opening = false;

  /// The code whose preview was just closed, ignored for [_rescanDelay] so
  /// a code still in view does not open it again at once.
  String? _closed;
  Timer? _rescan;

  static const _rescanDelay = Duration(seconds: 2);

  @override
  void dispose() {
    _rescan?.cancel();
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    if (widget.scannedCode case final code?) {
      // The controller changes its state at once: not while building.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _scanned(code);
      });
    }
  }

  Future<void> _scanned(String text) async {
    final code = CodeScanner.codeIn(text);
    final found = await ref
        .read(scanClassControllerProvider.notifier)
        .scanned(code);
    if (!found || !mounted) return;
    _opening = true;
    await context.push(Routes.joinClassPreview(code));
    _opening = false;
    _closed = code;
    _rescan?.cancel();
    _rescan = Timer(_rescanDelay, () => _closed = null);
  }

  void _read(String text) {
    if (_opening || ModalRoute.isCurrentOf(context) != true) return;
    if (CodeScanner.codeIn(text) == _closed) return;
    _scanned(text).ignore();
  }

  void _cameraUnavailable() {
    if (mounted && !_cameraOff) setState(() => _cameraOff = true);
  }

  void _trySample() =>
      context.push(Routes.joinClassPreview(ref.read(sampleClassCodeProvider)));

  void _enterCode() => popBackTo(GoRouter.of(context), Routes.joinClass);

  void _scanAgain() =>
      ref.read(scanClassControllerProvider.notifier).scanAgain();

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(scanClassControllerProvider);
    return PopScope(
      canPop: !state.notRecognized,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _scanAgain();
      },
      child: state.notRecognized ? _notRecognized() : _scan(state.checking),
    );
  }

  Widget _scan(bool checking) => StatusScaffold(
    title: ScanClassScreen.title,
    onBack: _enterCode,
    card: const AppStatusCard(
      eyebrow: ScanClassScreen.scanEyebrow,
      title: ScanClassScreen.scanHeading,
      body: ScanClassScreen.scanBody,
      icon: AppIcons.scanQrCode,
    ),
    primaryLabel: ScanClassScreen.sampleLabel,
    onPrimary: checking ? null : _trySample,
    secondaryLabel: ScanClassScreen.enterCodeLabel,
    onSecondary: _enterCode,
    children: [_viewfinder(checking)],
  );

  Widget _viewfinder(bool checking) {
    final scanner = ref.watch(codeScannerProvider);
    if (!scanner.hasCamera || _cameraOff) {
      return ScanViewfinder(
        status: checking
            ? ScanClassScreen.checkingLabel
            : _cameraOff
            ? ScanClassScreen.cameraOffLabel
            : ScanViewfinder.readyLabel,
      );
    }
    // The camera runs only while this page is on top.
    final onTop = ModalRoute.isCurrentOf(context) ?? true;
    return ScanViewfinder(
      status: checking
          ? ScanClassScreen.checkingLabel
          : ScanViewfinder.readyLabel,
      camera: onTop
          ? scanner.preview(onCode: _read, onUnavailable: _cameraUnavailable)
          : const SizedBox.expand(),
    );
  }

  Widget _notRecognized() => StatusScaffold(
    title: ScanClassScreen.title,
    onBack: _scanAgain,
    card: const AppStatusCard(
      eyebrow: ScanClassScreen.unknownEyebrow,
      title: ScanClassScreen.unknownHeading,
      body: ScanClassScreen.unknownBody,
      icon: AppIcons.triangleAlert,
      tone: AppStatusTone.talon,
    ),
    primaryLabel: ScanClassScreen.scanAgainLabel,
    onPrimary: _scanAgain,
    secondaryLabel: ScanClassScreen.enterCodeLabel,
    onSecondary: _enterCode,
  );
}
