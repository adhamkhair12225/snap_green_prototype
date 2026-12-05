import 'package:flutter/foundation.dart';
import '../models/user_model.dart';
import '../services/auth_service.dart';

class AuthProvider extends ChangeNotifier {
  final AuthService _authService;

  UserModel? _currentUser;
  bool _isLoading = false;
  String? _errorMessage;

  AuthProvider(this._authService);

  UserModel? get currentUser => _currentUser;
  bool get isLoggedIn => _currentUser != null;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  String get userKey => _currentUser?.uid ?? '';

  Future<bool> restoreSession() async {
    _currentUser = await _authService.restoreSession();
    notifyListeners();
    return _currentUser != null;
  }

  Future<bool> register({
    required String fullName,
    required String username,
    required String email,
    required String phone,
    required String password,
  }) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    final result = await _authService.register(
      fullName: fullName,
      username: username,
      email: email,
      phone: phone,
      password: password,
    );

    _isLoading = false;
    if (result.success && result.user != null) {
      _currentUser = result.user;
      notifyListeners();
      return true;
    }

    _errorMessage = result.errorMessage;
    notifyListeners();
    return false;
  }

  Future<bool> login({
    required String identifier,
    required String password,
    required bool rememberMe,
  }) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    final result = await _authService.login(
      identifier: identifier,
      password: password,
      rememberMe: rememberMe,
    );

    _isLoading = false;
    if (result.success && result.user != null) {
      _currentUser = result.user;
      notifyListeners();
      return true;
    }

    _errorMessage = result.errorMessage;
    notifyListeners();
    return false;
  }

  Future<void> logout() async {
    await _authService.logout();
    _currentUser = null;
    _errorMessage = null;
    notifyListeners();
  }

  Future<AuthResult> updateUsername(String newUsername) async {
    final user = _currentUser;
    if (user == null) {
      return const AuthResult(success: false, errorMessage: 'Not logged in.');
    }
    final result = await _authService.updateUsername(
      currentUser: user,
      newUsername: newUsername,
    );
    if (result.success && result.user != null) {
      _currentUser = result.user;
      notifyListeners();
    }
    return result;
  }

  Future<AuthResult> updatePhone(String newPhone) async {
    final user = _currentUser;
    if (user == null) {
      return const AuthResult(success: false, errorMessage: 'Not logged in.');
    }
    final result = await _authService.updatePhone(
      currentUser: user,
      newPhone: newPhone,
    );
    if (result.success && result.user != null) {
      _currentUser = result.user;
      notifyListeners();
    }
    return result;
  }

  Future<AuthResult> updatePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    final user = _currentUser;
    if (user == null) {
      return const AuthResult(success: false, errorMessage: 'Not logged in.');
    }
    final result = await _authService.updatePassword(
      currentUser: user,
      currentPassword: currentPassword,
      newPassword: newPassword,
    );
    if (result.success && result.user != null) {
      _currentUser = result.user;
      notifyListeners();
    }
    return result;
  }

  Future<AuthResult> sendPasswordReset({required String identifier}) {
    return _authService.sendPasswordReset(identifier: identifier);
  }

  void syncPointsBalance(int newBalance) {
    final user = _currentUser;
    if (user == null || user.pointsBalance == newBalance) return;
    _currentUser = user.copyWith(pointsBalance: newBalance);
    notifyListeners();
  }

  void clearError() {
    if (_errorMessage != null) {
      _errorMessage = null;
      notifyListeners();
    }
  }
}
