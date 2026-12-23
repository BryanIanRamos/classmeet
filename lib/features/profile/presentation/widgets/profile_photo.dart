import 'package:flutter/material.dart';

import '../../../../core/assets/app_icons.dart';
import '../../../../core/assets/local_image.dart';
import '../../../../core/theme/app_colors.dart';

/// The student's picture in a Grey-50 circle [size] across (PP1's 84):
/// [path] is an `assets/` image or a photo on this device. Without one, or
/// when the photo can't be opened (the file is gone), a Sage person icon.
class ProfilePhoto extends StatelessWidget {
  const ProfilePhoto({super.key, required this.path, this.size = defaultSize});

  final String? path;
  final double size;

  static const defaultSize = 84.0;
  static const _iconSize = 32.0;

  @override
  Widget build(BuildContext context) {
    final dpr = MediaQuery.devicePixelRatioOf(context);
    const icon = Icon(AppIcons.user, size: _iconSize, color: AppColors.sage500);
    final path = this.path;
    return ExcludeSemantics(
      child: Container(
        width: size,
        height: size,
        alignment: Alignment.center,
        clipBehavior: Clip.antiAlias,
        decoration: const BoxDecoration(
          color: AppColors.grey50,
          shape: BoxShape.circle,
        ),
        child: path == null
            ? icon
            : Image(
                image: ResizeImage(
                  localImageOf(path),
                  width: (size * dpr).round(),
                ),
                width: size,
                height: size,
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => icon,
              ),
      ),
    );
  }
}
