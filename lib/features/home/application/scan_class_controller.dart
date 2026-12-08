import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/providers.dart';

/// What Scan class QR shows: ready to scan (CS1), checking a scanned code,
/// or "Try another class code" (CS2) after an unknown one.
final class ScanClassState {
  const ScanClassState({this.checking = false, this.notRecognized = false});

  final bool checking;
  final bool notRecognized;
}

/// Drives Scan class QR (CS1, CS2): [scanned] checks a code the camera read
/// (10.4; until then a `?code=` link stands in) and says whether it is a
/// class, so the page can open its preview (CF1); an unknown code, or a
/// failed check, turns the page into CS2 until [scanAgain].
class ScanClassController extends Notifier<ScanClassState> {
  @override
  ScanClassState build() => const ScanClassState();

  Future<bool> scanned(String code) async {
    if (state.checking) return false;
    state = const ScanClassState(checking: true);
    try {
      await ref.read(classRepositoryProvider).findClassByCode(code.trim());
      if (!ref.mounted) return false;
      state = const ScanClassState();
      return true;
    } on Object {
      if (ref.mounted) state = const ScanClassState(notRecognized: true);
      return false;
    }
  }

  /// "Scan again" (or Back) on CS2: back to the viewfinder.
  void scanAgain() => state = const ScanClassState();
}

final scanClassControllerProvider =
    NotifierProvider.autoDispose<ScanClassController, ScanClassState>(
      ScanClassController.new,
    );
