import '../entities/auth_session.dart';

abstract interface class AuthRepository {
  Future<AuthResult> login({
    required String email,
    required String password,
    required bool consentAccepted,
  });
}