import '../models/points_history_model.dart';
import '../models/reward_model.dart';
import '../models/scan_result_model.dart';
import '../models/user_model.dart';
import '../utils/constants.dart';
import 'storage_service.dart';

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

/// Calculates and stores points directly inside the user's saved profile,
/// along with their scan history and redeemed reward vouchers.
class LocalProfilePointsService implements PointsService {
  final StorageService _storage;

  LocalProfilePointsService(this._storage);

  @override
  Future<PointsData> loadPoints(String uid) async {
    if (uid.isEmpty) {
      return const PointsData(balance: 0, history: [], vouchers: []);
    }

    final profile = await _storage.getUserProfile(uid);
    final history = await _storage.getPointsHistory(uid);
    final vouchers = await _storage.getVouchers(uid);

    return PointsData(
      balance: profile?.pointsBalance ?? 0,
      history: history,
      vouchers: vouchers,
    );
  }

  @override
  Future<PointsData> awardScanPoints({
    required String uid,
    required ScanResultModel scanResult,
  }) async {
    final profile = await _storage.getUserProfile(uid) ??
        UserModel(
          uid: uid,
          fullName: 'GreenSnap User',
          username: 'user',
          email: '',
          phone: '',
          pointsBalance: 0,
        );

    final history = await _storage.getPointsHistory(uid);

    // Prevent duplicate awards from the same scan confirmation.
    if (history.any((item) => item.id == scanResult.scanId)) {
      return loadPoints(uid);
    }

    final updatedBalance = profile.pointsBalance + AppConstants.pointsPerScan;
    await _storage.saveUserProfile(
      profile.copyWith(pointsBalance: updatedBalance),
    );

    final newEntry = PointsHistoryItem(
      id: scanResult.scanId,
      imagePath: scanResult.imagePath,
      productName: scanResult.productName,
      materialType: scanResult.materialType,
      points: AppConstants.pointsPerScan,
      date: DateTime.now(),
      isRedemption: false,
    );

    final updatedHistory = [newEntry, ...history];
    await _storage.savePointsHistory(uid, updatedHistory);

    return loadPoints(uid);
  }

  @override
  Future<PointsData?> redeemReward({
    required String uid,
    required RewardItem reward,
  }) async {
    final profile = await _storage.getUserProfile(uid);
    final currentBalance = profile?.pointsBalance ?? 0;

    if (profile == null || currentBalance < reward.pointsCost) {
      return null;
    }

    final now = DateTime.now();
    final timestampMs = now.millisecondsSinceEpoch;
    final entryId = 'redeem_${reward.id}_$timestampMs';
    final voucherCode = 'GS-${(timestampMs % 9000 + 1000)}';

    final updatedBalance = currentBalance - reward.pointsCost;
    await _storage.saveUserProfile(
      profile.copyWith(pointsBalance: updatedBalance),
    );

    final history = await _storage.getPointsHistory(uid);
    final historyEntry = PointsHistoryItem(
      id: entryId,
      imagePath: '',
      productName: 'Redeemed: ${reward.title}',
      materialType: 'Voucher $voucherCode',
      points: -reward.pointsCost,
      date: now,
      isRedemption: true,
    );
    await _storage.savePointsHistory(uid, [historyEntry, ...history]);

    final vouchers = await _storage.getVouchers(uid);
    final voucher = VoucherItem(
      id: entryId,
      title: reward.title,
      code: voucherCode,
      pointsCost: reward.pointsCost,
      redeemedAt: now,
      isUsed: false,
    );
    await _storage.saveVouchers(uid, [voucher, ...vouchers]);

    return loadPoints(uid);
  }

  @override
  Future<PointsData> markVoucherUsed({
    required String uid,
    required String voucherId,
  }) async {
    final vouchers = await _storage.getVouchers(uid);
    final updated = vouchers
        .map((v) => v.id == voucherId ? v.copyWith(isUsed: true) : v)
        .toList();
    await _storage.saveVouchers(uid, updated);
    return loadPoints(uid);
  }
}
