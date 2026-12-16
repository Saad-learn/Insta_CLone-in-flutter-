import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:insta_clone/models/reel_model.dart';
import 'package:insta_clone/screens/reel_comments_screen.dart';
import 'package:insta_clone/services/api_client.dart';
import 'package:insta_clone/services/auth_service.dart';
import 'package:insta_clone/services/reel_service.dart';
import 'package:insta_clone/utils/api_config.dart';
import 'package:insta_clone/utils/colors.dart';
import 'package:insta_clone/utils/constants.dart';
import 'package:insta_clone/utils/view_profile.dart';
import 'package:insta_clone/widgets/cached_circle_avatar.dart';
import 'package:video_player/video_player.dart';

/// A full-screen, vertically-scrolling Reel with the Instagram-style action
/// column on the right (like, comment, share, repost, more).
class ReelItem extends StatefulWidget {
  const ReelItem({
    Key? key,
    required this.reel,
    required this.isActive,
  }) : super(key: key);

  final ReelModel reel;
  final bool isActive;

  @override
  State<ReelItem> createState() => _ReelItemState();
}

class _ReelItemState extends State<ReelItem> {
  VideoPlayerController? _controller;
  bool _hasError = false;
  bool _liked = false;
  bool _busy = false;
  late int _shares;

  // Browsers only autoplay muted video, so start muted on the web and let the
  // viewer unmute with a tap.
  bool _muted = kIsWeb;
  bool _wasPlaying = false;

  @override
  void initState() {
    super.initState();
    _liked = widget.reel.likes.contains(AuthService().userId);
    _shares = widget.reel.shares;
    _initializeVideo();
  }

  @override
  void didUpdateWidget(covariant ReelItem oldWidget) {
    super.didUpdateWidget(oldWidget);

    if (oldWidget.reel.shares != widget.reel.shares) {
      _shares = widget.reel.shares;
    }
    if (oldWidget.reel.likes.length != widget.reel.likes.length) {
      _liked = widget.reel.likes.contains(AuthService().userId);
    }
    if (oldWidget.isActive != widget.isActive) {
      if (widget.isActive) {
        _play();
      } else {
        _pause();
      }
    }
  }

  Future<void> _initializeVideo() async {
    final url = ApiConfig.resolve(widget.reel.videoUrl);
    if (url.isEmpty) {
      if (mounted) setState(() => _hasError = true);
      return;
    }

    try {
      final controller = VideoPlayerController.networkUrl(Uri.parse(url));
      _controller = controller;

      await controller.initialize();
      await controller.setLooping(true);
      await controller.setVolume(_muted ? 0 : 1);
      controller.addListener(_onPlayerUpdate);
      if (!mounted) return;
      if (widget.isActive) await _play();
      setState(() {});
    } catch (_) {
      if (!mounted) return;
      setState(() => _hasError = true);
    }
  }

  /// Only rebuild when play/pause changes; the [VideoPlayer] widget already
  /// repaints itself for every frame.
  void _onPlayerUpdate() {
    final playing = _controller?.value.isPlaying ?? false;
    if (playing == _wasPlaying) return;
    _wasPlaying = playing;
    if (mounted) setState(() {});
  }

  Future<void> _play() async {
    final controller = _controller;
    if (controller == null || !controller.value.isInitialized) return;
    try {
      await controller.play();
    } catch (_) {
      // Autoplay can be blocked by browsers; the user can tap to start.
    }
  }

  void _pause() {
    final controller = _controller;
    if (controller != null && controller.value.isInitialized) {
      controller.pause();
    }
  }

  void _togglePlay() {
    final controller = _controller;
    if (controller == null || !controller.value.isInitialized) return;
    if (controller.value.isPlaying) {
      controller.pause();
    } else {
      controller.play();
    }
    setState(() {});
  }

  Future<void> _toggleMute() async {
    final controller = _controller;
    if (controller == null || !controller.value.isInitialized) return;

    setState(() => _muted = !_muted);
    try {
      await controller.setVolume(_muted ? 0 : 1);
      // Unmuting happens in response to a tap, so the browser allows playback.
      if (!_muted && !controller.value.isPlaying) await _play();
    } catch (_) {
      // Volume changes are best-effort.
    }
  }

  @override
  void dispose() {
    _controller?.removeListener(_onPlayerUpdate);
    _controller?.dispose();
    super.dispose();
  }

  int get _likeCount {
    final base = widget.reel.likes.length;
    final serverLiked = widget.reel.likes.contains(AuthService().userId);
    if (_liked == serverLiked) return base;
    final value = base + (_liked ? 1 : -1);
    return value < 0 ? 0 : value;
  }

  Future<void> _toggleLike() async {
    if (_busy) return;
    final previous = _liked;
    setState(() {
      _liked = !_liked;
      _busy = true;
    });

    try {
      await ReelService().likeReel(widget.reel.id);
    } catch (_) {
      if (!mounted) return;
      setState(() => _liked = previous);
      _showMessage('Could not update the like. Try again.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _share() async {
    // Share the media file itself: it can be opened by anyone, unlike the
    // authenticated JSON endpoint for the reel.
    final media = ApiConfig.resolve(widget.reel.videoUrl);
    final link = media.isNotEmpty
        ? media
        : '${ApiConfig.baseUrl}/api/reels/${widget.reel.id}';

    var copied = true;
    try {
      await Clipboard.setData(ClipboardData(text: link));
    } catch (_) {
      // Some browsers deny clipboard access outside a trusted gesture.
      copied = false;
    }

    var shares = _shares;
    try {
      shares = await ReelService().shareReel(widget.reel.id);
    } catch (_) {
      // Copying the link is still useful even if counting the share fails.
    }

    if (!mounted) return;
    setState(() => _shares = shares);
    _showMessage(
      copied ? 'Link copied to clipboard' : 'Copy failed — share link: $link',
    );
  }

  Future<void> _repost() async {
    try {
      await ReelService().repostReel(widget.reel.id);
      _showMessage('Reposted to your profile');
    } catch (error) {
      _showMessage(
        error is ApiException ? error.message : 'Could not repost this reel.',
      );
    }
  }

  Future<void> _delete() async {
    try {
      await ReelService().deleteReel(widget.reel.id);
      _showMessage('Reel deleted');
    } catch (error) {
      _showMessage(
        error is ApiException ? error.message : 'Could not delete this reel.',
      );
    }
  }

  void _showMessage(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  void _openComments() {
    Navigator.pushNamed(
      context,
      ReelCommentsScreen.routeName,
      arguments: widget.reel,
    );
  }

  void _openMoreSheet() {
    final isMine = widget.reel.userId == AuthService().userId;

    showModalBottomSheet(
      context: context,
      backgroundColor: surfaceColor,
      builder: (sheetContext) {
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                leading: const Icon(Icons.link),
                title: const Text('Copy link'),
                onTap: () {
                  Navigator.pop(sheetContext);
                  _share();
                },
              ),
              if (!widget.reel.isRepost)
                ListTile(
                  leading: const Icon(Icons.repeat),
                  title: const Text('Repost'),
                  onTap: () {
                    Navigator.pop(sheetContext);
                    _repost();
                  },
                ),
              if (isMine)
                ListTile(
                  leading: const Icon(Icons.delete_outline),
                  title: const Text('Delete reel'),
                  onTap: () {
                    Navigator.pop(sheetContext);
                    _delete();
                  },
                ),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: _togglePlay,
      onDoubleTap: () {
        if (!_liked) _toggleLike();
      },
      child: Stack(
        fit: StackFit.expand,
        children: [
          Container(color: Colors.black),
          _buildVideo(),
          _buildGradient(),
          _buildInfo(),
          _buildActions(),
          if (!_hasError) _buildMuteButton(),
          if (_muted && widget.isActive && !_hasError) _buildSoundHint(),
          if (_controller != null &&
              _controller!.value.isInitialized &&
              !_controller!.value.isPlaying)
            const IgnorePointer(
              child: Center(
                child: Icon(
                  Icons.play_arrow_rounded,
                  size: 80,
                  color: Colors.white70,
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildMuteButton() {
    return Positioned(
      top: spacing * 3.5,
      right: spacing / 2,
      child: IconButton(
        tooltip: _muted ? 'Unmute' : 'Mute',
        icon: Icon(
          _muted ? Icons.volume_off : Icons.volume_up,
          color: Colors.white,
        ),
        onPressed: _toggleMute,
      ),
    );
  }

  Widget _buildSoundHint() {
    return Positioned(
      top: spacing * 5,
      left: 0,
      right: 0,
      child: Center(
        child: GestureDetector(
          onTap: _toggleMute,
          child: Container(
            padding: const EdgeInsets.symmetric(
              horizontal: spacing,
              vertical: spacing / 2,
            ),
            decoration: BoxDecoration(
              color: Colors.black.withOpacity(0.55),
              borderRadius: BorderRadius.circular(30),
            ),
            child: const Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.volume_off, color: Colors.white, size: 18),
                SizedBox(width: 6),
                Text(
                  'Tap for sound',
                  style: TextStyle(color: Colors.white, fontSize: 13),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildVideo() {
    final controller = _controller;
    if (controller != null && controller.value.isInitialized) {
      final size = controller.value.size;
      if (size.width > 0 && size.height > 0) {
        return FittedBox(
          fit: BoxFit.cover,
          child: SizedBox(
            width: size.width,
            height: size.height,
            child: VideoPlayer(controller),
          ),
        );
      }
      return Center(child: VideoPlayer(controller));
    }

    if (widget.reel.thumbnailUrl.isNotEmpty) {
      return CachedNetworkImage(
        imageUrl: ApiConfig.resolve(widget.reel.thumbnailUrl),
        fit: BoxFit.cover,
        errorWidget: (context, url, error) => _buildVideoFallback(),
      );
    }

    return _buildVideoFallback();
  }

  Widget _buildVideoFallback() {
    if (_hasError) {
      return const Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.videocam_off_outlined, color: Colors.white70, size: 48),
            SizedBox(height: 12),
            Text(
              'This reel could not be played.',
              style: TextStyle(color: Colors.white70),
            ),
          ],
        ),
      );
    }

    return const Center(
      child: CircularProgressIndicator(color: Colors.white),
    );
  }

  Widget _buildGradient() {
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Colors.black.withOpacity(0.25),
            Colors.transparent,
            Colors.transparent,
            Colors.black.withOpacity(0.75),
          ],
          stops: const [0, 0.2, 0.55, 1],
        ),
      ),
    );
  }

  Widget _buildInfo() {
    final reel = widget.reel;
    return Positioned(
      left: spacing,
      right: spacing * 6,
      bottom: spacing * 2,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          if (reel.originalUser != null)
            Padding(
              padding: const EdgeInsets.only(bottom: spacing / 2),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.repeat, color: Colors.white70, size: 16),
                  const SizedBox(width: 4),
                  Flexible(
                    child: Text(
                      'Reposted from @${reel.originalUser!.username}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(color: Colors.white70),
                    ),
                  ),
                ],
              ),
            ),
          Row(
            children: [
              GestureDetector(
                onTap: () => viewProfile(reel.userId),
                child: CachedCircleAvatar(
                  imageUrl: reel.user?.avatar ?? '',
                  scale: 2.4,
                ),
              ),
              const SizedBox(width: spacing / 2),
              Expanded(
                child: GestureDetector(
                  onTap: () => viewProfile(reel.userId),
                  child: Text(
                    reel.user?.username ?? 'unknown',
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w600,
                      fontSize: 15,
                    ),
                  ),
                ),
              ),
            ],
          ),
          if (reel.caption.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: spacing / 2),
              child: Text(
                reel.caption,
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(color: Colors.white, fontSize: 14),
              ),
            ),
          const SizedBox(height: spacing / 2),
          Row(
            children: [
              const Icon(Icons.music_note, color: Colors.white, size: 16),
              const SizedBox(width: 4),
              Flexible(
                child: Text(
                  'Original audio - ${reel.user?.username ?? 'unknown'}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: Colors.white, fontSize: 13),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildActions() {
    return Positioned(
      right: spacing / 2,
      bottom: spacing * 2,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          _ReelAction(
            icon: _liked ? Icons.favorite : Icons.favorite_border,
            label: '$_likeCount',
            color: _liked ? Colors.pinkAccent : Colors.white,
            onTap: _toggleLike,
          ),
          _ReelAction(
            icon: Icons.chat_bubble_outline,
            label: 'Comment',
            onTap: _openComments,
          ),
          _ReelAction(
            icon: Icons.send,
            label: '$_shares',
            onTap: _share,
          ),
          _ReelAction(
            icon: Icons.repeat,
            label: 'Repost',
            onTap: _repost,
          ),
          _ReelAction(
            icon: Icons.more_horiz,
            label: '',
            onTap: _openMoreSheet,
          ),
        ],
      ),
    );
  }
}

class _ReelAction extends StatelessWidget {
  const _ReelAction({
    required this.icon,
    required this.label,
    required this.onTap,
    this.color = Colors.white,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: spacing / 1.5),
      child: Column(
        children: [
          IconButton(
            onPressed: onTap,
            icon: Icon(icon, color: color, size: 30),
            splashRadius: 26,
          ),
          if (label.isNotEmpty)
            Text(
              label,
              style: const TextStyle(color: Colors.white, fontSize: 12),
            ),
        ],
      ),
    );
  }
}
