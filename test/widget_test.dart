import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:prototype/app.dart';
import 'package:prototype/models/eco_place_model.dart';
import 'package:prototype/models/points_history_model.dart';
import 'package:prototype/models/reward_model.dart';
import 'package:prototype/models/scan_result_model.dart';
import 'package:prototype/models/user_model.dart';
import 'package:prototype/providers/points_provider.dart';
import 'package:prototype/services/auth_service.dart';
import 'package:prototype/services/points_service.dart';
import 'package:prototype/services/storage_service.dart';
import 'package:prototype/utils/constants.dart';

class _InMemoryAuthService implements AuthService {
  UserModel? _current;
  final Map<String, String> _passwords = {};

  @override
  Future<UserModel?> restoreSession() async => _current;

  @override
  Future<AuthResult> register({
    required String fullName,
    required String username,
    required String email,
    required String phone,
    required String password,
  }) async {
    final user = UserModel(
      uid: 'uid_${email.trim().toLowerCase()}',
      fullName: fullName.trim(),
      username: username.trim(),
      email: email.trim().toLowerCase(),
      phone: phone.trim(),
      pointsBalance: 0,
    );
    _current = user;
    _passwords[user.email] = password;
    return AuthResult(success: true, user: user);
  }

  @override
  Future<AuthResult> login({
    required String identifier,
    required String password,
    required bool rememberMe,
  }) async {
    return AuthResult(success: true, user: _current);
  }

  @override
  Future<void> logout() async {
    _current = null;
  }

  @override
  Future<AuthResult> updateUsername({
    required UserModel currentUser,
    required String newUsername,
  }) async {
    _current = currentUser.copyWith(username: newUsername);
    return AuthResult(success: true, user: _current);
  }

  @override
  Future<AuthResult> updatePhone({
    required UserModel currentUser,
    required String newPhone,
  }) async {
    _current = currentUser.copyWith(phone: newPhone);
    return AuthResult(success: true, user: _current);
  }

  @override
  Future<AuthResult> updatePassword({
    required UserModel currentUser,
    required String currentPassword,
    required String newPassword,
  }) async {
    _passwords[currentUser.email] = newPassword;
    return AuthResult(success: true, user: currentUser);
  }

  @override
  Future<AuthResult> sendPasswordReset({required String identifier}) async {
    return const AuthResult(success: true);
  }
}

class _InMemoryPointsService implements PointsService {
  final Map<String, int> _balances = {};
  final Map<String, List<PointsHistoryItem>> _histories = {};
  final Map<String, List<VoucherItem>> _vouchers = {};

  @override
  Future<PointsData> loadPoints(String uid) async {
    return PointsData(
      balance: _balances[uid] ?? 0,
      history: List.of(_histories[uid] ?? const []),
      vouchers: List.of(_vouchers[uid] ?? const []),
    );
  }

  @override
  Future<PointsData> awardScanPoints({
    required String uid,
    required ScanResultModel scanResult,
  }) async {
    final history = _histories.putIfAbsent(uid, () => []);
    if (history.any((item) => item.id == scanResult.scanId)) {
      return loadPoints(uid);
    }

    _balances[uid] = (_balances[uid] ?? 0) + AppConstants.pointsPerScan;
    history.insert(
      0,
      PointsHistoryItem(
        id: scanResult.scanId,
        imagePath: scanResult.imagePath,
        productName: scanResult.productName,
        materialType: scanResult.materialType,
        points: AppConstants.pointsPerScan,
        date: DateTime.now(),
      ),
    );
    return loadPoints(uid);
  }

  @override
  Future<PointsData?> redeemReward({
    required String uid,
    required RewardItem reward,
  }) async {
    final balance = _balances[uid] ?? 0;
    if (balance < reward.pointsCost) return null;
    _balances[uid] = balance - reward.pointsCost;

    final voucherId = 'v_${DateTime.now().microsecondsSinceEpoch}';
    final vouchers = _vouchers.putIfAbsent(uid, () => []);
    vouchers.insert(
      0,
      VoucherItem(
        id: voucherId,
        title: reward.title,
        code: 'GS-1234',
        pointsCost: reward.pointsCost,
        redeemedAt: DateTime.now(),
      ),
    );
    return loadPoints(uid);
  }

  @override
  Future<PointsData> markVoucherUsed({
    required String uid,
    required String voucherId,
  }) async {
    final vouchers = _vouchers[uid] ?? [];
    for (var i = 0; i < vouchers.length; i++) {
      if (vouchers[i].id == voucherId) {
        vouchers[i] = vouchers[i].copyWith(isUsed: true);
      }
    }
    return loadPoints(uid);
  }
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('Splash screen displays GreenSnap branding and transitions',
      (WidgetTester tester) async {
    final storage = StorageService();
    await tester.pumpWidget(
      GreenSnapApp(
        storageService: storage,
        authService: _InMemoryAuthService(),
        pointsService: _InMemoryPointsService(),
      ),
    );

    expect(find.text('GreenSnap'), findsOneWidget);
    expect(find.text('Scan. Learn. Recycle. Earn.'), findsOneWidget);

    await tester.pump(const Duration(milliseconds: 2000));
    await tester.pumpAndSettle();

    expect(find.text('Login'), findsOneWidget);
    expect(find.text('Create New Account'), findsOneWidget);
  });

  test('PointsProvider increases on each photo scan and supports redeeming/using',
      () async {
    final pointsProvider = PointsProvider(_InMemoryPointsService());

    await pointsProvider.loadForUser('uid_test');
    expect(pointsProvider.balance, 0);

    final scan1 = ScanResultModel.defaultPlasticBottle(scanId: 'scan_1');
    final scan2 = ScanResultModel.defaultPlasticBottle(scanId: 'scan_2');

    expect(await pointsProvider.completeScanAndAwardPoints(scan1), isTrue);
    expect(pointsProvider.balance, 10);

    // Duplicate of same scan blocked
    expect(await pointsProvider.completeScanAndAwardPoints(scan1), isFalse);
    expect(pointsProvider.balance, 10);

    // Second new photo increases points again
    expect(await pointsProvider.completeScanAndAwardPoints(scan2), isTrue);
    expect(pointsProvider.balance, 20);

    // Redeem 10-point reward and mark voucher as used
    final voucher = await pointsProvider.redeemReward(
      RewardItem.sampleRewards.first,
    );
    expect(voucher, isNotNull);
    expect(pointsProvider.balance, 10);
    expect(pointsProvider.activeVouchersCount, 1);

    await pointsProvider.markVoucherUsed(voucher!.id);
    expect(pointsProvider.activeVouchersCount, 0);
  });

  test('LocalProfilePointsService saves points inside user profile', () async {
    final storage = StorageService();
    const uid = 'uid_local_profile_test';
    await storage.saveUserProfile(
      const UserModel(
        uid: uid,
        fullName: 'Sara Ali',
        username: 'sara',
        email: 'sara@greensnap.com',
        phone: '01000000000',
        pointsBalance: 0,
      ),
    );

    final service = LocalProfilePointsService(storage);
    final provider = PointsProvider(service);
    await provider.loadForUser(uid);
    expect(provider.balance, 0);

    await provider.completeScanAndAwardPoints(
      ScanResultModel.defaultPlasticBottle(scanId: 's1'),
    );
    expect(provider.balance, 10);
    expect((await storage.getUserProfile(uid))?.pointsBalance, 10);

    final voucher = await provider.redeemReward(RewardItem.sampleRewards.first);
    expect(voucher, isNotNull);
    expect(provider.balance, 0);
    expect((await storage.getUserProfile(uid))?.pointsBalance, 0);
  });

  test('StorageService persists theme preference only', () async {
    final storage = StorageService();
    await storage.saveThemeMode(ThemeMode.dark);
    expect(await storage.getThemeMode(), ThemeMode.dark);
  });

  testWidgets('Full flow: Register, Home, Rewards, Profile',
      (WidgetTester tester) async {
    final storage = StorageService();
    await tester.pumpWidget(
      GreenSnapApp(
        storageService: storage,
        authService: _InMemoryAuthService(),
        pointsService: _InMemoryPointsService(),
      ),
    );

    await tester.pump(const Duration(milliseconds: 2000));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Create New Account'));
    await tester.pumpAndSettle();

    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), 'Ali Hassan');
    await tester.enterText(fields.at(1), 'alihassan');
    await tester.enterText(fields.at(2), 'ali@greensnap.com');
    await tester.enterText(fields.at(3), '01012345678');
    await tester.enterText(fields.at(4), 'secret123');
    await tester.enterText(fields.at(5), 'secret123');

    await tester.ensureVisible(
      find.widgetWithText(ElevatedButton, 'Create Account'),
    );
    await tester.tap(find.widgetWithText(ElevatedButton, 'Create Account'));
    await tester.pumpAndSettle();

    expect(find.text('Good morning!'), findsOneWidget);
    expect(find.text('0 pts'), findsNWidgets(2));

    await tester.tap(find.text('Rewards'));
    await tester.pumpAndSettle();
    expect(find.text('Available Rewards'), findsOneWidget);

    await tester.tap(find.text('Profile'));
    await tester.pumpAndSettle();
    expect(find.text('alihassan'), findsOneWidget);
    expect(find.text('01012345678'), findsOneWidget);

    // Open Settings and update Username, Phone Number, and Password
    await tester.tap(find.text('Settings'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Change Username'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).first, 'ali_green');
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Change Phone Number'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).first, '01199887766');
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Change Password'));
    await tester.pumpAndSettle();
    final passFields = find.byType(TextFormField);
    await tester.enterText(passFields.at(0), 'secret123');
    await tester.enterText(passFields.at(1), 'newpass123');
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();

    // Navigate back to Profile and confirm updated values appear with zero errors
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text('ali_green'), findsOneWidget);
    expect(find.text('01199887766'), findsOneWidget);
  });

  test('Collection points contain Dunkin Donuts, Starbucks, and BLCK links', () {
    const points = CollectionPointItem.sampleCollectionPoints;
    expect(points.length, 3);
    expect(points[0].name, "Dunkin' Donuts");
    expect(points[0].mapUrl, 'https://maps.app.goo.gl/ziEt2CRWHUPVTyoP8');
    expect(points[1].name, 'Starbucks');
    expect(points[1].mapUrl, 'https://maps.app.goo.gl/GpKpYQmmJn3YExBf7');
    expect(points[2].name, 'BLCK');
    expect(points[2].mapUrl, 'https://maps.app.goo.gl/EcSdfNxacVEht8BVA');
  });
}
