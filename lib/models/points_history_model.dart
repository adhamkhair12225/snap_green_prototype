class PointsHistoryItem {
  final String id;
  final String imagePath;
  final String productName;
  final String materialType;
  final int points;
  final DateTime date;
  final bool isRedemption;

  const PointsHistoryItem({
    required this.id,
    required this.imagePath,
    required this.productName,
    required this.materialType,
    required this.points,
    required this.date,
    this.isRedemption = false,
  });

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'imagePath': imagePath,
      'productName': productName,
      'materialType': materialType,
      'points': points,
      'date': date.toIso8601String(),
      'isRedemption': isRedemption,
    };
  }

  factory PointsHistoryItem.fromJson(Map<String, dynamic> json) {
    return PointsHistoryItem(
      id: json['id'] as String? ?? '',
      imagePath: json['imagePath'] as String? ?? '',
      productName: json['productName'] as String? ?? 'Recycled Item',
      materialType: json['materialType'] as String? ?? '',
      points: json['points'] as int? ?? 10,
      date: DateTime.tryParse(json['date'] as String? ?? '') ?? DateTime.now(),
      isRedemption: json['isRedemption'] as bool? ?? false,
    );
  }
}
