import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../../../core/constants.dart';

class ImagePreviewWidget extends StatelessWidget {
  final String imageBase64;
  final VoidCallback onRemove;

  const ImagePreviewWidget({
    super.key,
    required this.imageBase64,
    required this.onRemove,
  });

  @override
  Widget build(BuildContext context) {
    return Stack(
      alignment: Alignment.topRight,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(8.0),
          child: Image.memory(
            base64Decode(imageBase64),
            width: double.infinity,
            height: 150,
            fit: BoxFit.cover,
            errorBuilder: (context, error, stackTrace) {
              return Container(
                height: 150,
                color: Colors.black12,
                alignment: Alignment.center,
                child: const Icon(Icons.broken_image_outlined),
              );
            },
          ),
        ),
        Padding(
          padding: const EdgeInsets.all(4.0),
          child: CircleAvatar(
            backgroundColor: Colors.white,
            radius: 16,
            child: IconButton(
              padding: EdgeInsets.zero,
              icon: const Icon(Icons.close, color: Colors.red, size: 20),
              onPressed: onRemove,
            ),
          ),
        ),
      ],
    );
  }
}

class PhotoCaptureSlot extends StatelessWidget {
  final String title;
  final String? imageBase64;
  final bool requiredPhoto;
  final VoidCallback onCamera;
  final VoidCallback onGallery;
  final VoidCallback onRemove;

  const PhotoCaptureSlot({
    super.key,
    required this.title,
    required this.imageBase64,
    required this.onCamera,
    required this.onGallery,
    required this.onRemove,
    this.requiredPhoto = false,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: colorScheme.outlineVariant),
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppSizes.paddingMedium),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    requiredPhoto ? '$title *' : title,
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
                if (imageBase64 != null)
                  IconButton(
                    tooltip: 'Fotoğrafı kaldır',
                    onPressed: onRemove,
                    icon: const Icon(Icons.close),
                  ),
              ],
            ),
            const SizedBox(height: AppSizes.paddingSmall),
            if (imageBase64 != null)
              ImagePreviewWidget(imageBase64: imageBase64!, onRemove: onRemove)
            else
              Container(
                height: 150,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: colorScheme.surfaceContainerHighest,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Icon(Icons.add_a_photo_outlined, size: 40),
              ),
            const SizedBox(height: AppSizes.paddingSmall),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: onCamera,
                    icon: const Icon(Icons.camera_alt),
                    label: const Text(AppStrings.takePhoto),
                  ),
                ),
                const SizedBox(width: AppSizes.paddingSmall),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: onGallery,
                    icon: const Icon(Icons.photo_library),
                    label: const Text('Galeri'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class RecordImagePanel extends StatelessWidget {
  final String title;
  final Uint8List? imageBytes;
  final String emptyText;
  final List<Widget> actions;

  const RecordImagePanel({
    super.key,
    required this.title,
    required this.imageBytes,
    this.emptyText = 'Fotoğraf bulunmuyor.',
    this.actions = const [],
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: colorScheme.outlineVariant),
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppSizes.paddingMedium),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    title,
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
                ...actions,
              ],
            ),
            const SizedBox(height: AppSizes.paddingSmall),
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: imageBytes == null
                  ? Container(
                      height: 220,
                      alignment: Alignment.center,
                      color: colorScheme.surfaceContainerHighest,
                      child: Padding(
                        padding: const EdgeInsets.all(AppSizes.paddingMedium),
                        child: Text(emptyText, textAlign: TextAlign.center),
                      ),
                    )
                  : Image.memory(
                      imageBytes!,
                      height: 220,
                      width: double.infinity,
                      fit: BoxFit.cover,
                      errorBuilder: (context, error, stackTrace) {
                        return Container(
                          height: 220,
                          alignment: Alignment.center,
                          color: colorScheme.surfaceContainerHighest,
                          child: const Icon(Icons.broken_image_outlined),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
