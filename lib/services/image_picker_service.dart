import 'dart:io';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:permission_handler/permission_handler.dart';

class GalleryPickResult {
  final String? imagePath;
  final bool permissionDenied;
  final bool permanentlyDenied;
  final String? errorMessage;

  const GalleryPickResult({
    this.imagePath,
    this.permissionDenied = false,
    this.permanentlyDenied = false,
    this.errorMessage,
  });
}

/// Handles picking product photos from the device gallery.
class ImagePickerService {
  final ImagePicker _picker = ImagePicker();

  Future<GalleryPickResult> pickFromGallery() async {
    try {
      // On Android 13+, Android's Photo Picker works without storage permission,
      // while older Android versions may require storage/photos permission.
      if (Platform.isIOS) {
        final status = await Permission.photos.request();
        if (status.isPermanentlyDenied) {
          return const GalleryPickResult(permanentlyDenied: true);
        }
        if (!status.isGranted && !status.isLimited) {
          return const GalleryPickResult(permissionDenied: true);
        }
      }

      final XFile? file = await _picker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 85,
        maxWidth: 1600,
      );

      if (file == null) {
        return const GalleryPickResult();
      }
      return GalleryPickResult(imagePath: file.path);
    } on PlatformException catch (e) {
      if (e.code == 'photo_access_denied' ||
          e.code == 'camera_access_denied') {
        return const GalleryPickResult(permissionDenied: true);
      }
      return GalleryPickResult(
        errorMessage: e.message ?? 'Could not open gallery.',
      );
    } catch (_) {
      return const GalleryPickResult(
        errorMessage: 'Unable to access the device gallery.',
      );
    }
  }
}
