import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';

import '../../../../core/network/api_client.dart';
import '../../domain/entities/account.dart';
import '../../domain/entities/register_result.dart';
import 'auth_data_source.dart';

export '../../domain/entities/account.dart';
export '../../domain/entities/register_result.dart';

/// Autentikasi pengguna melalui backend Agro Wisata Jeruk.
///
/// Token disimpan oleh [ApiClient] sehingga permintaan lain otomatis memakai
/// header Authorization. Satu instance dipakai bersama seluruh aplikasi.
class AuthService implements AuthDataSource {
  AuthService._();

  static final AuthService instance = AuthService._();

  static const String _googleWebClientId = String.fromEnvironment(
    'GOOGLE_WEB_CLIENT_ID',
  );
  static const String _googleServerClientId = String.fromEnvironment(
    'GOOGLE_SERVER_CLIENT_ID',
  );

  Future<void>? _googleInitFuture;
  bool _googleInitialized = false;

  /// Muat SDK Google lebih awal agar popup OAuth tidak diblokir browser saat tombol diklik.
  Future<void> warmUpGoogleSignIn() {
    return _ensureGoogleInitialized().catchError((_) {});
  }

  Future<void> _ensureGoogleInitialized() {
    if (_googleInitialized) return Future<void>.value();
    return _googleInitFuture ??= _runGoogleInitialize();
  }

  Future<void> _runGoogleInitialize() async {
    try {
      await GoogleSignIn.instance.initialize(
        clientId: kIsWeb && _googleWebClientId.isNotEmpty
            ? _googleWebClientId
            : null,
        serverClientId: _googleServerClientId.isNotEmpty
            ? _googleServerClientId
            : null,
      );
      _googleInitialized = true;
    } catch (error) {
      _googleInitFuture = null;
      debugPrint('GoogleSignIn.initialize gagal: $error');
      throw ApiException(
        'Login Google belum dikonfigurasi. Pasang Google Client ID terlebih dahulu.',
      );
    }
  }

  @override
  Account? currentUser;

  bool get isLoggedIn => currentUser != null && ApiClient.instance.hasToken;

  /// Memulihkan sesi dari token tersimpan saat aplikasi dibuka.
  Future<Account?> restoreSession() async {
    await ApiClient.instance.ensureInitialized();

    if (!ApiClient.instance.hasToken) {
      currentUser = null;
      return null;
    }

    try {
      final response = await ApiClient.instance.getJson('/api/user/me');
      final user = response['user'];

      if (user is! Map<String, dynamic>) {
        throw ApiException('Respons profil tidak dikenali.');
      }

      currentUser = Account.fromJson(user);
      return currentUser;
    } on ApiException {
      // Token kedaluwarsa/dicabut: mulai sebagai tamu.
      await ApiClient.instance.clearToken();
      currentUser = null;
      return null;
    }
  }

  Future<Account> login({
    required String email,
    required String password,
  }) async {
    final normalizedEmail = email.trim().toLowerCase();

    if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(normalizedEmail)) {
      throw ApiException('Format email tidak valid');
    }

    if (password.isEmpty) {
      throw ApiException('Kata sandi wajib diisi');
    }

    final response = await ApiClient.instance.postJson(
      '/api/user/login',
      body: {'email': normalizedEmail, 'password': password},
    );

    final token = response['access_token'] as String?;
    final user = response['user'];

    if (token == null || user is! Map<String, dynamic>) {
      throw ApiException('Respons login tidak dikenali.');
    }

    await ApiClient.instance.saveToken(token);
    currentUser = Account.fromJson(user);

    return currentUser!;
  }

  /// Login atau daftar menggunakan akun Google.
  /// Mengembalikan null jika pengguna membatalkan popup Google.
  /// Mengembalikan [RegisterOtpSent] untuk akun baru (perlu verifikasi OTP),
  /// atau [RegisterSuccess] untuk akun yang sudah terdaftar.
  Future<RegisterResult?> signInWithGoogle() async {
    await _ensureGoogleInitialized();

    String? idToken;
    String? accessToken;

    try {
      if (GoogleSignIn.instance.supportsAuthenticate()) {
        final account = await GoogleSignIn.instance.authenticate();
        idToken = account.authentication.idToken;

        if (idToken == null || idToken.isEmpty) {
          final auth = await account.authorizationClient.authorizeScopes(
            const ['email', 'profile'],
          );
          accessToken = auth.accessToken;
        }
      } else {
        // Flutter Web memakai alur OAuth popup melalui authorizationClient.
        final auth = await GoogleSignIn.instance.authorizationClient
            .authorizeScopes(const ['email', 'profile']);
        accessToken = auth.accessToken;
      }
    } on GoogleSignInException catch (error) {
      debugPrint(
        'GoogleSignInException: code=${error.code.name}, desc=${error.description}',
      );
      if (error.code == GoogleSignInExceptionCode.canceled ||
          error.code == GoogleSignInExceptionCode.interrupted) {
        return null;
      }
      if (error.code == GoogleSignInExceptionCode.uiUnavailable) {
        throw ApiException(
          'Popup login Google diblokir browser. Izinkan popup untuk situs ini lalu coba lagi.',
        );
      }
      if (error.code == GoogleSignInExceptionCode.clientConfigurationError) {
        throw ApiException(
          'Konfigurasi Google Client ID tidak valid atau origin belum terdaftar.',
        );
      }
      throw ApiException(
        error.description?.trim().isNotEmpty == true
            ? error.description!
            : 'Gagal masuk dengan Google (${error.code.name}).',
      );
    } catch (error) {
      if (error is ApiException) rethrow;
      debugPrint('Error tidak terduga saat signInWithGoogle: $error');
      throw ApiException('Gagal masuk dengan Google: $error');
    }

    if ((idToken == null || idToken.isEmpty) &&
        (accessToken == null || accessToken.isEmpty)) {
      throw ApiException('Token autentikasi Google tidak tersedia.');
    }

    return submitGoogleTokens(idToken: idToken, accessToken: accessToken);
  }

  /// Mengirim token Google (`id_token` atau `access_token`) ke backend untuk
  /// login atau memulai verifikasi OTP pendaftaran baru.
  Future<RegisterResult> submitGoogleTokens({
    String? idToken,
    String? accessToken,
  }) async {
    if ((idToken == null || idToken.isEmpty) &&
        (accessToken == null || accessToken.isEmpty)) {
      throw ApiException('Token autentikasi Google tidak tersedia.');
    }

    final response = await ApiClient.instance.postJson(
      '/api/user/google',
      body: {
        if (idToken != null && idToken.isNotEmpty) 'id_token': idToken,
        if (accessToken != null && accessToken.isNotEmpty)
          'access_token': accessToken,
      },
    );

    if (response['requires_otp'] == true) {
      final data = response['data'];
      final sentEmail =
          data is Map<String, dynamic> && data['email'] is String
              ? data['email'] as String
              : '';
      final expiresIn =
          data is Map<String, dynamic> && data['expires_in'] is num
              ? (data['expires_in'] as num).toInt()
              : 300;
      final resendCooldown =
          data is Map<String, dynamic> && data['resend_cooldown'] is num
              ? (data['resend_cooldown'] as num).toInt()
              : 60;

      if (sentEmail.isEmpty) {
        throw ApiException('Email verifikasi OTP tidak ditemukan.');
      }

      return RegisterOtpSent(
        email: sentEmail,
        expiresIn: expiresIn,
        resendCooldown: resendCooldown,
      );
    }

    final token = response['access_token'] as String?;
    final user = response['user'];

    if (token == null || user is! Map<String, dynamic>) {
      throw ApiException('Respons login Google tidak dikenali.');
    }

    await ApiClient.instance.saveToken(token);
    final account = Account.fromJson(user);
    currentUser = account;

    return RegisterSuccess(account);
  }

  @override
  Future<RegisterResult> register({
    required String fullName,
    required String email,
    required String phone,
    required String password,
  }) async {
    final normalizedEmail = email.trim().toLowerCase();
    final normalizedPhone = phone.trim();

    if (fullName.trim().length < 3) {
      return const RegisterFailure('Nama lengkap minimal 3 karakter');
    }

    if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(normalizedEmail)) {
      return const RegisterFailure('Format email tidak valid');
    }

    if (!RegExp(r'^\+?[0-9\s-]{8,20}$').hasMatch(normalizedPhone)) {
      return const RegisterFailure('No.Hp tidak valid');
    }

    if (password.length < 8) {
      return const RegisterFailure('Kata sandi minimal 8 karakter');
    }

    try {
      final response = await ApiClient.instance.postJson(
        '/api/user/register/request-otp',
        body: {
          'name': fullName.trim(),
          'email': normalizedEmail,
          'phone': normalizedPhone,
          'password': password,
        },
      );

      final data = response['data'];
      final sentEmail =
          data is Map<String, dynamic> && data['email'] is String
              ? data['email'] as String
              : normalizedEmail;
      final expiresIn =
          data is Map<String, dynamic> && data['expires_in'] is num
              ? (data['expires_in'] as num).toInt()
              : 300;
      final resendCooldown =
          data is Map<String, dynamic> && data['resend_cooldown'] is num
              ? (data['resend_cooldown'] as num).toInt()
              : 60;

      return RegisterOtpSent(
        email: sentEmail,
        expiresIn: expiresIn,
        resendCooldown: resendCooldown,
      );
    } on ApiException catch (error) {
      return RegisterFailure(error.message);
    }
  }

  @override
  Future<RegisterResult> verifyRegisterOtp({
    required String email,
    required String otp,
  }) async {
    final normalizedEmail = email.trim().toLowerCase();
    final normalizedOtp = otp.trim();

    if (!RegExp(r'^\d{6}$').hasMatch(normalizedOtp)) {
      return const RegisterFailure('Kode OTP harus 6 digit angka.');
    }

    try {
      final response = await ApiClient.instance.postJson(
        '/api/user/register/verify-otp',
        body: {
          'email': normalizedEmail,
          'otp': normalizedOtp,
        },
      );

      final token = response['access_token'] as String?;
      final user = response['user'];

      if (token == null || user is! Map<String, dynamic>) {
        return const RegisterFailure(
          'Verifikasi berhasil tetapi respons server tidak dikenali.',
        );
      }

      await ApiClient.instance.saveToken(token);
      final account = Account.fromJson(user);
      currentUser = account;

      return RegisterSuccess(account);
    } on ApiException catch (error) {
      return RegisterFailure(error.message);
    }
  }

  @override
  Future<RegisterResult> resendRegisterOtp({
    required String email,
  }) async {
    final normalizedEmail = email.trim().toLowerCase();

    try {
      final response = await ApiClient.instance.postJson(
        '/api/user/register/resend-otp',
        body: {'email': normalizedEmail},
      );

      final data = response['data'];
      final expiresIn =
          data is Map<String, dynamic> && data['expires_in'] is num
              ? (data['expires_in'] as num).toInt()
              : 300;
      final resendCooldown =
          data is Map<String, dynamic> && data['resend_cooldown'] is num
              ? (data['resend_cooldown'] as num).toInt()
              : 60;

      return RegisterOtpSent(
        email: normalizedEmail,
        expiresIn: expiresIn,
        resendCooldown: resendCooldown,
      );
    } on ApiException catch (error) {
      return RegisterFailure(error.message);
    }
  }

  /// Menghapus sesi lokal segera, lalu mencabut token di server.
  /// Mengirim OTP reset kata sandi ke email yang terdaftar.
  Future<int> requestForgotPasswordOtp({required String email}) async {
    final normalizedEmail = email.trim().toLowerCase();
    if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(normalizedEmail)) {
      throw ApiException('Format email tidak valid');
    }

    final response = await ApiClient.instance.postJson(
      '/api/user/forgot-password/request-otp',
      body: {'email': normalizedEmail},
    );

    final data = response['data'];
    if (data is Map<String, dynamic>) {
      final cooldown = data['resend_cooldown'];
      if (cooldown is int && cooldown > 0) return cooldown;
    }
    return 60;
  }

  /// Memverifikasi OTP dan menyimpan kata sandi baru.
  Future<void> resetForgotPassword({
    required String email,
    required String otp,
    required String newPassword,
  }) async {
    final normalizedEmail = email.trim().toLowerCase();
    final normalizedOtp = otp.trim();

    if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(normalizedEmail)) {
      throw ApiException('Format email tidak valid');
    }

    if (!RegExp(r'^\d{6}$').hasMatch(normalizedOtp)) {
      throw ApiException('Kode OTP harus 6 digit angka');
    }

    if (newPassword.length < 8 ||
        !RegExp(r'[A-Za-z]').hasMatch(newPassword) ||
        !RegExp(r'[0-9]').hasMatch(newPassword)) {
      throw ApiException(
        'Kata sandi baru minimal 8 karakter dengan kombinasi huruf dan angka',
      );
    }

    await ApiClient.instance.postJson(
      '/api/user/forgot-password/reset',
      body: {
        'email': normalizedEmail,
        'otp': normalizedOtp,
        'new_password': newPassword,
      },
    );
  }

  @override
  void logout() {
    currentUser = null;
    unawaited(_endSession());
  }

  Future<void> _endSession() async {
    try {
      if (ApiClient.instance.hasToken) {
        await ApiClient.instance.postJson('/api/user/logout');
      }
    } catch (error) {
      debugPrint('Gagal logout di server: $error');
    }

    try {
      await ApiClient.instance.clearToken();
    } catch (error) {
      debugPrint('Gagal menghapus token lokal: $error');
    }

    if (_googleInitialized) {
      try {
        await GoogleSignIn.instance.signOut();
      } catch (error) {
        debugPrint('Gagal signOut Google: $error');
      }
    }
  }

  /// Mengosongkan sesi tanpa memanggil server (dipakai pengujian).
  @visibleForTesting
  void reset() {
    currentUser = null;
  }
}
