import 'package:image_picker/image_picker.dart';
import 'package:insta_clone/providers/image_upload_provider.dart';
import 'package:insta_clone/utils/constants.dart';
import 'package:provider/provider.dart';

Future<void> selectGalleryImage() async {
  final provider = Provider.of<ImageUploadProvider>(
    navigatorKey.currentContext!,
    listen: false,
  );

  final image = await ImagePicker().pickImage(source: ImageSource.gallery);
  if (image == null) return;
  provider.setImageFile(image);
}
