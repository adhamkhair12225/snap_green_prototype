import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../models/user_model.dart';
import 'storage_service.dart';

class AuthResult {
  final bool success;
  final String? errorMessage;
  final UserModel? user;

  const AuthResult({
    required this.success,
    this.errorMessage,
    this.user,
  });
}

/// Authentication contract implemented with Firebase Auth + Firestore profile doc.
abstract class AuthService {
  Future<UserModel?> restoreSession();

  Future<AuthResult> register({
    required String fullName,
    required String username,
    required String email,
    required String phone,
    required String password,
  });

  Future<AuthResult> login({
    required String identifier,
    required String password,
    required bool rememberMe,
  });

  Future<void> logout();

  Future<AuthResult> updateUsername({
    required UserModel currentUser,
    required String newUsername,
  });

  Future<AuthResult> updatePhone({
    required UserModel currentUser,
    required String newPhone,
  });

  Future<AuthResult> updatePassword({
    required UserModel currentUser,
    required String currentPassword,
    required String newPassword,
  });

  Future<AuthResult> sendPasswordReset({
    required String identifier,
  });
}

class FirebaseAuthService implements AuthService {
  final FirebaseAuth _auth;
  final FirebaseFirestore _firestore;
  final StorageService _storage;

  FirebaseAuthService(
    this._storage, {
    FirebaseAuth? auth,
    FirebaseFirestore? firestore,
  })  : _auth = auth ?? FirebaseAuth.instance,
        _firestore = firestore ?? FirebaseFirestore.instance;

  DocumentReference<Map<String, dynamic>> _userDoc(String uid) =>
      _firestore.collection('users').doc(uid);

  @override
  Future<UserModel?> restoreSession() async {
    final firebaseUser = _auth.currentUser;
    if (firebaseUser == null) return null;

    final rememberMe = await _storage.getRememberMe();
    if (!rememberMe) {
      await _auth.signOut();
      return null;
    }

    return _loadOrCreateProfile(firebaseUser);
  }

  @override
  Future<AuthResult> register({
    required String fullName,
    required String username,
    required String email,
    required String phone,
    required String password,
  }) async {
    try {
      final cleanEmail = email.trim().toLowerCase();
      final cleanUsername = username.trim();

      final credential = await _auth.createUserWithEmailAndPassword(
        email: cleanEmail,
        password: password,
      );

      final firebaseUser = credential.user;
      if (firebaseUser == null) {
        return const AuthResult(
          success: false,
          errorMessage: 'Registration failed. Please try again.',
        );
      }

      await firebaseUser.updateDisplayName(cleanUsername);

      final newUser = UserModel(
        uid: firebaseUser.uid,
        fullName: fullName.trim(),
        username: cleanUsername,
        email: cleanEmail,
        phone: phone.trim(),
        pointsBalance: 0,
      );

      // Save initial Firestore profile with 0 points (rules enforce pointsBalance == 0).
      try {
        await _userDoc(firebaseUser.uid).set({
          ...newUser.toMap(),
          'pointsBalance': 0,
          'createdAt': FieldValue.serverTimestamp(),
        });
      } catch (_) {
        // Keep local cache synced even if Firestore isn't provisioned yet.
      }

      await _storage.saveUserProfile(newUser);
      await _storage.saveRememberMe(true);
      return AuthResult(success: true, user: newUser);
    } on FirebaseAuthException catch (e) {
      return AuthResult(
        success: false,
        errorMessage: _mapAuthError(e),
      );
    } catch (e) {
      return AuthResult(
        success: false,
        errorMessage: 'Registration error: $e',
      );
    }
  }

  @override
  Future<AuthResult> login({
    required String identifier,
    required String password,
    required bool rememberMe,
  }) async {
    try {
      final resolvedEmail = await _resolveEmail(identifier);
      if (resolvedEmail == null) {
        return const AuthResult(
          success: false,
          errorMessage:
              'Username not found on this device. Please log in with your email.',
        );
      }

      final credential = await _auth.signInWithEmailAndPassword(
        email: resolvedEmail,
        password: password,
      );

      final firebaseUser = credential.user;
      if (firebaseUser == null) {
        return const AuthResult(
          success: false,
          errorMessage: 'Login failed. Please try again.',
        );
      }

      await _storage.saveRememberMe(rememberMe);
      final userModel = await _loadOrCreateProfile(firebaseUser);
      return AuthResult(success: true, user: userModel);
    } on FirebaseAuthException catch (e) {
      return AuthResult(
        success: false,
        errorMessage: _mapAuthError(e),
      );
    } catch (e) {
      return AuthResult(
        success: false,
        errorMessage: 'Login error: $e',
      );
    }
  }

  @override
  Future<void> logout() async {
    await _auth.signOut();
  }

  @override
  Future<AuthResult> updateUsername({
    required UserModel currentUser,
    required String newUsername,
  }) async {
    final cleanName = newUsername.trim();
    try {
      await _auth.currentUser?.updateDisplayName(cleanName);
      await _userDoc(currentUser.uid).set(
        {
          'username': cleanName,
          'usernameLower': cleanName.toLowerCase(),
        },
        SetOptions(merge: true),
      );
    } catch (_) {}

    final updated = currentUser.copyWith(username: cleanName);
    await _storage.saveUserProfile(updated);
    return AuthResult(success: true, user: updated);
  }

  @override
  Future<AuthResult> updatePhone({
    required UserModel currentUser,
    required String newPhone,
  }) async {
    final cleanPhone = newPhone.trim();
    try {
      await _userDoc(currentUser.uid).set(
        {'phone': cleanPhone},
        SetOptions(merge: true),
      );
    } catch (_) {}

    final updated = currentUser.copyWith(phone: cleanPhone);
    await _storage.saveUserProfile(updated);
    return AuthResult(success: true, user: updated);
  }

  @override
  Future<AuthResult> updatePassword({
    required UserModel currentUser,
    required String currentPassword,
    required String newPassword,
  }) async {
    try {
      final firebaseUser = _auth.currentUser;
      final email = firebaseUser?.email ?? currentUser.email;
      if (firebaseUser == null || email.isEmpty) {
        return const AuthResult(
          success: false,
          errorMessage: 'Session expired. Please log in again.',
        );
      }

      final credential = EmailAuthProvider.credential(
        email: email,
        password: currentPassword,
      );
      await firebaseUser.reauthenticateWithCredential(credential);
      await firebaseUser.updatePassword(newPassword);

      return AuthResult(success: true, user: currentUser);
    } on FirebaseAuthException catch (e) {
      return AuthResult(
        success: false,
        errorMessage: _mapAuthError(e),
      );
    } catch (e) {
      return AuthResult(
        success: false,
        errorMessage: 'Failed to update password: $e',
      );
    }
  }

  @override
  Future<AuthResult> sendPasswordReset({required String identifier}) async {
    try {
      final email = await _resolveEmail(identifier);
      if (email == null) {
        return const AuthResult(
          success: false,
          errorMessage: 'Please enter a valid registered email address.',
        );
      }

      await _auth.sendPasswordResetEmail(email: email);
      return const AuthResult(success: true);
    } on FirebaseAuthException catch (e) {
      return AuthResult(
        success: false,
        errorMessage: _mapAuthError(e),
      );
    } catch (e) {
      return AuthResult(
        success: false,
        errorMessage: 'Failed to send reset email: $e',
      );
    }
  }

  Future<String?> _resolveEmail(String identifier) async {
    final clean = identifier.trim();
    if (clean.contains('@')) {
      return clean.toLowerCase();
    }
    return _storage.getEmailForUsername(clean);
  }

  Future<UserModel> _loadOrCreateProfile(User firebaseUser) async {
    try {
      final doc = await _userDoc(firebaseUser.uid).get();
      if (doc.exists && doc.data() != null) {
        final model = UserModel.fromMap(doc.data()!, docId: doc.id);
        await _storage.saveUserProfile(model);
        return model;
      }
    } catch (_) {}

    final saved = await _storage.getUserProfile(firebaseUser.uid);
    if (saved != null) return saved;

    final created = UserModel(
      uid: firebaseUser.uid,
      fullName: firebaseUser.displayName ?? 'GreenSnap User',
      username: firebaseUser.displayName ??
          (firebaseUser.email?.split('@').first ?? 'user'),
      email: firebaseUser.email ?? '',
      phone: firebaseUser.phoneNumber ?? '',
      pointsBalance: 0,
    );
    await _storage.saveUserProfile(created);
    return created;
  }

  String _mapAuthError(FirebaseAuthException e) {
    switch (e.code) {
      case 'email-already-in-use':
        return 'This email is already registered.';
      case 'invalid-email':
        return 'Please enter a valid email address.';
      case 'weak-password':
        return 'Password is too weak. Use at least 6 characters.';
      case 'user-not-found':
      case 'wrong-password':
      case 'invalid-credential':
        return 'Incorrect email/username or password.';
      case 'too-many-requests':
        return 'Too many attempts. Please wait a moment and try again.';
      case 'network-request-failed':
        return 'Network error. Please check your internet connection.';
      default:
        return e.message ?? 'Authentication error (${e.code}).';
    }
  }
}
