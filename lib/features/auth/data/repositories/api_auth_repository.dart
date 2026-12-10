import 'dart:io';
import '../../../../core/api_session.dart';
import '../../domain/entities/auth_session.dart';
import '../../domain/repositories/auth_repository.dart';

class ApiAuthRepository implements AuthRepository {
  @override
  Future<AuthResult> login({
    required String email,
    required String password,
    required bool consentAccepted,
  }) async {
    try {
      final data = await ApiSession.request('POST', '/api/login', body: {
        'email': email.trim(),
        'password': password,
      });
      final token = data['token'] as String;
      ApiSession.token = token;
      final userJson = Map<String, dynamic>.from(data['user'] as Map)
        ..['sessionToken'] = token;
      return AuthSuccess(AuthUser.fromJson(userJson));
    } on HttpException catch (error) {
      return AuthFailure(message: error.message);
    } on SocketException {
      return const AuthFailure(
          message: 'Сервер не отвечает. Проверьте адрес и подключение к сети.');
    } catch (_) {
      return const AuthFailure(
          message: 'Не удалось подключиться к серверу SmartCampus.');
    }
  }
}
