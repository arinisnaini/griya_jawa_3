import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';

/// Logged-in user, persisted to browser storage so a refresh keeps the session.
class Session {
  static Map<String, dynamic>? currentUser;
  static const _key = 'kj_session';

  static bool get isLoggedIn => currentUser != null;

  static String? get userId => currentUser?['id']?.toString();

  static String get name => currentUser?['full_name']?.toString() ?? 'Pengguna';

  static List<String> get roles {
    final u = currentUser;
    if (u == null) return const [];
    final r = u['user_role'] ?? u['role'];
    if (r is List) return r.map((e) => e.toString()).toList();
    return const [];
  }

  static bool get isAdmin => roles.contains('admin');
  static bool get isWorker => roles.contains('worker');

  /// Restore from storage at app start.
  static Future<void> restore() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final s = prefs.getString(_key);
      if (s != null) currentUser = Map<String, dynamic>.from(jsonDecode(s));
    } catch (_) {
      currentUser = null;
    }
  }

  /// Save the logged-in user (minimal fields only — no password hash).
  static Future<void> setUser(Map<String, dynamic> user) async {
    currentUser = {
      'id': user['id'],
      'full_name': user['full_name'],
      'email': user['email'],
      'user_role': user['user_role'] ?? user['role'],
    };
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_key, jsonEncode(currentUser));
    } catch (_) {}
  }

  static Future<void> logout() async {
    currentUser = null;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_key);
    } catch (_) {}
  }
}
