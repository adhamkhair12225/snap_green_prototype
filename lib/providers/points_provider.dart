import 'package:flutter/foundation.dart';
import '../models/points_history_model.dart';
import '../models/reward_model.dart';
import '../models/scan_result_model.dart';
import '../services/points_service.dart';

class PointsProvider extends ChangeNotifier {
  final PointsService _pointsService;

  int _balance = 0;
  List<PointsHistoryItem> _history = [];
  List<VoucherItem> _vouchers = [];
  final Set<String> _confirmedScanIds = {};
  String _activeUid = '';
  bool _isLoading = false;
  String? _errorMessage;

  PointsProvider(this._pointsService);

  int get balance => _balance;
  List<PointsHistoryItem> get history => List.unmodifiable(_history);
  List<VoucherItem> get vouchers => List.unmodifiable(_vouchers);
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  int get totalScans =>
      _history.where((item) => !item.isRedemption).length;

  int get activeVouchersCount =>
      _vouchers.where((v) => !v.isUsed).length;

  Future<void> loadForUser(String uid, {int? fallbackBalance}) async {
    _activeUid = uid;
    _isLoading = true;
    _errorMessage = null;
    if (fallbackBalance != null) {
      _balance = fallbackBalance;
    }
    notifyListeners();

    try {
      final data = await _pointsService.loadPoints(uid);
      _balance = data.balance;
      _history = data.history;
      _vouchers = data.vouchers;
      _confirmedScanIds
        ..clear()
        ..addAll(_history.map((e) => e.id));
    } catch (e) {
      _errorMessage = _friendlyFirebaseError(
        e,
        defaultPrefix: 'Could not sync points with Firestore',
      );
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> refreshPoints() async {
    if (_activeUid.isEmpty) return;
    await loadForUser(_activeUid);
  }

  bool isScanAlreadyAwarded(String scanId) {
    return _confirmedScanIds.contains(scanId);
  }

  Future<bool> completeScanAndAwardPoints(ScanResultModel scanResult) async {
    if (_activeUid.isEmpty ||
        !scanResult.hasDetections ||
        _confirmedScanIds.contains(scanResult.scanId)) {
      return false;
    }

    _errorMessage = null;
    try {
      final updated = await _pointsService.awardScanPoints(
        uid: _activeUid,
        scanResult: scanResult,
      );
      _confirmedScanIds.add(scanResult.scanId);
      _balance = updated.balance;
      _history = updated.history;
      _vouchers = updated.vouchers;
      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = _friendlyFirebaseError(
        e,
        defaultPrefix: 'Could not award scan points',
      );
      notifyListeners();
      return false;
    }
  }

  Future<VoucherItem?> redeemReward(RewardItem reward) async {
    if (_activeUid.isEmpty) return null;
    _errorMessage = null;
    try {
      final updated = await _pointsService.redeemReward(
        uid: _activeUid,
        reward: reward,
      );
      if (updated == null) return null;
      _balance = updated.balance;
      _history = updated.history;
      _vouchers = updated.vouchers;
      notifyListeners();
      return _vouchers.isNotEmpty ? _vouchers.first : null;
    } catch (e) {
      _errorMessage = _friendlyFirebaseError(
        e,
        defaultPrefix: 'Could not redeem reward',
      );
      notifyListeners();
      return null;
    }
  }

  Future<void> markVoucherUsed(String voucherId) async {
    if (_activeUid.isEmpty) return;
    _errorMessage = null;
    try {
      final updated = await _pointsService.markVoucherUsed(
        uid: _activeUid,
        voucherId: voucherId,
      );
      _balance = updated.balance;
      _history = updated.history;
      _vouchers = updated.vouchers;
      notifyListeners();
    } catch (e) {
      _errorMessage = _friendlyFirebaseError(
        e,
        defaultPrefix: 'Could not update voucher',
      );
      notifyListeners();
    }
  }

  void clearMemoryState() {
    _activeUid = '';
    _balance = 0;
    _history = [];
    _vouchers = [];
    _confirmedScanIds.clear();
    _isLoading = false;
    _errorMessage = null;
    notifyListeners();
  }

  String _friendlyFirebaseError(Object error, {required String defaultPrefix}) {
    if (error is PointsServiceException) {
      return error.message;
    }
    return '$defaultPrefix: $error';
  }
}
