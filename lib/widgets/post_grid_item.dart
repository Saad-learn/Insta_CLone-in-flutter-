import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:insta_clone/models/post_model.dart';
import 'package:insta_clone/screens/single_post_screen.dart';
import 'package:insta_clone/utils/api_config.dart';
import 'package:insta_clone/utils/colors.dart';

class PostGridItem extends StatelessWidget {
  final PostModel post;
  const PostGridItem({Key? key, required this.post}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final imageUrl = ApiConfig.resolve(post.imageUrl);

    return InkWell(
      onTap: () {
        Navigator.pushNamed(
          context,
          SinglePostScreen.routeName,
          arguments: post.id,
        );
      },
      child: imageUrl.isEmpty
          ? Container(
              height: 120,
              color: surfaceColor,
              alignment: Alignment.center,
              child: const Icon(Icons.broken_image_outlined),
            )
          : CachedNetworkImage(
              placeholder: (context, url) => Container(
                color: surfaceColor,
                height: 120,
              ),
              imageUrl: imageUrl,
              errorWidget: (context, url, error) => const Icon(Icons.error),
              height: 120,
              fit: BoxFit.cover,
            ),
    );
  }
}
