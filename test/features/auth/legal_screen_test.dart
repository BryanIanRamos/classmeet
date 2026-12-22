import 'package:classmeet/core/router/routes.dart';
import 'package:classmeet/features/auth/presentation/screens/legal_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../home/home_test_helpers.dart';
import '../play/mistake_bank_test_helpers.dart' show setTextScale, useSize;

/// Terms of Use and the Privacy Policy (GAP-04).
void main() {
  for (final (doc, route) in [
    (LegalDoc.terms, Routes.terms),
    (LegalDoc.privacy, Routes.privacy),
  ]) {
    testWidgets('${doc.title}: every section, and Back', (tester) async {
      await pumpHome(tester, location: route);
      expect(find.text(doc.title), findsOneWidget);
      expect(find.text(LegalScreen.updated), findsOneWidget);
      for (final (heading, _) in doc.sections) {
        await tester.scrollUntilVisible(
          find.text(heading),
          200,
          scrollable: find.byType(Scrollable).first,
        );
      }
      await tester.tap(find.bySemanticsLabel('Back'));
      await tester.pumpAndSettle();
      expect(find.byType(LegalScreen), findsNothing);
    });

    testWidgets('${doc.title} fits 360 with text ×1.3', (tester) async {
      useSize(tester, const Size(360, 640));
      setTextScale(tester, 1.3);
      await pumpHome(tester, size: const Size(360, 640), location: route);
      expect(tester.takeException(), isNull);
    });
  }

  test('the privacy policy names RA 10173 and where to act on it', () {
    final text = LegalDoc.privacy.sections.map((s) => s.$2).join(' ');
    expect(text, contains('Data Privacy Act'));
    expect(text, contains('Privacy and data'));
  });
}
