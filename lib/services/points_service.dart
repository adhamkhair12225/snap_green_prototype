import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:http/http.dart' as http;
import '../models/points_history_model.dart';
import '../models/reward_model.dart';
import '../models/scan_result_model.dart';
import 'scan_history_service.dart';

class PointsServiceException implements Exception {
  final String message;

  const PointsServiceException(this.message);

  @override
  String toString() => message;
}

class PointsData {
  final int balance;
  final List<PointsHistoryItem> history;
  final List<VoucherItem> vouchers;

  const PointsData({
    required this.balance,
    required this.history,
    this.vouchers = const [],
  });
}

abstract class PointsService {
  Future<PointsData> loadPoints(String uid);

  Future<PointsData> awardScanPoints({
    required String uid,
    required ScanResultModel scanResult,
  });

  Future<PointsData?> redeemReward({
    required String uid,
    required RewardItem reward,
  });

  Future<PointsData> markVoucherUsed({
    required String uid,
    required String voucherId,
  });
}

/// Reads points and scan history from Cloud Firestore, and delegates all
/// balance mutations to trusted Firebase Cloud Functions so the client cannot
/// directly modify its own points balance.
class FirebasePointsService implements PointsService {
  static const String defaultFunctionsBaseUrl =
      'https://us-central1-greensnapprototype.cloudfunctions.net';

  final ScanHistoryService _historyService;
  final FirebaseAuth _auth;
  final http.Client _client;
  final Uri _functionsBaseUri;
  final Duration _timeout;

  FirebasePointsService({
    ScanHistoryService? historyService,
    FirebaseAuth? auth,
    http.Client? client,
    String functionsBaseUrl = defaultFunctionsBaseUrl,
    Duration timeout = const Duration(seconds: 20),
  })  : _historyService = historyService ?? ScanHistoryService(),
        _auth = auth ?? FirebaseAuth.instance,
        _client = client ?? http.Client(),
        _functionsBaseUri = Uri.parse(functionsBaseUrl),
        _timeout = timeout;

  @override
  Future<PointsData> loadPoints(String uid) async {
    if (uid.isEmpty) {
      return const PointsData(balance: 0, history: [], vouchers: []);
    }

    final results = await Future.wait<dynamic>([
      _historyService.fetchPointsBalance(uid),
      _historyService.fetchScanHistory(uid),
      _historyService.fetchVouchers(uid),
    ]);

    return PointsData(
      balance: results[0] as int,
      history: results[1] as List<PointsHistoryItem>,
      vouchers: results[2] as List<VoucherItem>,
    );
  }

  @override
  Future<PointsData> awardScanPoints({
    required String uid,
    required ScanResultModel scanResult,
  }) async {
    if (!scanResult.hasDetections) {
      throw const PointsServiceException(
        'Cannot award points when no recyclable materials were detected.',
      );
    }

    final idToken = await _getIdToken();
    final labels = scanResult.detections.map((d) => d.label).toList();
    final confidences = scanResult.detections.map((d) => d.confidence).toList();

    await _postToCloudFunction(
      endpoint: '/awardScanReward',
      idToken: idToken,
      body: {
        'scanId': scanResult.scanId,
        'materialLabels': labels,
        'detectionCount': scanResult.detectionCount,
        'confidenceValues': confidences,
        'productName': scanResult.productName,
        'materialType': scanResult.materialType,
      },
    );

    return loadPoints(uid);
  }

  @override
  Future<PointsData?> redeemReward({
    required String uid,
    required RewardItem reward,
  }) async {
    final idToken = await _getIdToken();

    final response = await _postToCloudFunction(
      endpoint: '/redeemReward',
      idToken: idToken,
      body: {
        'rewardId': reward.id,
        'title': reward.title,
        'pointsCost': reward.pointsCost,
      },
    );

    if (response['insufficientPoints'] == true) {
      return null;
    }

    return loadPoints(uid);
  }

  @override
  Future<PointsData> markVoucherUsed({
    required String uid,
    required String voucherId,
  }) async {
    final idToken = await _getIdToken();

    await _postToCloudFunction(
      endpoint: '/markVoucherUsed',
      idToken: idToken,
      body: {'voucherId': voucherId},
    );

    return loadPoints(uid);
  }

  Future<String> _getIdToken() async {
    final user = _auth.currentUser;
    final token = await user?.getIdToken();
    if (token == null || token.isEmpty) {
      throw const PointsServiceException(
        'You must be signed in to update your points.',
      );
    }
    return token;
  }

  Future<Map<String, dynamic>> _postToCloudFunction({
    required String endpoint,
    required String idToken,
    required Map<String, dynamic> body,
  }) async {
    final uri = _functionsBaseUri.resolve(endpoint);

    try {
      final response = await _client
          .post(
            uri,
            headers: {
              'Content-Type': 'application/json',
              'Authorization': 'Bearer $idToken',
            },
            body: jsonEncode(body),
          )
          .timeout(_timeout);

      Map<String, dynamic> parsed = {};
      if (response.body.isNotEmpty) {
        final decoded = jsonDecode(response.body);
        if (decoded is Map<String, dynamic>) {
          parsed = decoded;
        }
      }

      if (response.statusCode == 404) {
        throw const PointsServiceException(
          'Reward Cloud Function is not deployed yet. Deploy the functions in the functions/ folder to enable server-side points.',
        );
      }

      if (response.statusCode == 409) {
        throw PointsServiceException(
          parsed['error'] as String? ??
              'Points have already been awarded for this scan.',
        );
      }

      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw PointsServiceException(
          parsed['error'] as String? ??
              'Reward server error (HTTP ${response.statusCode}).',
        );
      }

      return parsed;
    } on PointsServiceException {
      rethrow;
    } on TimeoutException {
      throw const PointsServiceException(
        'Timed out connecting to Firebase reward service.',
      );
    } on SocketException {
      throw const PointsServiceException(
        'No internet connection to reach Firebase reward service.',
      );
    } on http.ClientException {
      throw const PointsServiceException(
        'Could not reach Firebase reward service.',
      );
    } catch (e) {
      throw PointsServiceException('Reward request failed: $e');
    }
  }
}
