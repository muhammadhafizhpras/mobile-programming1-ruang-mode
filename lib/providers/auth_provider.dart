import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/api_client.dart';
import '../models/user.dart';

/// State login. Token Sanctum disimpan di perangkat sehingga
/// pengguna tetap masuk setelah aplikasi ditutup ("remember me").
class AuthProvider extends ChangeNotifier {
  AuthProvider(this._api, this._prefs) {
    _api.onUnauthorized = _handleUnauthorized;
  }

  static const _kUser = 'auth_user';

  final ApiClient _api;
  final SharedPreferences _prefs;

  AppUser? _user;
  bool _ready = false;

  AppUser? get user => _user;
  bool get isLoggedIn => _user != null;
  bool get isAdmin => _user?.isAdmin ?? false;
  bool get ready => _ready;

  /// Muat sesi tersimpan. Aplikasi langsung tampil memakai data user yang
  /// tersimpan; data terbaru diambil dari server di belakang layar sehingga
  /// pengguna tidak tertahan di layar pembuka saat koneksi lambat/terputus.
  Future<void> init() async {
    final cached = _prefs.getString(_kUser);
    if (_api.hasToken && cached != null) {
      try {
        _user = AppUser.fromJson(jsonDecode(cached) as Map<String, dynamic>);
      } catch (_) {
        await _clear();
      }
    }
    _ready = true;
    notifyListeners();

    if (_user != null) {
      refreshUser().catchError((Object e) {
        // 401 sudah ditangani onUnauthorized; error jaringan diabaikan (pakai data tersimpan)
      });
    }
  }

  Future<void> refreshUser() async {
    final json = await _api.get('/me') as Map<String, dynamic>;
    await _setUser(AppUser.fromJson(json['data']));
  }

  Future<void> login(String email, String password) async {
    final json = await _api.post('/login', {
      'email': email.trim(),
      'password': password,
      'device_name': 'ruang-mode-mobile',
    }) as Map<String, dynamic>;
    await _api.setToken(json['token']);
    await _setUser(AppUser.fromJson(json['user']));
  }

  Future<void> register(Map<String, dynamic> data) async {
    final json = await _api.post('/register', {...data, 'device_name': 'ruang-mode-mobile'}) as Map<String, dynamic>;
    await _api.setToken(json['token']);
    await _setUser(AppUser.fromJson(json['user']));
  }

  Future<String> updateProfile({required String name, String? phone, String? address}) async {
    final json = await _api.put('/profile', {'name': name, 'phone': phone, 'address': address}) as Map<String, dynamic>;
    await _setUser(AppUser.fromJson(json['data']));
    return json['message'];
  }

  Future<String> changePassword(String current, String password, String confirmation) async {
    final json = await _api.put('/profile/password', {
      'current_password': current,
      'password': password,
      'password_confirmation': confirmation,
    }) as Map<String, dynamic>;
    return json['message'];
  }

  Future<void> logout() async {
    try {
      await _api.post('/logout');
    } catch (_) {
      // Tetap keluar secara lokal walau server tidak terjangkau
    }
    await _clear();
  }

  Future<void> _setUser(AppUser user) async {
    _user = user;
    await _prefs.setString(_kUser, jsonEncode(user.toJson()));
    notifyListeners();
  }

  Future<void> _clear() async {
    _user = null;
    await _api.setToken(null);
    await _prefs.remove(_kUser);
    notifyListeners();
  }

  void _handleUnauthorized() {
    if (_user != null) _clear();
  }
}
