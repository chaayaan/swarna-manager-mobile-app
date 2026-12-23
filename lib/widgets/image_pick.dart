import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../models/meta.dart';
import 'snack.dart';

/// Asks camera vs gallery, picks an image and checks its size.
/// Returns the local path or null.
Future<String?> pickImageFile(BuildContext context, {required int maxBytes}) async {
  final source = await showModalBottomSheet<ImageSource>(
    context: context,
    builder: (ctx) => SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ListTile(
            leading: const Icon(Icons.photo_camera_outlined),
            title: const Text('Take photo'),
            onTap: () => Navigator.pop(ctx, ImageSource.camera),
          ),
          ListTile(
            leading: const Icon(Icons.photo_library_outlined),
            title: const Text('Choose from gallery'),
            onTap: () => Navigator.pop(ctx, ImageSource.gallery),
          ),
        ],
      ),
    ),
  );
  if (source == null) return null;
  try {
    final file = await ImagePicker().pickImage(
      source: source,
      maxWidth: 1600,
      maxHeight: 1600,
      imageQuality: 85,
    );
    if (file == null) return null;
    final size = await File(file.path).length();
    if (size > maxBytes) {
      if (context.mounted) {
        showError(context, 'Image is too large (max ${UploadLimits.sizeText(maxBytes)})');
      }
      return null;
    }
    return file.path;
  } catch (e) {
    if (context.mounted) showError(context, 'Could not pick image: $e');
    return null;
  }
}
