// Unit tests for the models and helpers that talk to the self-hosted backend.
// These avoid Firebase so they run in a plain `flutter test` environment.

import 'package:flutter_test/flutter_test.dart';
import 'package:insta_clone/models/display_user_model.dart';
import 'package:insta_clone/models/reel_comment_model.dart';
import 'package:insta_clone/models/reel_model.dart';
import 'package:insta_clone/utils/api_config.dart';

void main() {
  group('DisplayUserModel', () {
    test('falls back to empty strings when fields are missing', () {
      final user = DisplayUserModel.fromJson(const {});

      expect(user.username, '');
      expect(user.avatar, '');
    });

    test('round-trips through JSON', () {
      final user = DisplayUserModel.fromJson(const {
        'username': 'alice',
        'avatar': '/uploads/avatars/alice.jpg',
      });

      expect(user.username, 'alice');
      expect(user.avatar, '/uploads/avatars/alice.jpg');
      expect(user.toJson(), {
        'username': 'alice',
        'avatar': '/uploads/avatars/alice.jpg',
      });
    });
  });

  group('ReelModel', () {
    test('parses a reel with nested users, likes and repost data', () {
      final reel = ReelModel.fromJson({
        'id': 'reel-1',
        'videoUrl': 'http://localhost:4000/uploads/reels/video.mp4',
        'thumbnailUrl': '/uploads/reels/thumb.jpg',
        'caption': 'A test reel',
        'shares': '3',
        'createdAt': '2026-01-02T03:04:05.000Z',
        'userId': 'user-1',
        'likes': ['user-2', 'user-3'],
        'repostOf': 'reel-0',
        'user': {'username': 'alice', 'avatar': '/uploads/avatars/alice.jpg'},
        'originalUser': {'username': 'bob', 'avatar': ''},
      });

      expect(reel.id, 'reel-1');
      expect(reel.shares, 3);
      expect(reel.likes, ['user-2', 'user-3']);
      expect(reel.isRepost, isTrue);
      expect(reel.user?.username, 'alice');
      expect(reel.originalUser?.username, 'bob');
      expect(reel.createdAt.toUtc().year, 2026);
    });

    test('defaults safely on an empty payload', () {
      final reel = ReelModel.fromJson(const {});

      expect(reel.id, '');
      expect(reel.videoUrl, '');
      expect(reel.shares, 0);
      expect(reel.likes, isEmpty);
      expect(reel.isRepost, isFalse);
      expect(reel.user, isNull);
    });
  });

  group('ReelCommentModel', () {
    test('parses a comment with an author', () {
      final comment = ReelCommentModel.fromJson({
        'id': 'comment-1',
        'text': 'Nice one',
        'reelId': 'reel-1',
        'userId': 'user-2',
        'createdAt': '2026-01-02T03:04:05.000Z',
        'editedAt': '2026-01-02T03:04:05.000Z',
        'user': {'username': 'bob', 'avatar': ''},
      });

      expect(comment.text, 'Nice one');
      expect(comment.user?.username, 'bob');
      expect(comment.isEdited, isFalse);
    });

    test('treats a missing editedAt as not edited', () {
      final comment = ReelCommentModel.fromJson({
        'createdAt': '2026-01-02T03:04:05.000Z',
      });

      expect(comment.isEdited, isFalse);
    });
  });

  group('ApiConfig.resolve', () {
    test('keeps empty values empty', () {
      expect(ApiConfig.resolve(''), '');
    });

    test('leaves absolute and data URLs untouched', () {
      const absolute = 'https://cdn.example.com/a.jpg';
      const data = 'data:image/png;base64,AAAA';

      expect(ApiConfig.resolve(absolute), absolute);
      expect(ApiConfig.resolve(data), data);
    });

    test('prefixes relative upload paths with the API base URL', () {
      final resolved = ApiConfig.resolve('/uploads/posts/a.jpg');

      expect(resolved, startsWith(ApiConfig.baseUrl));
      expect(resolved, endsWith('/uploads/posts/a.jpg'));
    });
  });
}
