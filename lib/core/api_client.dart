import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

/// Error dari API, sudah berisi pesan yang siap ditampilkan ke pengguna.
class ApiException implements Exception {
  ApiException(this.message, {this.statusCode, this.errors = const {}});

  final String message;
  final int? statusCode;
  final Map<String, List<String>> errors;

  bool get isUnauthorized => statusCode == 401;

  /// Pesan error pertama untuk sebuah field form (dari validasi Laravel 422).
  String? fieldError(String field) => errors[field]?.first;

  @override
  String toString() => message;
}

/// File gambar yang akan diunggah (dibaca sebagai bytes agar jalan di semua platform).
class UploadFile {
  UploadFile({required this.bytes, required this.filename});

  final Uint8List bytes;
  final String filename;
}

/// HTTP client untuk REST API Laravel Ruang Mode.
/// Menyimpan alamat server & token Sanctum di SharedPreferences.
class ApiClient {
  ApiClient(this._prefs) : _baseUrl = _prefs.getString(_kBaseUrl) ?? defaultBaseUrl, _token = _prefs.getString(_kToken);

  // v2: abaikan alamat server lama (laptop) yang tersimpan dari versi sebelumnya
  static const _kBaseUrl = 'server_base_url_v2';
  static const _kToken = 'auth_token';
  static const _timeout = Duration(seconds: 20);

  final SharedPreferences _prefs;
  final http.Client _http = http.Client();

  String _baseUrl;
  String? _token;

  /// Alamat server aktif, bisa diamati oleh widget (mis. menu Akun).
  late final ValueNotifier<String> baseUrlListenable = ValueNotifier(_baseUrl);

  /// Dipanggil ketika server membalas 401 (token kedaluwarsa / dicabut).
  VoidCallback? onUnauthorized;

  /// Alamat server bawaan yang ditanam saat build, untuk HP fisik:
  /// `flutter build apk --dart-define=API_BASE_URL=http://192.168.1.5:8100`
  static const _buildTimeBaseUrl = String.fromEnvironment('API_BASE_URL');

  /// Tanpa API_BASE_URL: emulator Android mengakses komputer host lewat 10.0.2.2.
  static String get defaultBaseUrl {
    if (_buildTimeBaseUrl.isNotEmpty) return _buildTimeBaseUrl;
    if (kIsWeb) return 'http://127.0.0.1:8100';
    if (defaultTargetPlatform == TargetPlatform.android) return 'http://10.0.2.2:8100';
    return 'http://127.0.0.1:8100';
  }

  String get baseUrl => _baseUrl;
  String? get token => _token;
  bool get hasToken => _token != null;

  Future<void> setBaseUrl(String url) async {
    var clean = url.trim();
    while (clean.endsWith('/')) {
      clean = clean.substring(0, clean.length - 1);
    }
    if (clean.endsWith('/api')) clean = clean.substring(0, clean.length - 4);
    if (!clean.startsWith('http')) clean = 'http://$clean';
    _baseUrl = clean;
    baseUrlListenable.value = clean;
    await _prefs.setString(_kBaseUrl, clean);
  }

  Future<void> setToken(String? token) async {
    _token = token;
    if (token == null) {
      await _prefs.remove(_kToken);
    } else {
      await _prefs.setString(_kToken, token);
    }
  }

  Uri _uri(String path, [Map<String, dynamic>? query]) {
    final params = <String, String>{};
    query?.forEach((key, value) {
      if (value != null && value.toString().isNotEmpty) params[key] = value.toString();
    });
    return Uri.parse('$_baseUrl/api$path').replace(queryParameters: params.isEmpty ? null : params);
  }

  Map<String, String> _headers({bool json = true}) => {
    'Accept': 'application/json',
    if (json) 'Content-Type': 'application/json',
    if (_token != null) 'Authorization': 'Bearer $_token',
  };

  Future<dynamic> get(String path, {Map<String, dynamic>? query}) =>
      _send(() => _http.get(_uri(path, query), headers: _headers()));

  Future<dynamic> post(String path, [Map<String, dynamic>? body]) =>
      _send(() => _http.post(_uri(path), headers: _headers(), body: jsonEncode(body ?? {})));

  Future<dynamic> put(String path, [Map<String, dynamic>? body]) =>
      _send(() => _http.put(_uri(path), headers: _headers(), body: jsonEncode(body ?? {})));

  Future<dynamic> patch(String path, [Map<String, dynamic>? body]) =>
      _send(() => _http.patch(_uri(path), headers: _headers(), body: jsonEncode(body ?? {})));

  Future<dynamic> delete(String path) => _send(() => _http.delete(_uri(path), headers: _headers()));

  /// Kirim form multipart (untuk upload gambar). Untuk update gunakan
  /// [method] = 'PUT' — dikirim sebagai POST + `_method=PUT` (method spoofing Laravel).
  Future<dynamic> multipart(
    String path, {
    required Map<String, String> fields,
    UploadFile? file,
    String fileField = 'image',
    String method = 'POST',
  }) {
    return _send(() async {
      final request = http.MultipartRequest('POST', _uri(path))
        ..headers.addAll(_headers(json: false))
        ..fields.addAll(fields);
      if (method != 'POST') request.fields['_method'] = method;
      if (file != null) {
        request.files.add(http.MultipartFile.fromBytes(fileField, file.bytes, filename: file.filename));
      }
      return http.Response.fromStream(await _http.send(request));
    });
  }

  /// Unduh file biner (mis. laporan Excel).
  Future<Uint8List> download(String path, {Map<String, dynamic>? query}) async {
    final response = await _raw(() => _http.get(_uri(path, query), headers: _headers(json: false)));
    if (response.statusCode >= 400) _throwFor(response);
    return response.bodyBytes;
  }

  Future<http.Response> _raw(Future<http.Response> Function() request) async {
    try {
      return await request().timeout(_timeout);
    } on ApiException {
      rethrow;
    } on TimeoutException {
      throw ApiException('Server terlalu lama merespons. Periksa koneksi internet lalu coba lagi.');
    } catch (e) {
      throw ApiException('Tidak dapat terhubung ke server ($_baseUrl). Periksa koneksi atau alamat server.');
    }
  }

  Future<dynamic> _send(Future<http.Response> Function() request) async {
    final response = await _raw(request);
    if (response.statusCode >= 400) _throwFor(response);
    if (response.bodyBytes.isEmpty) return null;
    try {
      return jsonDecode(utf8.decode(response.bodyBytes));
    } on FormatException {
      // Mis. alamat server salah dan yang menjawab adalah halaman HTML biasa
      throw ApiException('Server di $_baseUrl tidak mengirim data yang dikenali. Periksa alamat server.');
    }
  }

  Never _throwFor(http.Response response) {
    Map<String, dynamic>? body;
    try {
      final decoded = jsonDecode(utf8.decode(response.bodyBytes));
      if (decoded is Map<String, dynamic>) body = decoded;
    } catch (_) {}

    final errors = <String, List<String>>{};
    final rawErrors = body?['errors'];
    if (rawErrors is Map) {
      rawErrors.forEach((key, value) {
        errors[key.toString()] = value is List ? value.map((e) => e.toString()).toList() : [value.toString()];
      });
    }

    final status = response.statusCode;
    if (status == 401) onUnauthorized?.call();

    String message;
    if (errors.isNotEmpty) {
      message = errors.values.map((e) => e.first).toSet().join('\n');
    } else if (body?['message'] is String && (body!['message'] as String).isNotEmpty && status < 500) {
      message = body['message'] as String;
    } else {
      message = switch (status) {
        401 => 'Sesi berakhir, silakan masuk kembali.',
        403 => 'Anda tidak memiliki akses.',
        404 => 'Data tidak ditemukan.',
        429 => 'Terlalu banyak percobaan, coba lagi sebentar.',
        _ => 'Terjadi kesalahan pada server ($status).',
      };
    }
    throw ApiException(message, statusCode: status, errors: errors);
  }
}
