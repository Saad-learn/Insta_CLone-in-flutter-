import 'package:flutter/foundation.dart';
import 'package:flutter_image_compress/flutter_image_compress.dart';
import 'package:image_picker/image_picker.dart';

Future<XFile> compressImage(XFile file) async {
  if (kIsWeb) return file;
  try {
    final targetPath = '${file.path}_out.jpg';
    final result = await FlutterImageCompress.compressAndGetFile(
      file.path,
      targetPath,
      format: CompressFormat.jpeg,
      quality: 50,
    );
    return result ?? file;
  } catch (_) {
    return file;
  }
}
