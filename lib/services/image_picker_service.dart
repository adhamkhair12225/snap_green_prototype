import 'dart:io';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:permission_handler/permission_handler.dart';
import 'recycling_api_service.dart';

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

/// Handles picking product photos from the device gallery or system camera
/// while keeping the original image unchanged for AI API inference.
class ImagePickerService {
  final ImagePicker _picker = ImagePicker();

  Future<GalleryPickResult> pickFromGallery() async {
    try {
      if (Platform.isIOS) {
        final status = await Permission.photos.request();
        if (status.isPermanentlyDenied) {
          return const GalleryPickResult(permanentlyDenied: true);
        }
        if (!status.isGranted && !status.isLimited) {
          return const GalleryPickResult(permissionDenied: true);
        }
      }

      // Do not pass imageQuality or maxWidth so the original image is preserved.
      final XFile? file = await _picker.pickImage(
        source: ImageSource.gallery,
      );

      if (file == null) {
        return const GalleryPickResult();
      }

      final validationError =
          await RecyclingApiService.validateImageFile(file.path);
      if (validationError != null) {
        return GalleryPickResult(errorMessage: validationError);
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
