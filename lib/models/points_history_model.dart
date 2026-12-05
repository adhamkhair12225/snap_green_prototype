class PointsHistoryItem {
  final String id;
  final String userId;
  final String imagePath;
  final String productName;
  final String materialType;
  final List<String> materialLabels;
  final int detectionCount;
  final List<double> confidenceValues;
  final int points;
  final DateTime date;
  final String status;
  final bool isRedemption;

  const PointsHistoryItem({
    required this.id,
    this.userId = '',
    required this.imagePath,
    required this.productName,
    required this.materialType,
    this.materialLabels = const [],
    this.detectionCount = 1,
    this.confidenceValues = const [],
    required this.points,
    required this.date,
    this.status = 'accepted',
    this.isRedemption = false,
  });

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'userId': userId,
      'imagePath': imagePath,
      'productName': productName,
      'materialType': materialType,
      'materialLabels': materialLabels,
      'detectionCount': detectionCount,
      'confidenceValues': confidenceValues,
      'points': points,
      'date': date.toIso8601String(),
      'status': status,
      'isRedemption': isRedemption,
    };
  }

  factory PointsHistoryItem.fromJson(Map<String, dynamic> json) {
    final labels = (json['materialLabels'] as List?)
            ?.map((e) => e.toString())
            .toList() ??
        const <String>[];
    final confidences = (json['confidenceValues'] as List?)
            ?.map((e) => e is num ? e.toDouble() : 0.0)
            .toList() ??
        const <double>[];

    return PointsHistoryItem(
      id: json['id'] as String? ?? '',
      userId: json['userId'] as String? ?? '',
      imagePath: json['imagePath'] as String? ?? '',
      productName: json['productName'] as String? ?? 'Recycled Item',
      materialType: json['materialType'] as String? ?? '',
      materialLabels: labels,
      detectionCount: (json['detectionCount'] as num?)?.toInt() ?? 1,
      confidenceValues: confidences,
      points: (json['points'] as num?)?.toInt() ??
          (json['pointsAwarded'] as num?)?.toInt() ??
          10,
      date: DateTime.tryParse(json['date'] as String? ?? '') ?? DateTime.now(),
      status: json['status'] as String? ?? 'accepted',
      isRedemption: json['isRedemption'] as bool? ?? false,
    );
  }
}
