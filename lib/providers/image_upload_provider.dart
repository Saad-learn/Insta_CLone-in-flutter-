import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

class ImageUploadProvider with ChangeNotifier {
  XFile? _imageFile;

  XFile? get imageFile => _imageFile;

  void setImageFile(XFile? file) {
    _imageFile = file;
    notifyListeners();
  }

  void clearImageFile() {
    _imageFile = null;
    notifyListeners();
  }
}
