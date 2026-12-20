import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smart_campus/features/auth/data/repositories/mock_auth_repository.dart';
import 'package:smart_campus/features/auth/domain/entities/auth_session.dart';
import 'package:smart_campus/features/auth/domain/usecases/login_usecase.dart';
import 'package:smart_campus/features/auth/presentation/pages/login_page.dart';

void main() {
  group('SmartCampus Auth & LoginPage tests', () {
    test('LoginUseCase отклоняет вход без согласия 152-ФЗ', () async {
      final useCase = LoginUseCase(MockAuthRepository());
      final result = await useCase(
        email: 'artem@university.ru',
        password: 'artem',
        consentAccepted: false,
      );

      expect(result, isA<AuthFailure>());
      expect(
        (result as AuthFailure).message,
        contains('152-ФЗ'),
      );
    });

    test('LoginUseCase успешно авторизует валидного пользователя', () async {
      final useCase = LoginUseCase(MockAuthRepository());
      final result = await useCase(
        email: 'artem@university.ru',
        password: 'artem',
        consentAccepted: true,
      );

      expect(result, isA<AuthSuccess>());
      final user = (result as AuthSuccess).user;
      expect(user.groupName, 'ИВТ6-1305');
    });

    testWidgets('LoginPage отображает поля входа и кнопку Войти',
            (WidgetTester tester) async {
          final useCase = LoginUseCase(MockAuthRepository());

          await tester.pumpWidget(
            MaterialApp(
              home: LoginPage(loginUseCase: useCase),
            ),
          );

          expect(find.text('SmartCampus'), findsOneWidget);
          expect(find.text('Вход в экосистему университета'), findsOneWidget);
          expect(find.text('Войти'), findsOneWidget);
        });
  });
}