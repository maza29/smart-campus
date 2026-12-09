import '../../domain/entities/auth_session.dart';
import '../../domain/repositories/auth_repository.dart';

class MockAuthRepository implements AuthRepository {
  static const int maxAttempts = 5;
  static const Duration lockDuration = Duration(minutes: 10);

  int _failedAttempts = 0;
  DateTime? _lockedUntil;

  @override
  Future<AuthResult> login({
    required String email,
    required String password,
    required bool consentAccepted,
  }) async {
    await Future<void>.delayed(const Duration(milliseconds: 300));

    final now = DateTime.now();
    if (_lockedUntil != null) {
      if (now.isBefore(_lockedUntil!)) {
        final left = _lockedUntil!.difference(now);
        final minutes = left.inMinutes;
        final seconds = left.inSeconds.remainder(60);
        return AuthFailure(
          message:
          'Слишком много попыток. Вход заблокирован на $minutes мин $seconds сек',
          lockedUntil: _lockedUntil,
        );
      } else {
        _lockedUntil = null;
        _failedAttempts = 0;
      }
    }

    final isValidUser = email.trim().toLowerCase() == 'artem@university.ru' &&
        password.trim() == 'artem';

    if (isValidUser) {
      _failedAttempts = 0;
      _lockedUntil = null;
      return const AuthSuccess(
        AuthUser(
          id: 'u-artem',
          email: 'artem@university.ru',
          fullName: 'Смирнов Артём Алексеевич',
          role: 'student',
          groupName: 'ИВТ6-1305',
          course: '1 курс',
        ),
      );
    }

    _failedAttempts++;
    if (_failedAttempts >= maxAttempts) {
      _lockedUntil = now.add(lockDuration);
      return AuthFailure(
        message:
        'Превышен лимит попыток ($maxAttempts). Вход заблокирован на 10 минут',
        remainingAttempts: 0,
        lockedUntil: _lockedUntil,
      );
    }

    final remaining = maxAttempts - _failedAttempts;
    return AuthFailure(
      message: 'Неверный логин или пароль. Осталось попыток: $remaining',
      remainingAttempts: remaining,
    );
  }
}