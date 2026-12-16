import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:insta_clone/services/cloud_storage.dart';
import 'package:insta_clone/services/reel_service.dart';
import 'package:insta_clone/utils/colors.dart';
import 'package:insta_clone/utils/constants.dart';
import 'package:insta_clone/utils/show_loading_modal.dart';
import 'package:insta_clone/widgets/local_image_preview.dart';

class UploadReelScreen extends StatefulWidget {
  const UploadReelScreen({Key? key}) : super(key: key);

  static const routeName = '/upload-reel';

  @override
  State<UploadReelScreen> createState() => _UploadReelScreenState();
}

class _UploadReelScreenState extends State<UploadReelScreen> {
  final _captionController = TextEditingController();
  XFile? _videoFile;
  XFile? _thumbnailFile;
  bool _uploading = false;

  @override
  void dispose() {
    _captionController.dispose();
    super.dispose();
  }

  Future<void> _pickVideo() async {
    final picked = await ImagePicker().pickVideo(
      source: ImageSource.gallery,
      maxDuration: const Duration(minutes: 3),
    );
    if (picked == null || !mounted) return;
    setState(() => _videoFile = picked);
  }

  Future<void> _pickThumbnail() async {
    final picked = await ImagePicker().pickImage(source: ImageSource.gallery);
    if (picked == null || !mounted) return;
    setState(() => _thumbnailFile = picked);
  }

  Future<void> _publish() async {
    final video = _videoFile;
    if (video == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Choose a video first.')),
      );
      return;
    }
    if (_uploading) return;

    setState(() => _uploading = true);
    showLoadingModal(message: 'Uploading reel');

    final rootMessenger = ScaffoldMessenger.of(navigatorKey.currentContext!);
    String error = '';

    try {
      final videoPath = await CloudStorage().uploadImagetoCloud(
        file: video,
        folder: 'reels',
      );

      if (videoPath == 'error') {
        error = 'Video upload failed. Check that the server is running.';
      } else {
        String thumbnailPath = '';
        if (_thumbnailFile != null) {
          final uploadedThumb = await CloudStorage().uploadImagetoCloud(
            file: _thumbnailFile!,
            folder: 'reels',
          );
          if (uploadedThumb != 'error') thumbnailPath = uploadedThumb;
        }

        await ReelService().newReel(
          videoUrl: videoPath,
          thumbnailUrl: thumbnailPath,
          caption: _captionController.text.trim(),
        );
      }
    } catch (e) {
      error = 'Could not publish the reel. $e';
    }

    if (!mounted) return;

    // Close the loading dialog (it lives on the root navigator).
    Navigator.of(context, rootNavigator: true).pop();

    if (error.isEmpty) {
      rootMessenger.showSnackBar(
        const SnackBar(content: Text('Reel published')),
      );
      Navigator.of(context).pop();
      return;
    }

    setState(() => _uploading = false);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(error)),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('New reel'),
        actions: [
          IconButton(
            icon: const Icon(Icons.done),
            onPressed: _uploading ? null : _publish,
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(
          vertical: spacing,
          horizontal: spacing * 1.25,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (_videoFile == null)
              _PickBox(
                icon: Icons.video_library_outlined,
                title: 'Choose a video',
                subtitle: 'MP4, MOV or WebM up to 3 minutes',
                onTap: _pickVideo,
              )
            else
              _SelectedVideo(
                file: _videoFile!,
                onReplace: _pickVideo,
                onRemove: () => setState(() => _videoFile = null),
              ),
            const SizedBox(height: spacing * 2),
            Text(
              'Cover photo (optional)',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: spacing / 2),
            if (_thumbnailFile == null)
              _PickBox(
                icon: Icons.image_outlined,
                title: 'Choose a cover',
                subtitle: 'A nice thumbnail makes your reel stand out',
                height: 120,
                onTap: _pickThumbnail,
              )
            else
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  LocalImagePreview(
                    file: _thumbnailFile!,
                    width: double.infinity,
                    height: 180,
                    borderRadius: BorderRadius.circular(spacing),
                  ),
                  const SizedBox(height: spacing / 2),
                  Row(
                    children: [
                      TextButton(
                        onPressed: _pickThumbnail,
                        child: const Text('Change cover'),
                      ),
                      TextButton(
                        onPressed: () => setState(() => _thumbnailFile = null),
                        child: const Text('Remove'),
                      ),
                    ],
                  ),
                ],
              ),
            const SizedBox(height: spacing * 2),
            TextField(
              minLines: 3,
              maxLines: 6,
              controller: _captionController,
              decoration: textFieldDecoration.copyWith(
                labelText: 'Caption',
                hintText: 'Write a caption...',
              ),
            ),
            const SizedBox(height: spacing * 2),
            ElevatedButton.icon(
              onPressed: _uploading ? null : _publish,
              icon: const Icon(Icons.publish),
              label: const Padding(
                padding: EdgeInsets.symmetric(vertical: spacing),
                child: Text('Share reel'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PickBox extends StatelessWidget {
  const _PickBox({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
    this.height = 200,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;
  final double height;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(spacing),
      child: Container(
        height: height,
        decoration: BoxDecoration(
          color: surfaceColor,
          borderRadius: BorderRadius.circular(spacing),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 42, color: textSecondary),
            const SizedBox(height: spacing / 2),
            Text(title, style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: spacing / 4),
            Text(
              subtitle,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ),
      ),
    );
  }
}

class _SelectedVideo extends StatelessWidget {
  const _SelectedVideo({
    required this.file,
    required this.onReplace,
    required this.onRemove,
  });

  final XFile file;
  final VoidCallback onReplace;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 200,
      decoration: BoxDecoration(
        color: surfaceColor,
        borderRadius: BorderRadius.circular(spacing),
      ),
      padding: const EdgeInsets.all(spacing),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.movie_creation_outlined, size: 52),
          const SizedBox(height: spacing / 2),
          Text(
            file.name.isEmpty ? 'Selected video' : file.name,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: spacing / 2),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              TextButton(
                onPressed: onReplace,
                child: const Text('Change video'),
              ),
              TextButton(
                onPressed: onRemove,
                child: const Text('Remove'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
