import 'dart:io';
import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:permission_handler/permission_handler.dart';
import '../services/camera_service.dart';
import '../services/image_picker_service.dart';
import '../services/product_recognition_service.dart';
import '../utils/constants.dart';
import '../widgets/custom_button.dart';
import 'scan_result_screen.dart';

class ScanScreen extends StatefulWidget {
  const ScanScreen({super.key});

  @override
  State<ScanScreen> createState() => _ScanScreenState();
}

class _ScanScreenState extends State<ScanScreen> with WidgetsBindingObserver {
  final CameraService _cameraService = CameraService();
  final ImagePickerService _galleryService = ImagePickerService();
  final ProductRecognitionService _recognitionService =
      PrototypeProductRecognitionService();

  CameraStatus _cameraStatus = CameraStatus.loading;
  String? _selectedImagePath;
  bool _isCapturing = false;
  bool _isAnalyzing = false;
  bool _isFromGallery = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _initCamera();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (_selectedImagePath != null) return;
    if (state == AppLifecycleState.inactive) {
      _cameraService.dispose();
    } else if (state == AppLifecycleState.resumed) {
      _initCamera();
    }
  }

  Future<void> _initCamera() async {
    if (!mounted) return;
    setState(() => _cameraStatus = CameraStatus.loading);
    final status = await _cameraService.initializeCamera();
    if (!mounted) return;
    setState(() => _cameraStatus = status);
  }

  Future<void> _capturePhoto() async {
    if (_isCapturing || _cameraStatus != CameraStatus.ready) return;
    setState(() => _isCapturing = true);

    final path = await _cameraService.takePicture();
    if (!mounted) return;

    setState(() => _isCapturing = false);
    if (path != null) {
      setState(() {
        _selectedImagePath = path;
        _isFromGallery = false;
      });
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Could not capture photo. Please try again.'),
        ),
      );
    }
  }

  Future<void> _pickFromGallery() async {
    final result = await _galleryService.pickFromGallery();
    if (!mounted) return;

    if (result.permanentlyDenied) {
      _showGalleryPermissionDialog();
      return;
    }
    if (result.permissionDenied) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Gallery permission is required to select an image.'),
        ),
      );
      return;
    }
    if (result.errorMessage != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(result.errorMessage!)),
      );
      return;
    }
    if (result.imagePath != null) {
      setState(() {
        _selectedImagePath = result.imagePath;
        _isFromGallery = true;
      });
    }
  }

  void _showGalleryPermissionDialog() {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Gallery Access Needed'),
        content: const Text(
          'Please enable photo library access in app settings to choose an image.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () {
              Navigator.of(ctx).pop();
              openAppSettings();
            },
            child: const Text('Open Settings'),
          ),
        ],
      ),
    );
  }

  void _retakeOrReselect() {
    if (_isFromGallery) {
      setState(() => _selectedImagePath = null);
      _pickFromGallery();
    } else {
      setState(() => _selectedImagePath = null);
    }
  }

  Future<void> _confirmAndAnalyze() async {
    final imagePath = _selectedImagePath;
    if (imagePath == null || _isAnalyzing) return;

    setState(() => _isAnalyzing = true);
    final result = await _recognitionService.recognizeProduct(imagePath);
    if (!mounted) return;

    setState(() => _isAnalyzing = false);
    await Navigator.of(context).pushReplacement(
      MaterialPageRoute(
        builder: (_) => ScanResultScreen(scanResult: result),
      ),
    );
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _cameraService.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_selectedImagePath != null) {
      return _buildPreviewScreen();
    }
    return _buildCameraScreen();
  }

  Widget _buildCameraScreen() {
    return Scaffold(
      backgroundColor: Colors.black,
      body: SafeArea(
        child: Stack(
          fit: StackFit.expand,
          children: [
            _buildCameraView(),

            // Scan frame corner brackets overlay
            if (_cameraStatus == CameraStatus.ready)
              const IgnorePointer(
                child: Center(
                  child: _ScanFrameOverlay(),
                ),
              ),

            // Top bar: Close & Flash
            Positioned(
              top: 12,
              left: 16,
              right: 16,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  _CircleIconButton(
                    icon: Icons.close_rounded,
                    onTap: () => Navigator.of(context).pop(),
                  ),
                  if (_cameraStatus == CameraStatus.ready)
                    _CircleIconButton(
                      icon: _cameraService.isFlashOn
                          ? Icons.flash_on_rounded
                          : Icons.flash_off_rounded,
                      onTap: () async {
                        await _cameraService.toggleFlash();
                        if (mounted) setState(() {});
                      },
                    ),
                ],
              ),
            ),

            // Bottom controls: Gallery, Capture, Flip Camera
            Positioned(
              left: 24,
              right: 24,
              bottom: 24,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text(
                    'Center the product or pick from gallery',
                    style: TextStyle(
                      color: Colors.white70,
                      fontSize: 13,
                    ),
                  ),
                  const SizedBox(height: 18),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [
                      _CircleIconButton(
                        icon: Icons.photo_library_outlined,
                        size: 50,
                        onTap: _pickFromGallery,
                      ),
                      GestureDetector(
                        onTap: _cameraStatus == CameraStatus.ready
                            ? _capturePhoto
                            : null,
                        child: Container(
                          width: 76,
                          height: 76,
                          padding: const EdgeInsets.all(5),
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: Colors.white,
                              width: 4,
                            ),
                          ),
                          child: Container(
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: _cameraStatus == CameraStatus.ready
                                  ? Colors.white
                                  : Colors.white38,
                            ),
                            child: _isCapturing
                                ? const Padding(
                                    padding: EdgeInsets.all(18),
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2.5,
                                      color: AppColors.primaryGreen,
                                    ),
                                  )
                                : null,
                          ),
                        ),
                      ),
                      _CircleIconButton(
                        icon: Icons.cameraswitch_outlined,
                        size: 50,
                        onTap: _cameraService.canSwitchCamera
                            ? () async {
                                await _cameraService.switchCamera();
                                if (mounted) setState(() {});
                              }
                            : null,
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCameraView() {
    switch (_cameraStatus) {
      case CameraStatus.loading:
        return const Center(
          child: CircularProgressIndicator(color: AppColors.primaryGreen),
        );
      case CameraStatus.ready:
        final controller = _cameraService.controller;
        if (controller == null || !controller.value.isInitialized) {
          return const Center(
            child: CircularProgressIndicator(color: AppColors.primaryGreen),
          );
        }
        return Center(child: CameraPreview(controller));
      case CameraStatus.permissionDenied:
      case CameraStatus.permissionPermanentlyDenied:
      case CameraStatus.unavailable:
        final isPermanent =
            _cameraStatus == CameraStatus.permissionPermanentlyDenied;
        final isUnavailable = _cameraStatus == CameraStatus.unavailable;

        return Center(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 28),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  isUnavailable
                      ? Icons.no_photography_outlined
                      : Icons.camera_alt_outlined,
                  size: 56,
                  color: Colors.white70,
                ),
                const SizedBox(height: 16),
                Text(
                  isUnavailable
                      ? 'Camera is unavailable on this device.'
                      : 'Camera permission is needed to take product photos.',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'You can still pick a product image from your device gallery.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Colors.white70, fontSize: 13),
                ),
                const SizedBox(height: 22),
                if (isPermanent)
                  CustomButton(
                    text: 'Open App Settings',
                    icon: Icons.settings_outlined,
                    onPressed: openAppSettings,
                  )
                else
                  CustomButton(
                    text: 'Retry Camera',
                    icon: Icons.refresh_rounded,
                    onPressed: _initCamera,
                  ),
                const SizedBox(height: 12),
                CustomButton(
                  text: 'Choose from Gallery',
                  icon: Icons.photo_library_outlined,
                  isOutlined: true,
                  onPressed: _pickFromGallery,
                ),
              ],
            ),
          ),
        );
    }
  }

  Widget _buildPreviewScreen() {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Confirm Photo'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: () {
            setState(() => _selectedImagePath = null);
          },
        ),
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            children: [
              Expanded(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(20),
                  child: Container(
                    width: double.infinity,
                    color: Colors.black12,
                    child: Image.file(
                      File(_selectedImagePath!),
                      fit: BoxFit.contain,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 20),
              Row(
                children: [
                  Expanded(
                    child: CustomButton(
                      text: _isFromGallery ? 'Choose Another' : 'Retake',
                      isOutlined: true,
                      onPressed: _isAnalyzing ? null : _retakeOrReselect,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: CustomButton(
                      text: 'Confirm Photo',
                      isLoading: _isAnalyzing,
                      onPressed: _confirmAndAnalyze,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ScanFrameOverlay extends StatelessWidget {
  const _ScanFrameOverlay();

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 240,
      height: 240,
      child: CustomPaint(
        painter: _CornerBracketsPainter(),
      ),
    );
  }
}

class _CornerBracketsPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    const corner = 28.0;
    const radius = 14.0;
    final paint = Paint()
      ..color = Colors.white
      ..strokeWidth = 3.2
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    // Top-left
    canvas.drawPath(
      Path()
        ..moveTo(0, corner)
        ..lineTo(0, radius)
        ..quadraticBezierTo(0, 0, radius, 0)
        ..lineTo(corner, 0),
      paint,
    );
    // Top-right
    canvas.drawPath(
      Path()
        ..moveTo(size.width - corner, 0)
        ..lineTo(size.width - radius, 0)
        ..quadraticBezierTo(size.width, 0, size.width, radius)
        ..lineTo(size.width, corner),
      paint,
    );
    // Bottom-left
    canvas.drawPath(
      Path()
        ..moveTo(0, size.height - corner)
        ..lineTo(0, size.height - radius)
        ..quadraticBezierTo(0, size.height, radius, size.height)
        ..lineTo(corner, size.height),
      paint,
    );
    // Bottom-right
    canvas.drawPath(
      Path()
        ..moveTo(size.width - corner, size.height)
        ..lineTo(size.width - radius, size.height)
        ..quadraticBezierTo(
          size.width,
          size.height,
          size.width,
          size.height - radius,
        )
        ..lineTo(size.width, size.height - corner),
      paint,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _CircleIconButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback? onTap;
  final double size;

  const _CircleIconButton({
    required this.icon,
    this.onTap,
    this.size = 42,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: Colors.black.withValues(alpha: 0.45),
        ),
        child: Icon(
          icon,
          color: onTap != null ? Colors.white : Colors.white38,
          size: size * 0.52,
        ),
      ),
    );
  }
}
