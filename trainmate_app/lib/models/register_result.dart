import 'user_model.dart';

/// Result of [AuthService.register]; [verificationCode] is set when the API exposes it (same for all users when enabled on server).
class RegisterResult {
  const RegisterResult({
    required this.user,
    this.verificationCode,
  });

  final UserModel user;
  final String? verificationCode;
}
