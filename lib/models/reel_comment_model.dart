import 'package:insta_clone/models/display_user_model.dart';

/// A comment on a Reel.
class ReelCommentModel {
  ReelCommentModel({
    required this.id,
    required this.text,
    required this.reelId,
    required this.userId,
    required this.createdAt,
    required this.editedAt,
    this.user,
  });

  String id;
  String text;
  String reelId;
  String userId;
  DateTime createdAt;
  DateTime editedAt;
  DisplayUserModel? user;

  bool get isEdited => editedAt.difference(createdAt).inSeconds.abs() > 1;

  factory ReelCommentModel.fromJson(Map<String, dynamic> json) {
    final createdAt = DateTime.tryParse(json['createdAt']?.toString() ?? '') ??
        DateTime.now();
    final editedAt =
        DateTime.tryParse(json['editedAt']?.toString() ?? '') ?? createdAt;

    return ReelCommentModel(
      id: json['id']?.toString() ?? '',
      text: json['text']?.toString() ?? '',
      reelId: json['reelId']?.toString() ?? '',
      userId: json['userId']?.toString() ?? '',
      createdAt: createdAt,
      editedAt: editedAt,
      user: json['user'] is Map
          ? DisplayUserModel.fromJson(
              Map<String, dynamic>.from(json['user'] as Map),
            )
          : null,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'text': text,
        'reelId': reelId,
        'userId': userId,
        'createdAt': createdAt.toIso8601String(),
        'editedAt': editedAt.toIso8601String(),
        'user': user?.toJson(),
      };
}
