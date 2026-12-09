import 'package:flutter/foundation.dart';
import 'package:flutter_agrowisatajeruk/core/network/api_client.dart';

import '../../domain/usecases/get_profile.dart';
import '../../domain/usecases/request_password_reset.dart';

/// State dan logic halaman Edit Kata Sandi (reset lewat kode OTP email).
class EditPasswordViewModel extends ChangeNotifier {
  EditPasswordViewModel(this._getProfile, this._requestPasswordReset);

  final GetProfile _getProfile;
  final RequestPasswordReset _requestPasswordReset;

  String _email = '';
  bool _isLoading = false;
  bool _isSending = false;
  String? _errorMessage;

  String get email => _email;
  bool get isLoading => _isLoading;
  bool get isSending => _isSending;
  String? get errorMessage => _errorMessage;

  Future<void> load() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final profile = await _getProfile();
      _email = profile.email;
    } on ApiException catch (error) {
      _errorMessage = error.message;
    } catch (_) {
      _errorMessage = 'Gagal memuat email akun.';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Mengirim kode OTP reset kata sandi ke email terdaftar. `true` bila berhasil.
  Future<bool> sendResetLink() async {
    if (_isSending || _email.isEmpty) return false;

    _isSending = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final success = await _requestPasswordReset(_email);
      if (!success) {
        _errorMessage = 'Gagal mengirim kode OTP. Periksa email Anda.';
      }
      return success;
    } on ApiException catch (error) {
      _errorMessage = error.message;
      return false;
    } catch (_) {
      _errorMessage =
          'Tidak dapat terhubung ke server. Periksa jaringan lalu coba lagi.';
      return false;
    } finally {
      _isSending = false;
      notifyListeners();
    }
  }
}
