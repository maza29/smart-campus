import '../entities/auth_session.dart';
import '../repositories/auth_repository.dart';

class LoginUseCase {
  final AuthRepository _repository;

  const LoginUseCase(this._repository);

  Future<AuthResult> call({
    required String email,
    required String password,
    required bool consentAccepted,
  }) async {
    if (!consentAccepted) {
      return const AuthFailure(
        message:
        'Необходимо дать согласие на обработку персональных данных (152-ФЗ)',
      );
    }

    final cleanEmail = email.trim();
    if (cleanEmail.isEmpty || password.isEmpty) {
      return const AuthFailure(
        message: 'Введите логин (email) и пароль',
      );
    }

    return _repository.login(
      email: cleanEmail,
      password: password,
      consentAccepted: consentAccepted,
    );
  }
}