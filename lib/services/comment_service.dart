import 'package:insta_clone/models/comment_model.dart';
import 'package:insta_clone/services/api_client.dart';

/// Comments are stored in the self-hosted PostgreSQL database.
class CommentService {
  Stream<List<Future<CommentModel>>> getPostComments(String postId) {
    return ApiClient.poll(() async {
      final raw = await ApiClient.get('/api/posts/$postId/comments');
      return (raw as List)
          .map((item) => Future<CommentModel>.value(
                CommentModel.fromJson(Map<String, dynamic>.from(item as Map)),
              ))
          .toList();
    });
  }

  Future<void> addComment(String text, String postId) async {
    await ApiClient.post(
      '/api/posts/$postId/comments',
      body: <String, dynamic>{'text': text},
    );
  }

  Future<void> deleteComment(String commentId) async {
    await ApiClient.delete('/api/comments/$commentId');
  }

  Future<void> updateComment({
    required String commentId,
    required String text,
  }) async {
    await ApiClient.patch(
      '/api/comments/$commentId',
      body: <String, dynamic>{'text': text},
    );
  }
}
