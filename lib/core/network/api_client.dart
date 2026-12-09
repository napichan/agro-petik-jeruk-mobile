import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:http_parser/http_parser.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Kesalahan yang berasal dari backend atau koneksi.
///
/// [message] sudah siap ditampilkan ke pengguna (Bahasa Indonesia).
class ApiException implements Exception {
  ApiException(this.message, {this.statusCode});

  final String message;
  final int? statusCode;

  bool get isUnauthorized => statusCode == 401;

  @override
  String toString() => message;
}

/// Klien HTTP tunggal untuk seluruh aplikasi.
///
/// - Menyimpan token Bearer di SharedPreferences.
/// - Mengubah pesan error backend menjadi [ApiException].
/// - Menentukan base URL otomatis sesuai platform (emulator Android
///   memakai 10.0.2.2, bukan localhost).
class ApiClient {
  ApiClient._();

  static final ApiClient instance = ApiClient._();

  static const String _tokenKey = 'auth_token';
  static const String _baseUrlOverride = String.fromEnvironment('API_BASE_URL');
  static const String _productionBaseUrl =
      'https://backend-agrowisata-jeruk-production.up.railway.app';

  Future<void>? _initializing;
  String? _token;

  /// Token sesi saat ini (null jika belum login).
  String? get token => _token;

  bool get hasToken => _token != null && _token!.isNotEmpty;

  String get baseUrl {
    if (_baseUrlOverride.isNotEmpty) {
      return _baseUrlOverride.replaceAll(RegExp(r'/+$'), '');
    }

    if (kReleaseMode) {
      return _productionBaseUrl;
    }

    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      return 'http://10.0.2.2:5000';
    }

    return 'http://localhost:5000';
  }

  /// Memuat token tersimpan. Aman dipanggil berkali-kali.
  Future<void> ensureInitialized() {
    return _initializing ??= _loadToken();
  }

  Future<void> _loadToken() async {
    final prefs = await SharedPreferences.getInstance();
    _token = prefs.getString(_tokenKey);
  }

  Future<void> saveToken(String tokenValue) async {
    await ensureInitialized();
    _token = tokenValue;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_tokenKey, tokenValue);
  }

  Future<void> clearToken() async {
    await ensureInitialized();
    _token = null;
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_tokenKey);
  }

  /// URL publik untuk path relatif dari backend (mis. bukti transfer).
  String resolveUrl(String path) {
    if (path.startsWith('http://') || path.startsWith('https://')) return path;
    return '$baseUrl/${path.replaceAll(RegExp(r'^/+'), '')}';
  }

  Future<Map<String, dynamic>> getJson(String path) {
    return _send(() => _client.get(_uri(path), headers: _headers()));
  }

  Future<Map<String, dynamic>> postJson(
    String path, {
    Map<String, dynamic>? body,
  }) {
    return _send(
      () => _client.post(
        _uri(path),
        headers: _headers(json: true),
        body: jsonEncode(body ?? <String, dynamic>{}),
      ),
    );
  }

  Future<Map<String, dynamic>> patchJson(
    String path, {
    Map<String, dynamic>? body,
  }) {
    return _send(
      () => _client.patch(
        _uri(path),
        headers: _headers(json: true),
        body: jsonEncode(body ?? <String, dynamic>{}),
      ),
    );
  }

  Future<Map<String, dynamic>> deleteJson(String path) {
    return _send(() => _client.delete(_uri(path), headers: _headers()));
  }

  /// Unggah satu berkas (multipart) dengan field tertentu.
  Future<Map<String, dynamic>> uploadFile(
    String path, {
    required String field,
    required Uint8List bytes,
    required String filename,
    Map<String, String>? fields,
  }) async {
    await ensureInitialized();

    final request = http.MultipartRequest('POST', _uri(path))
      ..headers.addAll(_headers())
      ..fields.addAll(fields ?? const {})
      ..files.add(
        http.MultipartFile.fromBytes(
          field,
          bytes,
          filename: filename,
          contentType: _contentTypeFor(filename),
        ),
      );

    final streamed = await _client.send(request).timeout(_timeout);
    final response = await http.Response.fromStream(streamed);

    return _decode(response);
  }

  final http.Client _client = http.Client();
  static const Duration _timeout = Duration(seconds: 20);

  Uri _uri(String path) {
    final clean = path.startsWith('/') ? path : '/$path';
    return Uri.parse('$baseUrl$clean');
  }

  Map<String, String> _headers({bool json = false}) {
    return {
      'Accept': 'application/json',
      if (json) 'Content-Type': 'application/json',
      if (hasToken) 'Authorization': 'Bearer $_token',
    };
  }

  MediaType _contentTypeFor(String filename) {
    final lower = filename.toLowerCase();

    if (lower.endsWith('.png')) return MediaType('image', 'png');
    if (lower.endsWith('.webp')) return MediaType('image', 'webp');
    if (lower.endsWith('.pdf')) return MediaType('application', 'pdf');
    return MediaType('image', 'jpeg');
  }

  Future<Map<String, dynamic>> _send(
    Future<http.Response> Function() request,
  ) async {
    await ensureInitialized();

    try {
      final response = await request().timeout(_timeout);
      return _decode(response);
    } on TimeoutException {
      throw ApiException(
        'Server tidak merespons. Periksa koneksi lalu muat ulang.',
      );
    } on http.ClientException {
      throw ApiException(
        'Tidak dapat terhubung ke server. Periksa koneksi internet Anda.',
      );
    } catch (error) {
      if (error is ApiException) rethrow;
      throw ApiException(
        'Tidak ada koneksi internet. Periksa jaringan lalu muat ulang.',
      );
    }
  }

  Map<String, dynamic> _decode(http.Response response) {
    final body = response.body;

    Map<String, dynamic>? json;
    if (body.isNotEmpty) {
      try {
        final decoded = jsonDecode(body);
        if (decoded is Map<String, dynamic>) json = decoded;
      } on FormatException {
        json = null;
      }
    }

    if (response.statusCode >= 200 && response.statusCode < 300) {
      return json ?? <String, dynamic>{};
    }

    if (response.statusCode == 401 && hasToken) {
      // Token kedaluwarsa/dicabut: bersihkan agar aplikasi minta login ulang.
      unawaited(clearToken());
    }

    throw ApiException(
      (json?['message'] as String?)?.trim().isNotEmpty == true
          ? json!['message'] as String
          : 'Terjadi kesalahan pada server (${response.statusCode}).',
      statusCode: response.statusCode,
    );
  }
}
