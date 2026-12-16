import 'package:firebase_auth/firebase_auth.dart';
import 'package:insta_clone/models/user_model.dart';
import 'package:insta_clone/services/api_client.dart';

/// Profiles are stored in the self-hosted PostgreSQL database.
class ProfileService {
  String? get _currentUserId => FirebaseAuth.instance.currentUser?.uid;

  Stream<UserModel> getProfile(String userId) {
    return ApiClient.poll(() => _fetchProfile(userId));
  }

  Future<UserModel> _fetchProfile(String userId) async {
    try {
      final raw = await ApiClient.get('/api/profile/$userId');
      return UserModel.fromJson(Map<String, dynamic>.from(raw as Map));
    } on ApiException catch (e) {
      if (e.statusCode == 404) {
        if (userId == _currentUserId) {
          return _createDefaultProfile(userId);
        }
        return _placeholder(userId);
      }
      rethrow;
    }
  }

  Future<UserModel> _createDefaultProfile(String userId) async {
    final email = FirebaseAuth.instance.currentUser?.email ?? '';
    final base = email.contains('@') ? email.split('@').first : 'user';
    final fallback = base.trim().isEmpty ? 'user' : base.trim();

    final raw = await ApiClient.post(
      '/api/profile',
      body: <String, dynamic>{
        'username': '${fallback}_${userId.substring(0, 6)}'.toLowerCase(),
        'name': fallback,
      },
    );
    return UserModel.fromJson(Map<String, dynamic>.from(raw as Map));
  }

  UserModel _placeholder(String userId) {
    return UserModel(
      id: userId,
      username: 'unknown',
      name: 'Unknown user',
      followers: const <String>[],
      following: const <String>[],
      savedPosts: const <String>[],
      avatar: '',
    );
  }

  /// Get User profile as a Future.
  Future<UserModel> getRealtimeUser(String userId) {
    return getProfile(userId).first;
  }

  Stream<List<UserModel>> get allUsers {
    return ApiClient.poll(() async {
      final raw = await ApiClient.get('/api/profiles');
      return (raw as List)
          .map((item) =>
              UserModel.fromJson(Map<String, dynamic>.from(item as Map)))
          .toList();
    });
  }

  /// Create the user's profile after registering.
  Future<void> createProfile(Map<String, dynamic> profileData) async {
    await ApiClient.post(
      '/api/profile',
      body: <String, dynamic>{
        'username': profileData['username'] ?? '',
        'name': profileData['name'] ?? '',
        'avatar': profileData['avatar'] ?? '',
        'bio': profileData['bio'] ?? '',
        'website': profileData['website'] ?? '',
      },
    );
  }

  Future<void> updateProfile({
    required Map<String, dynamic> updatedProfile,
    required String userId,
  }) async {
    await ApiClient.patch('/api/profile/$userId', body: updatedProfile);
  }

  Future<void> followUser(String userId) async {
    await ApiClient.post('/api/profile/$userId/follow');
  }

  Future<void> unfollowUser(String userId) async {
    await ApiClient.delete('/api/profile/$userId/follow');
  }

  Future<void> handleBookmark(String postId) async {
    await ApiClient.post('/api/posts/$postId/bookmark');
  }
}
