class Detection {
  final int classId;
  final String label;
  final double confidence;
  final List<double> box;

  const Detection({
    required this.classId,
    required this.label,
    required this.confidence,
    required this.box,
  });

  double get left => box.isNotEmpty ? box[0] : 0.0;
  double get top => box.length > 1 ? box[1] : 0.0;
  double get right => box.length > 2 ? box[2] : 0.0;
  double get bottom => box.length > 3 ? box[3] : 0.0;

  double get width => (right - left).clamp(0.0, double.infinity);
  double get height => (bottom - top).clamp(0.0, double.infinity);

  double get confidencePercent => (confidence * 100).clamp(0.0, 100.0);

  Detection copyWith({
    int? classId,
    String? label,
    double? confidence,
    List<double>? box,
  }) {
    return Detection(
      classId: classId ?? this.classId,
      label: label ?? this.label,
      confidence: confidence ?? this.confidence,
      box: box ?? this.box,
    );
  }

  factory Detection.fromJson(Map<String, dynamic> json) {
    final rawBox = json['box'];
    final List<double> parsedBox = [];
    if (rawBox is List) {
      for (final item in rawBox.take(4)) {
        if (item is num) {
          parsedBox.add(item.toDouble());
        } else {
          parsedBox.add(double.tryParse(item.toString()) ?? 0.0);
        }
      }
    }
    while (parsedBox.length < 4) {
      parsedBox.add(0.0);
    }

    final rawConf = json['confidence'];
    final double parsedConfidence = rawConf is num
        ? rawConf.toDouble()
        : (double.tryParse(rawConf?.toString() ?? '') ?? 0.0);

    final rawClassId = json['class_id'];
    final int parsedClassId = rawClassId is num
        ? rawClassId.toInt()
        : (int.tryParse(rawClassId?.toString() ?? '') ?? -1);

    return Detection(
      classId: parsedClassId,
      label: (json['label'] as String? ?? '').trim(),
      confidence: parsedConfidence.clamp(0.0, 1.0),
      box: List<double>.unmodifiable(parsedBox),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'class_id': classId,
      'label': label,
      'confidence': confidence,
      'box': box,
    };
  }
}
