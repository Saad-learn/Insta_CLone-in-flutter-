import 'package:insta_clone/models/reel_comment_model.dart';
import 'package:insta_clone/models/reel_model.dart';
import 'package:insta_clone/services/api_client.dart';

/// Reels are stored in the self-hosted PostgreSQL database and their video
/// files live on the server's disk (served from `/uploads/...`).
class ReelService {
  Stream<List<ReelModel>> reels() {
    return ApiClient.poll(() => _fetchReels());
  }

  Stream<List<ReelModel>> userReels(String userId) {
    return ApiClient.poll(() => _fetchReels(userId: userId));
  }

  Future<List<ReelModel>> _fetchReels({String? userId}) async {
    final raw = await ApiClient.get(
      '/api/reels',
      query: userId == null ? null : <String, String>{'userId': userId},
    );

    return (raw as List)
        .map(
          (item) => ReelModel.fromJson(
            Map<String, dynamic>.from(item as Map),
          ),
        )
        .toList();
  }

  Stream<ReelModel> getSingleReel(String reelId) {
    return ApiClient.poll(() async {
      final raw = await ApiClient.get('/api/reels/$reelId');
      return ReelModel.fromJson(Map<String, dynamic>.from(raw as Map));
    });
  }

  Future<void> newReel({
    required String videoUrl,
    String thumbnailUrl = '',
    String caption = '',
  }) async {
    await ApiClient.post(
      '/api/reels',
      body: <String, dynamic>{
        'videoUrl': videoUrl,
        'thumbnailUrl': thumbnailUrl,
        'caption': caption,
      },
    );
  }

  Future<void> updateReel({
    required String reelId,
    required String caption,
  }) async {
    await ApiClient.patch(
      '/api/reels/$reelId',
      body: <String, dynamic>{'caption': caption},
    );
  }

  Future<void> deleteReel(String reelId) async {
    await ApiClient.delete('/api/reels/$reelId');
  }

  Future<void> likeReel(String reelId) async {
    await ApiClient.post('/api/reels/$reelId/like');
  }

  /// Records a share and returns the new share count.
  Future<int> shareReel(String reelId) async {
    final raw = await ApiClient.post('/api/reels/$reelId/share');
    final map = Map<String, dynamic>.from(raw as Map);
    return (map['shares'] as num?)?.toInt() ?? 0;
  }

  Future<ReelModel> repostReel(String reelId) async {
    final raw = await ApiClient.post('/api/reels/$reelId/repost');
    return ReelModel.fromJson(Map<String, dynamic>.from(raw as Map));
  }

  Stream<List<ReelCommentModel>> reelComments(String reelId) {
    return ApiClient.poll(() async {
      final raw = await ApiClient.get('/api/reels/$reelId/comments');
      return (raw as List)
          .map(
            (item) => ReelCommentModel.fromJson(
              Map<String, dynamic>.from(item as Map),
            ),
          )
          .toList();
    });
  }

  Future<void> addReelComment(String text, String reelId) async {
    await ApiClient.post(
      '/api/reels/$reelId/comments',
      body: <String, dynamic>{'text': text},
    );
  }

  Future<void> updateReelComment({
    required String commentId,
    required String text,
  }) async {
    await ApiClient.patch(
      '/api/reel-comments/$commentId',
      body: <String, dynamic>{'text': text},
    );
  }

  Future<void> deleteReelComment(String commentId) async {
    await ApiClient.delete('/api/reel-comments/$commentId');
  }
}
