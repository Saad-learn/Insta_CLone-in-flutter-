import 'package:flutter/material.dart';
import 'package:insta_clone/models/reel_model.dart';
import 'package:insta_clone/screens/upload_reel_screen.dart';
import 'package:insta_clone/services/reel_service.dart';
import 'package:insta_clone/utils/constants.dart';
import 'package:insta_clone/widgets/reel_item.dart';

/// Vertical, full-screen Reels feed.
///
/// Used as the "Reels" bottom-navigation tab (all reels) and also pushed from a
/// profile to show only that user's reels.
class ReelsScreen extends StatefulWidget {
  const ReelsScreen({
    Key? key,
    this.userId,
    this.initialReelId,
    this.showBackButton = false,
  }) : super(key: key);

  static const routeName = '/reels';

  /// When set, only this user's reels are shown.
  final String? userId;

  /// Scrolls to this reel once the list has loaded (used by profile strips).
  final String? initialReelId;

  final bool showBackButton;

  @override
  State<ReelsScreen> createState() => _ReelsScreenState();
}

class _ReelsScreenState extends State<ReelsScreen> {
  final PageController _pageController = PageController();
  int _currentIndex = 0;
  bool _appliedInitialReel = false;
  late Stream<List<ReelModel>> _stream;

  @override
  void initState() {
    super.initState();
    _stream = _createStream();
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  Stream<List<ReelModel>> _createStream() => widget.userId == null
      ? ReelService().reels()
      : ReelService().userReels(widget.userId!);

  void _retry() {
    setState(() {
      _stream = _createStream();
    });
  }

  void _maybeJumpToInitialReel(List<ReelModel> reels) {
    final targetId = widget.initialReelId;
    if (_appliedInitialReel || targetId == null || reels.isEmpty) return;

    _appliedInitialReel = true;
    final index = reels.indexWhere((reel) => reel.id == targetId);
    if (index <= 0) return;

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && _pageController.hasClients) {
        _pageController.jumpToPage(index);
      }
    });
  }

  void _openUpload() {
    Navigator.pushNamed(context, UploadReelScreen.routeName);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        children: [
          StreamBuilder<List<ReelModel>>(
            stream: _stream,
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(
                  child: CircularProgressIndicator(color: Colors.white),
                );
              }

              if (snapshot.hasError) {
                return _ErrorState(
                  message: snapshot.error.toString(),
                  onRetry: _retry,
                );
              }

              final reels = snapshot.data;
              if (reels == null || reels.isEmpty) {
                return _EmptyState(onUpload: _openUpload);
              }

              _maybeJumpToInitialReel(reels);

              return PageView.builder(
                controller: _pageController,
                scrollDirection: Axis.vertical,
                itemCount: reels.length,
                onPageChanged: (index) {
                  setState(() => _currentIndex = index);
                },
                itemBuilder: (context, index) {
                  final reel = reels[index];
                  return ReelItem(
                    key: ValueKey(reel.id),
                    reel: reel,
                    isActive: index == _currentIndex,
                  );
                },
              );
            },
          ),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: spacing / 2),
              child: Row(
                children: [
                  if (widget.showBackButton)
                    IconButton(
                      icon: const Icon(Icons.arrow_back, color: Colors.white),
                      onPressed: () => Navigator.pop(context),
                    )
                  else
                    const SizedBox(width: 48),
                  const Expanded(
                    child: Text(
                      'Reels',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  IconButton(
                    icon: const Icon(
                      Icons.video_call_outlined,
                      color: Colors.white,
                    ),
                    tooltip: 'Create a reel',
                    onPressed: _openUpload,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState({required this.onUpload});

  final VoidCallback onUpload;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(spacing * 2),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.video_library_outlined,
              color: Colors.white70,
              size: 64,
            ),
            const SizedBox(height: spacing),
            const Text(
              'No reels yet',
              style: TextStyle(
                color: Colors.white,
                fontSize: 20,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: spacing / 2),
            const Text(
              'Upload a video to share it with everyone.',
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.white70),
            ),
            const SizedBox(height: spacing * 2),
            ElevatedButton.icon(
              onPressed: onUpload,
              icon: const Icon(Icons.add),
              label: const Text('Create reel'),
            ),
          ],
        ),
      ),
    );
  }
}

class _ErrorState extends StatelessWidget {
  const _ErrorState({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final isNetworkError = message.contains('Failed to fetch') ||
        message.contains('SocketException') ||
        message.contains('Connection refused') ||
        message.contains('ClientException');
    final display = isNetworkError
        ? "Couldn't reach the server.\n\n"
            "Start the backend with:\n"
            "cd server && npm install && npm run db:init && npm run dev"
        : message;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(spacing * 2),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.cloud_off, color: Colors.white70, size: 56),
            const SizedBox(height: spacing),
            Text(
              display,
              textAlign: TextAlign.center,
              style: const TextStyle(color: Colors.white70),
            ),
            const SizedBox(height: spacing),
            ElevatedButton(
              onPressed: onRetry,
              child: const Text('Try again'),
            ),
          ],
        ),
      ),
    );
  }
}
