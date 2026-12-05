import 'dart:io';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../models/detection.dart';
import '../models/prediction_response.dart';
import '../utils/constants.dart';

/// Renders an image together with aligned bounding boxes and confidence labels
/// scaled from the API's EXIF-oriented `imageWidth` x `imageHeight`.
class DetectionOverlay extends StatelessWidget {
  final String imagePath;
  final PredictionResponse? prediction;
  final BoxFit fit;

  const DetectionOverlay({
    super.key,
    required this.imagePath,
    required this.prediction,
    this.fit = BoxFit.contain,
  });

  @override
  Widget build(BuildContext context) {
    final hasFile = imagePath.isNotEmpty && File(imagePath).existsSync();

    if (!hasFile) {
      return const Center(
        child: Icon(
          Icons.recycling_rounded,
          size: 72,
          color: AppColors.primaryGreen,
        ),
      );
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        final size = Size(constraints.maxWidth, constraints.maxHeight);
        return Stack(
          fit: StackFit.expand,
          children: [
            Image.file(
              File(imagePath),
              fit: fit,
              width: size.width,
              height: size.height,
            ),
            if (prediction != null &&
                prediction!.hasDetections &&
                prediction!.imageWidth > 0 &&
                prediction!.imageHeight > 0)
              CustomPaint(
                size: size,
                painter: _DetectionBoxPainter(
                  prediction: prediction!,
                  fit: fit,
                ),
              ),
          ],
        );
      },
    );
  }
}

class _DetectionBoxPainter extends CustomPainter {
  final PredictionResponse prediction;
  final BoxFit fit;

  static const List<Color> _palette = [
    AppColors.primaryGreen,
    Color(0xFF0E7490),
    Color(0xFFD97706),
    Color(0xFF7C3AED),
  ];

  _DetectionBoxPainter({
    required this.prediction,
    required this.fit,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final srcW = prediction.imageWidth.toDouble();
    final srcH = prediction.imageHeight.toDouble();
    if (srcW <= 0 || srcH <= 0 || size.width <= 0 || size.height <= 0) return;

    final scaleX = size.width / srcW;
    final scaleY = size.height / srcH;

    final double scale;
    if (fit == BoxFit.cover) {
      scale = math.max(scaleX, scaleY);
    } else {
      scale = math.min(scaleX, scaleY);
    }

    final renderedW = srcW * scale;
    final renderedH = srcH * scale;
    final offsetX = (size.width - renderedW) / 2.0;
    final offsetY = (size.height - renderedH) / 2.0;

    if (fit == BoxFit.cover) {
      canvas.save();
      canvas.clipRect(Offset.zero & size);
    }

    for (var i = 0; i < prediction.detections.length; i++) {
      final Detection detection = prediction.detections[i];
      final color = _palette[i % _palette.length];

      final left = (offsetX + detection.left * scale).clamp(0.0, size.width);
      final top = (offsetY + detection.top * scale).clamp(0.0, size.height);
      final right =
          (offsetX + detection.right * scale).clamp(0.0, size.width);
      final bottom =
          (offsetY + detection.bottom * scale).clamp(0.0, size.height);

      final rect = Rect.fromLTRB(left, top, right, bottom);
      if (rect.width < 2 || rect.height < 2) continue;

      final fillPaint = Paint()
        ..color = color.withValues(alpha: 0.14)
        ..style = PaintingStyle.fill;
      final strokePaint = Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.4;

      final rrect = RRect.fromRectAndRadius(rect, const Radius.circular(6));
      canvas.drawRRect(rrect, fillPaint);
      canvas.drawRRect(rrect, strokePaint);

      final labelText =
          '${detection.label} ${detection.confidencePercent.toStringAsFixed(1)}%';
      final textPainter = TextPainter(
        text: TextSpan(
          text: labelText,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 11,
            fontWeight: FontWeight.w700,
          ),
        ),
        textDirection: TextDirection.ltr,
        maxLines: 1,
      )..layout(maxWidth: math.max(60.0, size.width - 8));

      const padH = 6.0;
      const padV = 3.0;
      final tagWidth = textPainter.width + padH * 2;
      final tagHeight = textPainter.height + padV * 2;

      double tagLeft = left;
      if (tagLeft + tagWidth > size.width) {
        tagLeft = math.max(0.0, size.width - tagWidth);
      }

      double tagTop = top - tagHeight - 2;
      if (tagTop < 0) {
        tagTop = math.min(top + 2, math.max(0.0, size.height - tagHeight));
      }

      final tagRect = RRect.fromRectAndRadius(
        Rect.fromLTWH(tagLeft, tagTop, tagWidth, tagHeight),
        const Radius.circular(6),
      );
      canvas.drawRRect(tagRect, Paint()..color = color);
      textPainter.paint(canvas, Offset(tagLeft + padH, tagTop + padV));
    }

    if (fit == BoxFit.cover) {
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(covariant _DetectionBoxPainter oldDelegate) {
    return oldDelegate.prediction != prediction || oldDelegate.fit != fit;
  }
}
