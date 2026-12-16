import 'package:insta_clone/models/post_model.dart';
import 'package:insta_clone/models/user_model.dart';
import 'package:insta_clone/services/api_client.dart';
import 'package:insta_clone/services/auth_service.dart';
import 'package:insta_clone/services/profile_service.dart';

/// Posts are stored in the self-hosted PostgreSQL database.
class PostService {
  Future<List<Future<PostModel>>> _fetchFeed() async {
    final raw = await ApiClient.get('/api/feed');
    return _toPostFutures(raw as List);
  }

  Future<List<Future<PostModel>>> _fetchUserPosts(String userId) async {
    final raw = await ApiClient.get(
      '/api/posts',
      query: <String, String>{'userId': userId},
    );
    return _toPostFutures(raw as List);
  }

  List<Future<PostModel>> _toPostFutures(List raw) {
    return raw
        .map((item) => Future<PostModel>.value(
              PostModel.fromJson(Map<String, dynamic>.from(item as Map)),
            ))
        .toList();
  }

  /// Feed: my posts plus the people I follow.
  Stream<List<Future<PostModel>>> feed(Future<UserModel> user) async* {
    // Wait for the profile so a missing profile is created before reading.
    await user;
    yield* ApiClient.poll(_fetchFeed);
  }

  Stream<List<Future<PostModel>>> userPosts(String userId) {
    return ApiClient.poll(() => _fetchUserPosts(userId));
  }

  Stream<int> userPostsCount(String userId) {
    return ApiClient.poll(() async {
      final raw = await ApiClient.get(
        '/api/posts/count',
        query: <String, String>{'userId': userId},
      );
      final map = Map<String, dynamic>.from(raw as Map);
      return (map['count'] as num?)?.toInt() ?? 0;
    });
  }

  Future<void> newPost(Map<String, dynamic> postInput) async {
    await ApiClient.post(
      '/api/posts',
      body: <String, dynamic>{
        'imageUrl': postInput['imageUrl'],
        'caption': postInput['caption'] ?? '',
        'location': postInput['location'] ?? '',
      },
    );
  }

  Stream<PostModel> getSinglePost(String postId) {
    return ApiClient.poll(() async {
      final raw = await ApiClient.get('/api/posts/$postId');
      return PostModel.fromJson(Map<String, dynamic>.from(raw as Map));
    });
  }

  Future<void> likePost({required PostModel post}) async {
    await ApiClient.post('/api/posts/${post.id}/like');
  }

  Future<List<String>> userSavedPosts() async {
    final currentUser =
        await ProfileService().getRealtimeUser(AuthService().userId!);
    return currentUser.savedPosts;
  }

  Future<void> deletePost(String postId) async {
    await ApiClient.delete('/api/posts/$postId');
  }

  Future<void> updatePost({
    required Map<String, dynamic> updatedPostJson,
    required String postId,
  }) async {
    await ApiClient.patch('/api/posts/$postId', body: updatedPostJson);
  }
}
