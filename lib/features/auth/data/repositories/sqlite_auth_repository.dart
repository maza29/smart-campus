import '../../../../core/local_database.dart';
import '../../domain/entities/auth_session.dart';
import '../../domain/repositories/auth_repository.dart';

class SqliteAuthRepository implements AuthRepository {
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

    final db = await LocalDatabase.instance.database;
    final cleanEmail = email.trim().toLowerCase();
    final passwordHash = LocalDatabase.hashPassword(password.trim());

    final rows = await db.query(
      'users',
      where: 'email = ? AND password_hash = ?',
      whereArgs: [cleanEmail, passwordHash],
      limit: 1,
    );

    if (rows.isNotEmpty) {
      _failedAttempts = 0;
      _lockedUntil = null;
      final row = rows.first;
      return AuthSuccess(
        AuthUser(
          id: row['id'] as String,
          email: row['email'] as String,
          fullName: row['full_name'] as String,
          role: row['role'] as String,
          groupName: row['group_name'] as String,
          course: row['course'] as String,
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