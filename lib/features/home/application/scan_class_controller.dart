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

  static const _linkSchemes = {'http', 'https', 'classmeet'};

  /// The class code in a scanned QR's [text]: the text itself, trimmed, or,
  /// for a link (`https://…/join/ITE16-2026`, `classmeet://join?code=…`), its
  /// `code` parameter or else its last path segment. What a class QR holds
  /// is the backend's to decide (INC-102).
  static String codeOf(String text) {
    final trimmed = text.trim();
    final link = Uri.tryParse(trimmed);
    if (link == null || !_linkSchemes.contains(link.scheme)) return trimmed;
    final code = link.queryParameters['code']?.trim();
    if (code != null && code.isNotEmpty) return code;
    final segments = link.pathSegments.where((s) => s.trim().isNotEmpty);
    return segments.isEmpty ? trimmed : segments.last.trim();
  }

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
