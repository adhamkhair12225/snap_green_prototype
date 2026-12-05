import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/points_history_model.dart';
import '../models/reward_model.dart';
import '../models/user_model.dart';

/// Stores UI preferences and per-user profile data (points, scan history, vouchers)
/// keyed by the Firebase Auth user UID.
class StorageService {
  static const String _themeModeKey = 'greensnap_theme_mode';
  static const String _notificationsKey = 'greensnap_notifications_enabled';
  static const String _rememberMeKey = 'greensnap_remember_me';
  static const String _usernameEmailMapKey = 'greensnap_username_email_map';

  String _profileKey(String uid) => 'greensnap_profile_$uid';
  String _historyKey(String uid) => 'greensnap_history_$uid';
  String _vouchersKey(String uid) => 'greensnap_vouchers_$uid';

  Future<SharedPreferences> get _prefs => SharedPreferences.getInstance();

  // --- UI Preferences ---

  Future<ThemeMode> getThemeMode() async {
    final prefs = await _prefs;
    final value = prefs.getString(_themeModeKey);
    switch (value) {
      case 'light':
        return ThemeMode.light;
      case 'dark':
        return ThemeMode.dark;
      case 'system':
      default:
        return ThemeMode.system;
    }
  }

  Future<void> saveThemeMode(ThemeMode mode) async {
    final prefs = await _prefs;
    final value = switch (mode) {
      ThemeMode.light => 'light',
      ThemeMode.dark => 'dark',
      ThemeMode.system => 'system',
    };
    await prefs.setString(_themeModeKey, value);
  }

  Future<bool> getNotificationsEnabled() async {
    final prefs = await _prefs;
    return prefs.getBool(_notificationsKey) ?? true;
  }

  Future<void> saveNotificationsEnabled(bool enabled) async {
    final prefs = await _prefs;
    await prefs.setBool(_notificationsKey, enabled);
  }

  Future<bool> getRememberMe() async {
    final prefs = await _prefs;
    return prefs.getBool(_rememberMeKey) ?? true;
  }

  Future<void> saveRememberMe(bool rememberMe) async {
    final prefs = await _prefs;
    await prefs.setBool(_rememberMeKey, rememberMe);
  }

  // --- User Profile (includes pointsBalance) ---

  Future<UserModel?> getUserProfile(String uid) async {
    if (uid.isEmpty) return null;
    final prefs = await _prefs;
    final raw = prefs.getString(_profileKey(uid));
    if (raw == null || raw.isEmpty) return null;
    final map = jsonDecode(raw) as Map<String, dynamic>;
    return UserModel.fromMap(map, docId: uid);
  }

  Future<void> saveUserProfile(UserModel user) async {
    if (user.uid.isEmpty) return;
    final prefs = await _prefs;
    await prefs.setString(_profileKey(user.uid), jsonEncode(user.toMap()));
    if (user.username.isNotEmpty && user.email.isNotEmpty) {
      await saveUsernameEmailMapping(user.username, user.email);
    }
  }

  Future<void> saveUsernameEmailMapping(String username, String email) async {
    final prefs = await _prefs;
    final raw = prefs.getString(_usernameEmailMapKey);
    final Map<String, dynamic> map =
        (raw != null && raw.isNotEmpty) ? jsonDecode(raw) : {};
    map[username.trim().toLowerCase()] = email.trim().toLowerCase();
    await prefs.setString(_usernameEmailMapKey, jsonEncode(map));
  }

  Future<String?> getEmailForUsername(String username) async {
    final prefs = await _prefs;
    final raw = prefs.getString(_usernameEmailMapKey);
    if (raw == null || raw.isEmpty) return null;
    final map = jsonDecode(raw) as Map<String, dynamic>;
    return map[username.trim().toLowerCase()] as String?;
  }

  // --- Points History & Vouchers ---

  Future<List<PointsHistoryItem>> getPointsHistory(String uid) async {
    if (uid.isEmpty) return [];
    final prefs = await _prefs;
    final raw = prefs.getString(_historyKey(uid));
    if (raw == null || raw.isEmpty) return [];
    final List<dynamic> decoded = jsonDecode(raw) as List<dynamic>;
    return decoded
        .map((e) => PointsHistoryItem.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<void> savePointsHistory(
    String uid,
    List<PointsHistoryItem> history,
  ) async {
    if (uid.isEmpty) return;
    final prefs = await _prefs;
    await prefs.setString(
      _historyKey(uid),
      jsonEncode(history.map((h) => h.toJson()).toList()),
    );
  }

  Future<List<VoucherItem>> getVouchers(String uid) async {
    if (uid.isEmpty) return [];
    final prefs = await _prefs;
    final raw = prefs.getString(_vouchersKey(uid));
    if (raw == null || raw.isEmpty) return [];
    final List<dynamic> decoded = jsonDecode(raw) as List<dynamic>;
    return decoded.map((e) {
      final map = e as Map<String, dynamic>;
      return VoucherItem(
        id: map['id'] as String? ?? '',
        title: map['title'] as String? ?? '',
        code: map['code'] as String? ?? 'GS-0000',
        pointsCost: (map['pointsCost'] as num?)?.toInt() ?? 0,
        redeemedAt: DateTime.tryParse(map['redeemedAt'] as String? ?? '') ??
            DateTime.now(),
        isUsed: map['isUsed'] as bool? ?? false,
      );
    }).toList();
  }

  Future<void> saveVouchers(String uid, List<VoucherItem> vouchers) async {
    if (uid.isEmpty) return;
    final prefs = await _prefs;
    final encoded = jsonEncode(
      vouchers
          .map(
            (v) => {
              'id': v.id,
              'title': v.title,
              'code': v.code,
              'pointsCost': v.pointsCost,
              'redeemedAt': v.redeemedAt.toIso8601String(),
              'isUsed': v.isUsed,
            },
          )
          .toList(),
    );
    await prefs.setString(_vouchersKey(uid), encoded);
  }
}
