import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

class CoordinateUtils {
  static Offset getRelativeCoordinates(Offset localPosition, Size imageSize) {
    double xRel = (localPosition.dx / imageSize.width).clamp(0.0, 1.0);
    double yRel = (localPosition.dy / imageSize.height).clamp(0.0, 1.0);
    return Offset(xRel, yRel);
  }

  static Offset getAbsoluteCoordinates(
    Offset relativePosition,
    Size imageSize,
  ) {
    double xAbs = relativePosition.dx * imageSize.width;
    double yAbs = relativePosition.dy * imageSize.height;
    return Offset(xAbs, yAbs);
  }
}

class ImageUtils {
  static final ImagePicker _picker = ImagePicker();

  static Future<String?> takePhoto() {
    return _pickImage(ImageSource.camera);
  }

  static Future<String?> pickImageFromGallery() {
    return _pickImage(ImageSource.gallery);
  }

  static Future<String?> _pickImage(ImageSource source) async {
    final image = await _picker.pickImage(
      source: source,
      imageQuality: 85,
      maxWidth: 1600,
    );

    if (image == null) {
      return null;
    }

    final bytes = await image.readAsBytes();
    return base64Encode(bytes);
  }
}
