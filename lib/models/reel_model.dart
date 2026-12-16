import 'package:insta_clone/models/display_user_model.dart';

/// A single Reel returned by the self-hosted backend.
class ReelModel {
  ReelModel({
    required this.id,
    required this.videoUrl,
    required this.thumbnailUrl,
    required this.caption,
    required this.shares,
    required this.createdAt,
    required this.userId,
    this.user,
    this.originalUser,
    this.repostOf,
    required this.likes,
  });

  String id;
  String videoUrl;
  String thumbnailUrl;
  String caption;
  int shares;
  DateTime createdAt;
  String userId;
  DisplayUserModel? user;
  DisplayUserModel? originalUser;
  String? repostOf;
  List<String> likes;

  bool get isRepost => repostOf != null;

  factory ReelModel.fromJson(Map<String, dynamic> json) {
    return ReelModel(
      id: json['id']?.toString() ?? '',
      videoUrl: json['videoUrl']?.toString() ?? '',
      thumbnailUrl: json['thumbnailUrl']?.toString() ?? '',
      caption: json['caption']?.toString() ?? '',
      shares: _asInt(json['shares']),
      createdAt: DateTime.tryParse(json['createdAt']?.toString() ?? '') ??
          DateTime.now(),
      userId: json['userId']?.toString() ?? '',
      user: _asDisplayUser(json['user']),
      originalUser: _asDisplayUser(json['originalUser']),
      repostOf: json['repostOf']?.toString(),
      likes: json['likes'] == null
          ? <String>[]
          : List<String>.from(
              (json['likes'] as List).map((item) => item.toString()),
            ),
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'videoUrl': videoUrl,
        'thumbnailUrl': thumbnailUrl,
        'caption': caption,
        'shares': shares,
        'createdAt': createdAt.toIso8601String(),
        'userId': userId,
        'user': user?.toJson(),
        'originalUser': originalUser?.toJson(),
        'repostOf': repostOf,
        'likes': List<dynamic>.from(likes.map((item) => item)),
      };

  static int _asInt(dynamic value) {
    if (value is num) return value.toInt();
    return int.tryParse(value?.toString() ?? '') ?? 0;
  }

  static DisplayUserModel? _asDisplayUser(dynamic value) {
    if (value is Map) {
      return DisplayUserModel.fromJson(Map<String, dynamic>.from(value));
    }
    return null;
  }
}
