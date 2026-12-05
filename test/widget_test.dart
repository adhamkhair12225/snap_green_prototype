import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:prototype/app.dart';
import 'package:prototype/models/detection.dart';
import 'package:prototype/models/eco_place_model.dart';
import 'package:prototype/models/points_history_model.dart';
import 'package:prototype/models/prediction_response.dart';
import 'package:prototype/models/reward_model.dart';
import 'package:prototype/models/scan_result_model.dart';
import 'package:prototype/models/user_model.dart';
import 'package:prototype/providers/auth_provider.dart';
import 'package:prototype/providers/points_provider.dart';
import 'package:prototype/screens/scan_result_screen.dart';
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
    if (!scanResult.hasDetections) {
      throw const PointsServiceException('Empty detections');
    }
    final history = _histories.putIfAbsent(uid, () => []);
    if (history.any((item) => item.id == scanResult.scanId)) {
      return loadPoints(uid);
    }

    _balances[uid] = (_balances[uid] ?? 0) + AppConstants.pointsPerScan;
    history.insert(
      0,
      PointsHistoryItem(
        id: scanResult.scanId,
        userId: uid,
        imagePath: scanResult.imagePath,
        productName: scanResult.productName,
        materialType: scanResult.materialType,
        materialLabels: scanResult.detections.map((d) => d.label).toList(),
        detectionCount: scanResult.detectionCount,
        confidenceValues:
            scanResult.detections.map((d) => d.confidence).toList(),
        points: AppConstants.pointsPerScan,
        date: DateTime.now(),
        status: 'accepted',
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

  test('PointsProvider awards 10 pts per accepted scan and blocks empty/duplicates',
      () async {
    final pointsProvider = PointsProvider(_InMemoryPointsService());

    await pointsProvider.loadForUser('uid_test');
    expect(pointsProvider.balance, 0);

    const cardboardPrediction = PredictionResponse(
      imageWidth: 512,
      imageHeight: 384,
      count: 1,
      detections: [
        Detection(
          classId: 2,
          label: 'Cardboard',
          confidence: 0.9158,
          box: [0.0, 1.7, 511.1, 384.0],
        ),
      ],
    );

    const multiBoxPrediction = PredictionResponse(
      imageWidth: 800,
      imageHeight: 600,
      count: 2,
      detections: [
        Detection(
          classId: 5,
          label: 'Plastic',
          confidence: 0.88,
          box: [10.0, 20.0, 200.0, 400.0],
        ),
        Detection(
          classId: 6,
          label: 'Can',
          confidence: 0.79,
          box: [300.0, 100.0, 450.0, 350.0],
        ),
      ],
    );

    final scan1 = ScanResultModel.fromPrediction(
      scanId: 'scan_1',
      imagePath: '',
      prediction: cardboardPrediction,
    );
    final scan2 = ScanResultModel.fromPrediction(
      scanId: 'scan_2',
      imagePath: '',
      prediction: multiBoxPrediction,
    );
    final emptyScan = ScanResultModel.fromPrediction(
      scanId: 'scan_empty',
      imagePath: '',
      prediction: const PredictionResponse(
        imageWidth: 640,
        imageHeight: 480,
        count: 0,
        detections: [],
      ),
    );

    // Empty detections cannot award points.
    expect(await pointsProvider.completeScanAndAwardPoints(emptyScan), isFalse);
    expect(pointsProvider.balance, 0);

    // Accepted scan awards +10 points.
    expect(await pointsProvider.completeScanAndAwardPoints(scan1), isTrue);
    expect(pointsProvider.balance, 10);

    // Duplicate confirmation of same scan blocked.
    expect(await pointsProvider.completeScanAndAwardPoints(scan1), isFalse);
    expect(pointsProvider.balance, 10);

    // Multi-detection scan awards exactly +10 points (one reward per scan).
    expect(await pointsProvider.completeScanAndAwardPoints(scan2), isTrue);
    expect(pointsProvider.balance, 20);

    // Redeem 10-point reward and mark voucher as used.
    final voucher = await pointsProvider.redeemReward(
      RewardItem.sampleRewards.first,
    );
    expect(voucher, isNotNull);
    expect(pointsProvider.balance, 10);
    expect(pointsProvider.activeVouchersCount, 1);

    await pointsProvider.markVoucherUsed(voucher!.id);
    expect(pointsProvider.activeVouchersCount, 0);
  });

  testWidgets('ScanResultScreen displays Cardboard result and empty state properly',
      (WidgetTester tester) async {
    final auth = AuthProvider(_InMemoryAuthService());
    final points = PointsProvider(_InMemoryPointsService());
    await points.loadForUser('uid_1');

    final cardboardScan = ScanResultModel.fromPrediction(
      scanId: 'scan_cardboard',
      imagePath: '',
      prediction: const PredictionResponse(
        imageWidth: 512,
        imageHeight: 384,
        count: 1,
        detections: [
          Detection(
            classId: 2,
            label: 'Cardboard',
            confidence: 0.9158,
            box: [0.0, 1.7, 511.1, 384.0],
          ),
        ],
      ),
    );

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider.value(value: auth),
          ChangeNotifierProvider.value(value: points),
        ],
        child: MaterialApp(
          home: ScanResultScreen(scanResult: cardboardScan),
        ),
      ),
    );

    expect(find.text('Cardboard'), findsOneWidget);
    expect(find.text('91.6% Confidence'), findsOneWidget);
    expect(find.text('1 object detected'), findsOneWidget);
    expect(find.text('Confirm Scan (+10 Points)'), findsOneWidget);

    final emptyScan = ScanResultModel.fromPrediction(
      scanId: 'scan_none',
      imagePath: '',
      prediction: const PredictionResponse(
        imageWidth: 512,
        imageHeight: 384,
        count: 0,
        detections: [],
      ),
    );

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider.value(value: auth),
          ChangeNotifierProvider.value(value: points),
        ],
        child: MaterialApp(
          home: ScanResultScreen(scanResult: emptyScan),
        ),
      ),
    );

    expect(find.text('No recyclable materials detected.'), findsOneWidget);
    expect(find.text('Try Another Image'), findsOneWidget);
    expect(find.text('Confirm Scan (+10 Points)'), findsNothing);
  });

  test('StorageService persists theme preference only', () async {
    final storage = StorageService();
    await storage.saveThemeMode(ThemeMode.dark);
    expect(await storage.getThemeMode(), ThemeMode.dark);
  });

  testWidgets('Full flow: Register, Home, Rewards, Profile, and Settings updates',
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
