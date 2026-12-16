import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:insta_clone/models/reel_model.dart';
import 'package:insta_clone/screens/reels_screen.dart';
import 'package:insta_clone/services/reel_service.dart';
import 'package:insta_clone/utils/api_config.dart';
import 'package:insta_clone/utils/colors.dart';
import 'package:insta_clone/utils/constants.dart';

/// Horizontal strip of a user's reels, shown on their profile.
class UserReelsList extends StatelessWidget {
  const UserReelsList({Key? key, required this.userId}) : super(key: key);

  final String userId;

  void _openReel(BuildContext context, ReelModel reel) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ReelsScreen(
          userId: userId,
          initialReelId: reel.id,
          showBackButton: true,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<ReelModel>>(
      stream: ReelService().userReels(userId),
      builder: (context, snapshot) {
        final reels = snapshot.data;
        if (reels == null || reels.isEmpty) {
          return const SizedBox();
        }

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.video_library_outlined, size: 20),
                const SizedBox(width: spacing / 2),
                Text(
                  'Reels',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const Spacer(),
                Text(
                  '${reels.length}',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            ),
            const SizedBox(height: spacing / 2),
            SizedBox(
              height: 140,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: reels.length,
                separatorBuilder: (context, index) =>
                    const SizedBox(width: spacing / 2),
                itemBuilder: (context, index) {
                  final reel = reels[index];
                  return _ReelThumbnail(
                    reel: reel,
                    onTap: () => _openReel(context, reel),
                  );
                },
              ),
            ),
          ],
        );
      },
    );
  }
}

class _ReelThumbnail extends StatelessWidget {
  const _ReelThumbnail({required this.reel, required this.onTap});

  final ReelModel reel;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final thumbnail = ApiConfig.resolve(reel.thumbnailUrl);

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(spacing * 0.8),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(spacing * 0.8),
        child: SizedBox(
          width: 95,
          height: 140,
          child: Stack(
            fit: StackFit.expand,
            children: [
              if (thumbnail.isEmpty)
                Container(
                  color: surfaceColor,
                  child: const Icon(
                    Icons.videocam_outlined,
                    color: Colors.white54,
                  ),
                )
              else
                CachedNetworkImage(
                  imageUrl: thumbnail,
                  fit: BoxFit.cover,
                  placeholder: (context, url) => Container(color: surfaceColor),
                  errorWidget: (context, url, error) => Container(
                    color: surfaceColor,
                    child: const Icon(
                      Icons.videocam_outlined,
                      color: Colors.white54,
                    ),
                  ),
                ),
              DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Colors.transparent,
                      Colors.black.withOpacity(0.55),
                    ],
                  ),
                ),
              ),
              const Positioned(
                left: 6,
                bottom: 6,
                child: Icon(
                  Icons.play_arrow,
                  color: Colors.white,
                  size: 22,
                ),
              ),
              if (reel.isRepost)
                const Positioned(
                  right: 6,
                  top: 6,
                  child: Icon(
                    Icons.repeat,
                    color: Colors.white,
                    size: 18,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
