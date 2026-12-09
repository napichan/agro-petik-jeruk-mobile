import 'account.dart';

sealed class RegisterResult {
  const RegisterResult();
}

class RegisterOtpSent extends RegisterResult {
  const RegisterOtpSent({
    required this.email,
    required this.expiresIn,
    required this.resendCooldown,
  });

  final String email;
  final int expiresIn;
  final int resendCooldown;
}

class RegisterSuccess extends RegisterResult {
  const RegisterSuccess(this.account);

  final Account account;
}

class RegisterFailure extends RegisterResult {
  const RegisterFailure(this.message);

  final String message;
}
