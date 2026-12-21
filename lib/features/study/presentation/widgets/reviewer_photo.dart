import 'dart:io' show File;

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';

import '../../../../core/assets/app_icons.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radii.dart';
import '../../../../core/theme/app_semantic_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';

/// A photo of a written reviewer (D-42, no frame, INC-115): the whole
/// picture at the full width, at most [maxHeight] tall (a taller one is
/// fitted inside on Grey-100), radius 16. It is decoded at the width it is
/// shown at; until then it holds a Grey-100 box [missingHeight] tall. A
/// photo that cannot be opened (the file is gone) shows that box with
/// "Photo not available".
///
/// [path] is a file on this device, or an `assets/` image (the samples).
/// A tap calls [onTap]; screen readers hear [semanticLabel].
class ReviewerPhotoImage extends StatelessWidget {
  const ReviewerPhotoImage({
    super.key,
    required this.path,
    required this.semanticLabel,
    this.onTap,
  });

  final String path;
  final String semanticLabel;
  final VoidCallback? onTap;

  /// The tallest a photo is shown in the page.
  static const maxHeight = 320.0;

  /// Height of the box of a photo being opened, or that cannot be.
  static const missingHeight = 120.0;

  static const missingLabel = 'Photo not available';

  /// The image at [path].
  static ImageProvider providerOf(String path) {
    if (path.startsWith('assets/')) return AssetImage(path);
    if (kIsWeb) return NetworkImage(path);
    return FileImage(File(path));
  }

  @override
  Widget build(BuildContext context) {
    final ratio = MediaQuery.devicePixelRatioOf(context);
    return Semantics(
      button: onTap != null,
      image: true,
      label: semanticLabel,
      child: GestureDetector(
        onTap: onTap,
        child: ClipRRect(
          borderRadius: const BorderRadius.all(Radius.circular(AppRadii.md)),
          child: ColoredBox(
            color: AppColors.grey100,
            child: LayoutBuilder(
              builder: (context, constraints) {
                final width = constraints.maxWidth;
                return ConstrainedBox(
                  constraints: const BoxConstraints(maxHeight: maxHeight),
                  child: Image(
                    image: ResizeImage.resizeIfNeeded(
                      (width * ratio).round(),
                      null,
                      providerOf(path),
                    ),
                    width: width,
                    fit: BoxFit.contain,
                    excludeFromSemantics: true,
                    // Room for the photo (and the editor's remove button)
                    // until it is decoded.
                    frameBuilder: (context, child, frame, synchronous) =>
                        frame == null && !synchronous
                        ? SizedBox(width: width, height: missingHeight)
                        : child,
                    errorBuilder: (context, error, stack) =>
                        const _Missing(height: missingHeight),
                  ),
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}

class _Missing extends StatelessWidget {
  const _Missing({required this.height});

  final double height;

  @override
  Widget build(BuildContext context) => SizedBox(
    height: height,
    width: double.infinity,
    child: Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(AppIcons.imageOff, color: context.colors.textGrey),
        const SizedBox(height: AppSpacing.xxs),
        Text(
          ReviewerPhotoImage.missingLabel,
          style: AppTypography.c1.copyWith(color: context.colors.textGrey),
        ),
      ],
    ),
  );
}

/// Opens [path] over the page on black, to pinch and zoom (D-42); the x at
/// the top left (or Back) closes it.
Future<void> showReviewerPhoto(BuildContext context, String path) =>
    Navigator.of(context, rootNavigator: true).push<void>(
      MaterialPageRoute(
        fullscreenDialog: true,
        builder: (context) => ReviewerPhotoViewer(path: path),
      ),
    );

/// A reviewer photo on its own, to pinch and zoom.
class ReviewerPhotoViewer extends StatelessWidget {
  const ReviewerPhotoViewer({super.key, required this.path});

  final String path;

  static const closeLabel = 'Close photo';

  /// How far the photo zooms in.
  static const maxScale = 5.0;

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: AppColors.black,
    body: Stack(
      children: [
        Positioned.fill(
          child: InteractiveViewer(
            maxScale: maxScale,
            child: Center(
              child: Image(
                image: ReviewerPhotoImage.providerOf(path),
                fit: BoxFit.contain,
                errorBuilder: (context, error, stack) =>
                    const _Missing(height: ReviewerPhotoImage.missingHeight),
              ),
            ),
          ),
        ),
        SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.xs),
            child: IconButton(
              tooltip: closeLabel,
              icon: const Icon(AppIcons.x),
              color: context.colors.textPrimaryWhite,
              onPressed: () => Navigator.of(context).pop(),
            ),
          ),
        ),
      ],
    ),
  );
}
