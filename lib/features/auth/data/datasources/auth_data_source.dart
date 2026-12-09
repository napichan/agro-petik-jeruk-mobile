import '../../domain/entities/account.dart';
import '../../domain/entities/register_result.dart';

abstract class AuthDataSource {
  Future<RegisterResult> register({
    required String fullName,
    required String email,
    required String phone,
    required String password,
  });

  Future<RegisterResult> verifyRegisterOtp({
    required String email,
    required String otp,
  });

  Future<RegisterResult> resendRegisterOtp({
    required String email,
  });

  Account? get currentUser;

  /// Mengakhiri sesi pengguna yang sedang aktif.
  void logout();
}
