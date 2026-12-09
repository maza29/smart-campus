import 'package:flutter/material.dart';
import '../../domain/entities/auth_session.dart';

class HomeStubPage extends StatelessWidget {
  final AuthUser user;

  const HomeStubPage({
    super.key,
    required this.user,
  });

  void _logout(BuildContext context) {
    Navigator.of(context).popUntil((route) => route.isFirst);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('SmartCampus — Главная (заглушка)'),
        actions: [
          IconButton(
            onPressed: () => _logout(context),
            tooltip: 'Выйти',
            icon: const Icon(Icons.logout),
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Добро пожаловать, ${user.fullName}!',
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    const SizedBox(height: 8),
                    Text('Email: ${user.email}'),
                    Text('Роль: ${user.role}'),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            const Text(
              'Это временный экран после авторизации. Следующим шагом подключим '
                  'дашборд расписания с офлайн-кэшем, QR-пропуск, карту и бронирование.',
            ),
            const Spacer(),
            SizedBox(
              height: 48,
              child: OutlinedButton.icon(
                onPressed: () => _logout(context),
                icon: const Icon(Icons.logout),
                label: const Text('Выйти'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}