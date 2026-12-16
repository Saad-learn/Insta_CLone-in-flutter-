import 'package:flutter/material.dart';
import 'package:insta_clone/models/post_model.dart';
import 'package:insta_clone/services/post_service.dart';
import 'package:insta_clone/utils/constants.dart';
import 'package:insta_clone/widgets/post_item.dart';

class SinglePostScreen extends StatelessWidget {
  final String postId;
  const SinglePostScreen({Key? key, required this.postId}) : super(key: key);

  static const routeName = '/single-post';

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Post"),
      ),
      body: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.symmetric(
            vertical: spacing,
          ),
          child: StreamBuilder<PostModel>(
            stream: PostService().getSinglePost(postId),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting &&
                  snapshot.data == null) {
                return const Padding(
                  padding: EdgeInsets.all(spacing * 2),
                  child: Center(child: CircularProgressIndicator()),
                );
              }

              if (snapshot.hasError) {
                return Padding(
                  padding: const EdgeInsets.all(spacing * 2),
                  child: Center(child: Text(snapshot.error.toString())),
                );
              }

              final post = snapshot.data;
              if (post == null) return const SizedBox();

              return PostItem(post: post);
            },
          ),
        ),
      ),
    );
  }
}
