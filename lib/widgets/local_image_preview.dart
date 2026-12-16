import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:insta_clone/utils/colors.dart';

/// Shows an image that was just picked from the device.
///
/// `XFile.path` is a local filesystem path on mobile, not a URL, so
/// `Image.network`/`NetworkImage` cannot render it. Reading the bytes and using
/// `Image.memory` works on every platform, including the web.
class LocalImagePreview extends StatefulWidget {
  const LocalImagePreview({
    Key? key,
    required this.file,
    this.width,
    this.height,
    this.fit = BoxFit.cover,
    this.borderRadius,
  }) : super(key: key);

  final XFile file;
  final double? width;
  final double? height;
  final BoxFit fit;
  final BorderRadius? borderRadius;

  @override
  State<LocalImagePreview> createState() => _LocalImagePreviewState();
}

class _LocalImagePreviewState extends State<LocalImagePreview> {
  late Future<Uint8List> _bytes;

  @override
  void initState() {
    super.initState();
    _bytes = widget.file.readAsBytes();
  }

  @override
  void didUpdateWidget(covariant LocalImagePreview oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.file.path != widget.file.path) {
      _bytes = widget.file.readAsBytes();
    }
  }

  @override
  Widget build(BuildContext context) {
    Widget preview = FutureBuilder<Uint8List>(
      future: _bytes,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return _placeholder(const CircularProgressIndicator(strokeWidth: 2));
        }
        if (snapshot.hasError || snapshot.data == null) {
          return _placeholder(const Icon(Icons.broken_image_outlined));
        }
        return Image.memory(
          snapshot.data!,
          width: widget.width,
          height: widget.height,
          fit: widget.fit,
        );
      },
    );

    final radius = widget.borderRadius;
    if (radius != null) {
      preview = ClipRRect(borderRadius: radius, child: preview);
    }

    return preview;
  }

  Widget _placeholder(Widget child) {
    return Container(
      width: widget.width,
      height: widget.height,
      color: surfaceColor,
      alignment: Alignment.center,
      child: child,
    );
  }
}
