import 'package:flutter/foundation.dart';
import 'package:image_picker/image_picker.dart';
import 'package:insta_clone/services/api_client.dart';
import 'package:insta_clone/utils/compress_image.dart';

/// Uploads media to the self-hosted Node.js + PostgreSQL backend.
///
/// The name is kept for backwards compatibility with the screens that already
/// call it. It no longer requires Firebase Storage (which needs a paid plan).
class CloudStorage {
  Future<String> uploadImagetoCloud({
    required XFile file,
    required String folder,
  }) async {
    try {
      final uploadFile = _isImage(file) ? await compressImage(file) : file;
      return await ApiClient.uploadFile(uploadFile, folder: folder);
    } on ApiException catch (e) {
      if (kDebugMode) {
        print('Upload failed: ${e.message}');
      }
      return 'error';
    } catch (e) {
      if (kDebugMode) {
        print('Upload failed: $e');
      }
      return 'error';
    }
  }

  bool _isImage(XFile file) {
    final mime = file.mimeType ?? '';
    if (mime.startsWith('video/')) return false;
    if (mime.startsWith('image/')) return true;

    final lower = file.name.toLowerCase();
    const videos = ['.mp4', '.mov', '.m4v', '.webm', '.mkv', '.avi'];
    for (final extension in videos) {
      if (lower.endsWith(extension)) return false;
    }
    return true;
  }
}
