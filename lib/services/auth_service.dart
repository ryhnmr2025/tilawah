import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/app_user.dart';
import 'bookmark_service.dart';

class AuthException implements Exception {
  final String message;
  const AuthException(this.message);

  @override
  String toString() => message;
}

/// Akun disimpan lokal di SharedPreferences.
/// Password tidak disimpan apa adanya, hanya hash SHA-256.
class AuthService {
  AuthService._();
  static final AuthService instance = AuthService._();

  static const _usersKey = 'users';
  static const _sessionKey = 'session_email';

  AppUser? _currentUser;
  AppUser? get currentUser => _currentUser;

  String _normalize(String email) => email.trim().toLowerCase();

  String _hash(String email, String password) =>
      sha256.convert(utf8.encode('$email:$password:tilawah')).toString();

  Future<Map<String, AppUser>> _loadUsers() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_usersKey);
    if (raw == null) return {};

    final data = jsonDecode(raw) as Map<String, dynamic>;
    return data.map(
      (email, json) =>
          MapEntry(email, AppUser.fromJson(json as Map<String, dynamic>)),
    );
  }

  Future<void> _saveUsers(Map<String, AppUser> users) async {
    final prefs = await SharedPreferences.getInstance();
    final data = users.map((email, user) => MapEntry(email, user.toJson()));
    await prefs.setString(_usersKey, jsonEncode(data));
  }

  Future<void> register({
    required String name,
    required String email,
    required String password,
  }) async {
    final key = _normalize(email);
    final users = await _loadUsers();

    if (users.containsKey(key)) {
      throw const AuthException('Email sudah terdaftar, silakan login.');
    }

    users[key] = AppUser(
      name: name.trim(),
      email: key,
      passwordHash: _hash(key, password),
      createdAt: DateTime.now(),
    );
    await _saveUsers(users);
  }

  Future<AppUser> login({
    required String email,
    required String password,
  }) async {
    final key = _normalize(email);
    final user = (await _loadUsers())[key];

    if (user == null || user.passwordHash != _hash(key, password)) {
      throw const AuthException('Email atau password salah.');
    }

    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_sessionKey, key);
    _currentUser = user;
    await BookmarkService.instance.loadFor(key);
    return user;
  }

  /// Dipanggil splash screen untuk cek apakah masih ada sesi login.
  Future<AppUser?> restoreSession() async {
    final prefs = await SharedPreferences.getInstance();
    final email = prefs.getString(_sessionKey);
    if (email == null) return null;

    final user = (await _loadUsers())[email];
    if (user == null) {
      // akun sudah tidak ada, sesi lama dibuang
      await prefs.remove(_sessionKey);
      return null;
    }
    _currentUser = user;
    await BookmarkService.instance.loadFor(email);
    return user;
  }

  Future<void> logout() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_sessionKey);
    _currentUser = null;
    BookmarkService.instance.clear();
  }
}
