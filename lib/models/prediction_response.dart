import 'detection.dart';

class PredictionResponse {
  final int imageWidth;
  final int imageHeight;
  final int count;
  final List<Detection> detections;

  const PredictionResponse({
    required this.imageWidth,
    required this.imageHeight,
    required this.count,
    required this.detections,
  });

  bool get isEmpty => detections.isEmpty;
  bool get hasDetections => detections.isNotEmpty;

  Detection? get primaryDetection =>
      detections.isNotEmpty ? detections.first : null;

  PredictionResponse copyWith({
    int? imageWidth,
    int? imageHeight,
    int? count,
    List<Detection>? detections,
  }) {
    return PredictionResponse(
      imageWidth: imageWidth ?? this.imageWidth,
      imageHeight: imageHeight ?? this.imageHeight,
      count: count ?? this.count,
      detections: detections ?? this.detections,
    );
  }

  factory PredictionResponse.fromJson(Map<String, dynamic> json) {
    final rawDetections = json['detections'];
    final List<Detection> parsedDetections = [];
    if (rawDetections is List) {
      for (final item in rawDetections) {
        if (item is Map<String, dynamic>) {
          parsedDetections.add(Detection.fromJson(item));
        } else if (item is Map) {
          parsedDetections.add(
            Detection.fromJson(Map<String, dynamic>.from(item)),
          );
        }
      }
    }

    final rawWidth = json['image_width'];
    final rawHeight = json['image_height'];
    final rawCount = json['count'];

    final width = rawWidth is num
        ? rawWidth.toInt()
        : (int.tryParse(rawWidth?.toString() ?? '') ?? 0);
    final height = rawHeight is num
        ? rawHeight.toInt()
        : (int.tryParse(rawHeight?.toString() ?? '') ?? 0);
    final count = rawCount is num
        ? rawCount.toInt()
        : (int.tryParse(rawCount?.toString() ?? '') ?? parsedDetections.length);

    return PredictionResponse(
      imageWidth: width,
      imageHeight: height,
      count: count,
      detections: List<Detection>.unmodifiable(parsedDetections),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'image_width': imageWidth,
      'image_height': imageHeight,
      'count': count,
      'detections': detections.map((d) => d.toJson()).toList(),
    };
  }
}
