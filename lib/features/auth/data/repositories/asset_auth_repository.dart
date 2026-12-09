import 'dart:convert';
import 'package:flutter/services.dart';
import '../../domain/entities/auth_session.dart';
import '../../domain/repositories/auth_repository.dart';

class AssetAuthRepository implements AuthRepository {
  static const String assetPath = 'assets/mock_data/users.json';
  static const int maxAttempts = 5;
  static const Duration lockDuration = Duration(minutes: 10);

  int _failedAttempts = 0;
  DateTime? _lockedUntil;
  List<Map<String, dynamic>>? _cachedUsers;

  Future<List<Map<String, dynamic>>> _loadUsers() async {
    if (_cachedUsers != null) return _cachedUsers!;
    final rawJson = await rootBundle.loadString(assetPath);
    final decoded = jsonDecode(rawJson) as List<dynamic>;
    _cachedUsers = decoded.cast<Map<String, dynamic>>();
    return _cachedUsers!;
  }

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

    final users = await _loadUsers();
    final cleanEmail = email.trim().toLowerCase();
    final cleanPassword = password.trim();

    Map<String, dynamic>? matchedUser;
    for (final item in users) {
      final itemEmail = (item['email'] as String).toLowerCase();
      final itemPassword = item['password'] as String;
      if (itemEmail == cleanEmail && itemPassword == cleanPassword) {
        matchedUser = item;
        break;
      }
    }

    if (matchedUser != null) {
      _failedAttempts = 0;
      _lockedUntil = null;
      return AuthSuccess(AuthUser.fromJson(matchedUser));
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