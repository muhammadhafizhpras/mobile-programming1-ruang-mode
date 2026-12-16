import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

import '../core/theme.dart';

/// Gambar dari URL dengan placeholder & fallback bila gagal dimuat.
class AppImage extends StatelessWidget {
  const AppImage(this.url, {super.key, this.fit = BoxFit.cover, this.radius = 0, this.icon = Icons.checkroom_outlined});

  final String? url;
  final BoxFit fit;
  final double radius;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final fallback = Container(
      color: AppColors.ground,
      alignment: Alignment.center,
      child: Icon(icon, color: AppColors.ruleStrong, size: 28),
    );

    final child = (url == null || url!.isEmpty)
        ? fallback
        : CachedNetworkImage(
            imageUrl: url!,
            fit: fit,
            placeholder: (_, _) => Container(color: AppColors.ground),
            fadeInDuration: const Duration(milliseconds: 180),
            errorWidget: (_, _, _) => fallback,
          );

    return radius == 0 ? child : ClipRRect(borderRadius: BorderRadius.circular(radius), child: child);
  }
}
