import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_agrowisatajeruk/core/network/api_client.dart';

import '../../domain/usecases/request_password_reset.dart';
import '../../domain/usecases/reset_password.dart';
import '../../domain/usecases/sign_out.dart';

/// State dan logic halaman "Buat Kata Sandi Baru".
///
/// Memverifikasi kode OTP 6 digit dari email lalu menyimpan kata sandi baru
/// dan mengakhiri sesi lama agar pengguna masuk kembali.
class NewPasswordViewModel extends ChangeNotifier {
  NewPasswordViewModel(
    this._resetPassword,
    this._signOut, {
    this.requestPasswordReset,
  });

  final ResetPassword _resetPassword;
  final SignOut _signOut;
  final RequestPasswordReset? requestPasswordReset;

  final TextEditingController otpController = TextEditingController();
  final TextEditingController passwordController = TextEditingController();
  final TextEditingController confirmationController = TextEditingController();

  String email = '';
  bool _obscurePassword = true;
  bool _obscureConfirmation = true;
  bool _isSaving = false;
  bool _isResending = false;
  int _resendCooldown = 0;
  Timer? _cooldownTimer;
  String? _errorMessage;

  bool get obscurePassword => _obscurePassword;
  bool get obscureConfirmation => _obscureConfirmation;
  bool get isSaving => _isSaving;
  bool get isResending => _isResending;
  int get resendCooldown => _resendCooldown;
  String? get errorMessage => _errorMessage;

  void startCooldown([int seconds = 60]) {
    _cooldownTimer?.cancel();
    if (seconds <= 0) {
      _resendCooldown = 0;
      notifyListeners();
      return;
    }
    _resendCooldown = seconds;
    notifyListeners();
    _cooldownTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (_resendCooldown <= 1) {
        timer.cancel();
        _resendCooldown = 0;
      } else {
        _resendCooldown -= 1;
      }
      notifyListeners();
    });
  }

  void togglePasswordVisibility() {
    _obscurePassword = !_obscurePassword;
    notifyListeners();
  }

  void toggleConfirmationVisibility() {
    _obscureConfirmation = !_obscureConfirmation;
    notifyListeners();
  }

  /// Mengirim ulang kode OTP ke [email]. `true` bila berhasil.
  Future<bool> resendOtp() async {
    final requestReset = requestPasswordReset;
    if (_isResending || _isSaving || _resendCooldown > 0 || requestReset == null) {
      return false;
    }

    _isResending = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final success = await requestReset(email);
      if (!success) {
        _errorMessage = 'Gagal mengirim ulang kode OTP.';
        return false;
      }
      otpController.clear();
      startCooldown(60);
      return true;
    } on ApiException catch (error) {
      _errorMessage = error.message;
      return false;
    } catch (_) {
      _errorMessage = 'Gagal mengirim ulang kode OTP. Periksa jaringan Anda.';
      return false;
    } finally {
      _isResending = false;
      notifyListeners();
    }
  }

  /// Memverifikasi OTP dan menyimpan kata sandi baru. `true` bila berhasil.
  Future<bool> save() async {
    if (_isSaving) return false;

    final error = validateOtp(otpController.text) ??
        validatePassword(passwordController.text) ??
        validateConfirmation(
          confirmationController.text,
          passwordController.text,
        );
    if (error != null) {
      _errorMessage = error;
      notifyListeners();
      return false;
    }

    _isSaving = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final success = await _resetPassword(
        email: email,
        otp: otpController.text.trim(),
        newPassword: passwordController.text,
      );
      if (!success) {
        _errorMessage = 'Gagal menyimpan kata sandi baru. Periksa kode OTP Anda.';
        return false;
      }

      // Sesi lama tidak berlaku lagi setelah kata sandi berubah.
      await _signOut();
      return true;
    } on ApiException catch (error) {
      _errorMessage = error.message;
      return false;
    } catch (_) {
      _errorMessage = 'Gagal menyimpan kata sandi baru. Coba lagi.';
      return false;
    } finally {
      _isSaving = false;
      notifyListeners();
    }
  }

  static String? validateOtp(String? value) {
    final otp = (value ?? '').trim();
    if (otp.isEmpty) return 'Kode OTP wajib diisi';
    if (!RegExp(r'^\d{6}$').hasMatch(otp)) {
      return 'Kode OTP harus 6 digit angka';
    }
    return null;
  }

  /// Minimal 8 karakter dan kombinasi huruf dengan angka.
  static String? validatePassword(String? value) {
    final password = value ?? '';
    if (password.isEmpty) return 'Kata sandi wajib diisi';
    if (password.length < 8) return 'Kata sandi minimal 8 karakter';
    if (!RegExp(r'[A-Za-z]').hasMatch(password) ||
        !RegExp(r'[0-9]').hasMatch(password)) {
      return 'Gunakan kombinasi huruf dan angka';
    }
    return null;
  }

  static String? validateConfirmation(String? value, String password) {
    final confirmation = value ?? '';
    if (confirmation.isEmpty) return 'Konfirmasi kata sandi wajib diisi';
    if (confirmation != password) return 'Konfirmasi kata sandi tidak cocok';
    return null;
  }

  @override
  void dispose() {
    _cooldownTimer?.cancel();
    otpController.dispose();
    passwordController.dispose();
    confirmationController.dispose();
    super.dispose();
  }
}
