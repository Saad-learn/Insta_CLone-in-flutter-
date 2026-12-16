import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:insta_clone/utils/api_config.dart';
import 'package:insta_clone/utils/colors.dart';
import 'package:insta_clone/utils/constants.dart';

/// Circular avatar that gracefully falls back to a person icon when the user
/// has no profile photo (or the photo fails to load).
class CachedCircleAvatar extends StatelessWidget {
  final String imageUrl;
  final double scale;

  const CachedCircleAvatar({
    Key? key,
    required this.imageUrl,
    required this.scale,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final size = spacing * scale;
    final url = ApiConfig.resolve(imageUrl);

    return ClipOval(
      child: SizedBox(
        width: size,
        height: size,
        child: url.isEmpty
            ? _AvatarFallback(size: size)
            : CachedNetworkImage(
                imageUrl: url,
                width: size,
                height: size,
                fit: BoxFit.cover,
                placeholder: (context, value) => Container(color: surfaceColor),
                errorWidget: (context, value, error) =>
                    _AvatarFallback(size: size),
              ),
      ),
    );
  }
}

class _AvatarFallback extends StatelessWidget {
  const _AvatarFallback({required this.size});

  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      color: surfaceColor,
      alignment: Alignment.center,
      child: Icon(
        Icons.person,
        size: size * 0.6,
        color: textSecondary,
      ),
    );
  }
}
