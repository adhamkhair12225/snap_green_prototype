import 'package:camera/camera.dart';
import 'package:permission_handler/permission_handler.dart';

enum CameraStatus {
  loading,
  ready,
  permissionDenied,
  permissionPermanentlyDenied,
  unavailable,
}

/// Manages camera permissions, hardware initialization, flash, and capture.
class CameraService {
  List<CameraDescription> _cameras = [];
  CameraController? _controller;
  int _selectedCameraIndex = 0;
  bool _isFlashOn = false;

  CameraController? get controller => _controller;
  bool get isFlashOn => _isFlashOn;
  bool get canSwitchCamera => _cameras.length > 1;

  Future<CameraStatus> initializeCamera() async {
    try {
      final status = await Permission.camera.request();
      if (status.isPermanentlyDenied) {
        return CameraStatus.permissionPermanentlyDenied;
      }
      if (!status.isGranted) {
        return CameraStatus.permissionDenied;
      }

      _cameras = await availableCameras();
      if (_cameras.isEmpty) {
        return CameraStatus.unavailable;
      }

      // Prefer back camera on initial open.
      _selectedCameraIndex = _cameras.indexWhere(
        (c) => c.lensDirection == CameraLensDirection.back,
      );
      if (_selectedCameraIndex < 0) {
        _selectedCameraIndex = 0;
      }

      await _startController(_cameras[_selectedCameraIndex]);
      return CameraStatus.ready;
    } catch (_) {
      return CameraStatus.unavailable;
    }
  }

  Future<void> _startController(CameraDescription description) async {
    final previous = _controller;
    _controller = null;
    await previous?.dispose();

    final newController = CameraController(
      description,
      ResolutionPreset.medium,
      enableAudio: false,
      imageFormatGroup: ImageFormatGroup.jpeg,
    );

    await newController.initialize();
    _isFlashOn = false;
    _controller = newController;
  }

  Future<bool> toggleFlash() async {
    final ctrl = _controller;
    if (ctrl == null || !ctrl.value.isInitialized) return false;

    try {
      final nextState = !_isFlashOn;
      await ctrl.setFlashMode(nextState ? FlashMode.torch : FlashMode.off);
      _isFlashOn = nextState;
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<bool> switchCamera() async {
    if (_cameras.length < 2) return false;
    try {
      _selectedCameraIndex = (_selectedCameraIndex + 1) % _cameras.length;
      await _startController(_cameras[_selectedCameraIndex]);
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<String?> takePicture() async {
    final ctrl = _controller;
    if (ctrl == null || !ctrl.value.isInitialized || ctrl.value.isTakingPicture) {
      return null;
    }

    try {
      final XFile file = await ctrl.takePicture();
      if (_isFlashOn) {
        await ctrl.setFlashMode(FlashMode.off);
        _isFlashOn = false;
      }
      return file.path;
    } catch (_) {
      return null;
    }
  }

  Future<void> dispose() async {
    final ctrl = _controller;
    _controller = null;
    await ctrl?.dispose();
  }
}
