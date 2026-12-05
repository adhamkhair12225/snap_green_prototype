import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/points_history_model.dart';
import '../models/reward_model.dart';

/// Reads user scan history and vouchers from Cloud Firestore.
class ScanHistoryService {
  final FirebaseFirestore _firestore;

  ScanHistoryService({FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseFirestore.instance;

  DocumentReference<Map<String, dynamic>> _userDoc(String uid) =>
      _firestore.collection('users').doc(uid);

  CollectionReference<Map<String, dynamic>> _scanHistoryCollection(String uid) =>
      _userDoc(uid).collection('scanHistory');

  CollectionReference<Map<String, dynamic>> _vouchersCollection(String uid) =>
      _userDoc(uid).collection('vouchers');

  Future<int> fetchPointsBalance(String uid) async {
    if (uid.isEmpty) return 0;
    final snap = await _userDoc(uid).get();
    return (snap.data()?['pointsBalance'] as num?)?.toInt() ?? 0;
  }

  Future<List<PointsHistoryItem>> fetchScanHistory(String uid) async {
    if (uid.isEmpty) return [];

    final snapshot = await _scanHistoryCollection(uid)
        .orderBy('date', descending: true)
        .get();

    return snapshot.docs.map((doc) {
      final data = doc.data();
      final rawDate = data['date'];
      final DateTime parsedDate = rawDate is Timestamp
          ? rawDate.toDate()
          : (DateTime.tryParse(rawDate?.toString() ?? '') ?? DateTime.now());

      final labels = (data['materialLabels'] as List?)
              ?.map((e) => e.toString())
              .toList() ??
          const <String>[];
      final confidences = (data['confidenceValues'] as List?)
              ?.map((e) => e is num ? e.toDouble() : 0.0)
              .toList() ??
          const <double>[];

      final points = (data['pointsAwarded'] as num?)?.toInt() ??
          (data['points'] as num?)?.toInt() ??
          0;
      final status = data['status'] as String? ?? 'accepted';
      final isRedemption =
          (data['isRedemption'] as bool?) ?? (status == 'redeemed' || points < 0);

      final primaryLabel = labels.isNotEmpty
          ? labels.join(', ')
          : (data['productName'] as String? ?? 'Recycled Item');

      return PointsHistoryItem(
        id: data['id'] as String? ?? doc.id,
        userId: data['userId'] as String? ?? uid,
        imagePath: '',
        productName: data['productName'] as String? ?? primaryLabel,
        materialType: data['materialType'] as String? ?? primaryLabel,
        materialLabels: labels,
        detectionCount:
            (data['detectionCount'] as num?)?.toInt() ?? labels.length,
        confidenceValues: confidences,
        points: points,
        date: parsedDate,
        status: status,
        isRedemption: isRedemption,
      );
    }).toList();
  }

  Future<List<VoucherItem>> fetchVouchers(String uid) async {
    if (uid.isEmpty) return [];

    final snapshot = await _vouchersCollection(uid)
        .orderBy('redeemedAt', descending: true)
        .get();

    return snapshot.docs.map((doc) {
      final data = doc.data();
      final rawDate = data['redeemedAt'];
      final DateTime parsedDate = rawDate is Timestamp
          ? rawDate.toDate()
          : (DateTime.tryParse(rawDate?.toString() ?? '') ?? DateTime.now());

      return VoucherItem(
        id: data['id'] as String? ?? doc.id,
        title: data['title'] as String? ?? 'GreenSnap Reward',
        code: data['code'] as String? ?? 'GS-0000',
        pointsCost: (data['pointsCost'] as num?)?.toInt() ?? 0,
        redeemedAt: parsedDate,
        isUsed: data['isUsed'] as bool? ?? false,
      );
    }).toList();
  }
}
