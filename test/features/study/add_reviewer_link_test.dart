import 'package:classmeet/features/study/application/add_reviewer_controller.dart';
import 'package:flutter_test/flutter_test.dart';

/// "Import from a link" (GAP-13).
void main() {
  test('isLink takes web links only', () {
    expect(AddReviewerController.isLink('https://docs.google.com/d/x'), isTrue);
    expect(AddReviewerController.isLink(' http://example.com '), isTrue);
    expect(AddReviewerController.isLink('week 3 notes'), isFalse);
    expect(AddReviewerController.isLink('ftp://example.com/a'), isFalse);
    expect(AddReviewerController.isLink('https://localhost'), isFalse);
  });

  test('linkNameOf names the row by host and last part', () {
    expect(
      AddReviewerController.linkNameOf(
        'https://docs.google.com/document/d/ite13-week-3-notes/',
      ),
      'docs.google.com · ite13-week-3-notes',
    );
    expect(
      AddReviewerController.linkNameOf('https://example.com'),
      'example.com',
    );
  });
}
