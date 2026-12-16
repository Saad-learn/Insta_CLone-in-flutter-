import 'package:flutter/material.dart';
import 'package:insta_clone/models/reel_comment_model.dart';
import 'package:insta_clone/models/reel_model.dart';
import 'package:insta_clone/services/api_client.dart';
import 'package:insta_clone/services/auth_service.dart';
import 'package:insta_clone/services/reel_service.dart';
import 'package:insta_clone/utils/colors.dart';
import 'package:insta_clone/utils/constants.dart';
import 'package:insta_clone/utils/format_date.dart';
import 'package:insta_clone/utils/view_profile.dart';
import 'package:insta_clone/widgets/cached_circle_avatar.dart';

class ReelCommentsScreen extends StatefulWidget {
  const ReelCommentsScreen({Key? key, required this.reel}) : super(key: key);

  static const routeName = '/reel-comments';

  final ReelModel reel;

  @override
  State<ReelCommentsScreen> createState() => _ReelCommentsScreenState();
}

class _ReelCommentsScreenState extends State<ReelCommentsScreen> {
  final _controller = TextEditingController();
  late Stream<List<ReelCommentModel>> _stream;
  bool _sending = false;

  @override
  void initState() {
    super.initState();
    _stream = ReelService().reelComments(widget.reel.id);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    final text = _controller.text.trim();
    if (text.isEmpty || _sending) return;

    setState(() => _sending = true);
    try {
      await ReelService().addReelComment(text, widget.reel.id);
      _controller.clear();
    } catch (error) {
      if (mounted) {
        _showMessage(
          error is ApiException ? error.message : 'Could not add the comment.',
        );
      }
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  Future<void> _editComment(ReelCommentModel comment) async {
    final controller = TextEditingController(text: comment.text);
    final updatedText = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Edit comment'),
        content: TextField(
          controller: controller,
          autofocus: true,
          minLines: 1,
          maxLines: 5,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () =>
                Navigator.pop(dialogContext, controller.text.trim()),
            child: const Text('Save'),
          ),
        ],
      ),
    );
    controller.dispose();

    if (updatedText == null || updatedText.isEmpty) return;

    try {
      await ReelService().updateReelComment(
        commentId: comment.id,
        text: updatedText,
      );
    } catch (error) {
      if (mounted) {
        _showMessage(
          error is ApiException
              ? error.message
              : 'Could not update the comment.',
        );
      }
    }
  }

  Future<void> _deleteComment(ReelCommentModel comment) async {
    try {
      await ReelService().deleteReelComment(comment.id);
    } catch (error) {
      if (mounted) {
        _showMessage(
          error is ApiException
              ? error.message
              : 'Could not delete the comment.',
        );
      }
    }
  }

  void _openCommentMenu(ReelCommentModel comment) {
    showModalBottomSheet(
      context: context,
      backgroundColor: surfaceColor,
      builder: (sheetContext) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.edit),
              title: const Text('Edit'),
              onTap: () {
                Navigator.pop(sheetContext);
                _editComment(comment);
              },
            ),
            ListTile(
              leading: const Icon(Icons.delete_outline),
              title: const Text('Delete'),
              onTap: () {
                Navigator.pop(sheetContext);
                _deleteComment(comment);
              },
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Comments')),
      body: Column(
        children: [
          Expanded(
            child: StreamBuilder<List<ReelCommentModel>>(
              stream: _stream,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }

                if (snapshot.hasError) {
                  return Center(
                    child: Padding(
                      padding: const EdgeInsets.all(spacing * 2),
                      child: Text(
                        snapshot.error.toString(),
                        textAlign: TextAlign.center,
                      ),
                    ),
                  );
                }

                final comments = snapshot.data;
                if (comments == null || comments.isEmpty) {
                  return const Center(
                    child: Text('No comments yet. Be the first!'),
                  );
                }

                return ListView.builder(
                  padding: const EdgeInsets.symmetric(
                    horizontal: spacing,
                    vertical: spacing,
                  ),
                  itemCount: comments.length,
                  itemBuilder: (context, index) {
                    return _CommentItem(
                      comment: comments[index],
                      onMenu: () => _openCommentMenu(comments[index]),
                    );
                  },
                );
              },
            ),
          ),
          _CommentInput(
            controller: _controller,
            sending: _sending,
            onSend: _send,
          ),
        ],
      ),
    );
  }
}

class _CommentItem extends StatelessWidget {
  const _CommentItem({required this.comment, required this.onMenu});

  final ReelCommentModel comment;
  final VoidCallback onMenu;

  @override
  Widget build(BuildContext context) {
    final isMine = comment.userId == AuthService().userId;

    return Padding(
      padding: const EdgeInsets.only(bottom: spacing * 1.5),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CachedCircleAvatar(
            imageUrl: comment.user?.avatar ?? '',
            scale: 2,
          ),
          const SizedBox(width: spacing),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: InkWell(
                        onTap: () => viewProfile(comment.userId),
                        child: Text(
                          comment.user?.username ?? 'unknown',
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                      ),
                    ),
                    Text(
                      formatDateTime(comment.createdAt),
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ),
                const SizedBox(height: spacing / 4),
                Text(
                  comment.text + (comment.isEdited ? '  (edited)' : ''),
                ),
              ],
            ),
          ),
          if (isMine)
            IconButton(
              icon: const Icon(Icons.more_vert, size: 16),
              onPressed: onMenu,
            ),
        ],
      ),
    );
  }
}

class _CommentInput extends StatelessWidget {
  const _CommentInput({
    required this.controller,
    required this.sending,
    required this.onSend,
  });

  final TextEditingController controller;
  final bool sending;
  final VoidCallback onSend;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: spacing,
          vertical: spacing / 2,
        ),
        decoration: const BoxDecoration(
          color: surfaceColor,
          border: Border(top: BorderSide(color: Colors.black26)),
        ),
        child: Row(
          children: [
            Expanded(
              child: TextField(
                controller: controller,
                textInputAction: TextInputAction.send,
                onSubmitted: (_) => onSend(),
                decoration: const InputDecoration(
                  hintText: 'Add a comment...',
                  border: InputBorder.none,
                ),
              ),
            ),
            if (sending)
              const Padding(
                padding: EdgeInsets.all(12),
                child: SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
              )
            else
              IconButton(
                icon: const Icon(Icons.send),
                onPressed: onSend,
              ),
          ],
        ),
      ),
    );
  }
}
