import 'package:classmeet/core/theme/app_theme.dart';
import 'package:classmeet/features/study/presentation/widgets/reviewer_photo.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('assets load from the bundle, other paths from the device', () {
    expect(
      ReviewerPhotoImage.providerOf('assets/images/x.webp'),
      isA<AssetImage>(),
    );
    expect(ReviewerPhotoImage.providerOf('/data/photo.jpg'), isA<FileImage>());
  });

  Future<void> pump(WidgetTester tester, String path, {VoidCallback? onTap}) =>
      tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          home: Scaffold(
            body: ReviewerPhotoImage(
              path: path,
              semanticLabel: 'Photo 1 of section 1',
              onTap: onTap,
            ),
          ),
        ),
      );

  testWidgets('holds room while it opens; a tap reaches it', (tester) async {
    var taps = 0;
    await pump(tester, '/nowhere/photo.jpg', onTap: () => taps++);
    final box = tester.getSize(find.byType(ReviewerPhotoImage));
    expect(box.height, ReviewerPhotoImage.missingHeight);
    expect(box.width, 800);
    await tester.tap(find.byType(ReviewerPhotoImage));
    expect(taps, 1);
    expect(find.bySemanticsLabel('Photo 1 of section 1'), findsOneWidget);
  });

  testWidgets('a photo that is gone says so', (tester) async {
    await pump(tester, 'assets/images/missing_photo.webp');
    await tester.pumpAndSettle();
    expect(find.text(ReviewerPhotoImage.missingLabel), findsOneWidget);
  });
}
