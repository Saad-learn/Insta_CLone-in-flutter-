import 'package:flutter/material.dart';
import 'package:insta_clone/models/post_model.dart';
import 'package:insta_clone/screens/upload_post_screen.dart';
import 'package:insta_clone/services/auth_service.dart';
import 'package:insta_clone/services/post_service.dart';
import 'package:insta_clone/widgets/future_post.dart';

class FeedScreen extends StatelessWidget {
  const FeedScreen({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          "InstaClone",
          style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                fontFamily: "InstaFont",
              ),
        ),
        centerTitle: true,
        leading: IconButton(
          onPressed: () {},
          icon: const Icon(
            Icons.camera_alt_outlined,
          ),
        ),
        actions: [
          IconButton(
            icon: const ImageIcon(
              AssetImage("assets/icons/add_icon.png"),
              size: 20,
            ),
            onPressed: () {
              Navigator.pushNamed(
                context,
                UploadPostScreen.routeName,
              );
            },
          ),
        ],
      ),
      body: const _FeedList(),
    );
  }
}

class _FeedList extends StatelessWidget {
  const _FeedList({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<Future<PostModel>>>(
      stream: PostService().feed(AuthService().currentUser),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(
            child: CircularProgressIndicator(),
          );
        }

        if (snapshot.hasError) {
          final error = snapshot.error.toString();

          final isNetworkError = error.contains('Failed to fetch') ||
              error.contains('SocketException') ||
              error.contains('Connection refused') ||
              error.contains('ClientException');

          return Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    isNetworkError
                        ? "Couldn't reach the server.\n\n"
                            "Make sure the backend is running:\n"
                            "cd server && npm install && npm run db:init && npm run dev\n\n"
                            "Then refresh this page."
                        : error,
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ),
          );
        }

        final data = snapshot.data;
        if (data == null || data.isEmpty) {
          return const Center(
            child: Text(
              "Nothing to show yet.\nFollow people or create a post.",
              textAlign: TextAlign.center,
            ),
          );
        }

        return SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          child: Column(
            children: data.map((post) {
              return FuturePost(post: post);
            }).toList(),
          ),
        );
      },
    );
  }
}
