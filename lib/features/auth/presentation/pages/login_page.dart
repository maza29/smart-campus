import 'package:flutter/material.dart';
import '../../domain/entities/auth_session.dart';
import '../../domain/usecases/login_usecase.dart';
import 'home_stub_page.dart';

class LoginPage extends StatefulWidget {
  final LoginUseCase loginUseCase;
  final Widget Function(AuthUser user)? onLoggedIn;

  const LoginPage({
    super.key,
    required this.loginUseCase,
    this.onLoggedIn,
  });

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();

  bool _consentAccepted = false;
  bool _obscurePassword = true;
  bool _isLoading = false;
  bool _hasFailedAttempt = false;
  String? _errorMessage;
  DateTime? _lockedUntil;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _onLoginPressed() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    final result = await widget.loginUseCase(
      email: _emailController.text,
      password: _passwordController.text,
      consentAccepted: _consentAccepted,
    );

    if (!mounted) return;

    setState(() {
      _isLoading = false;
    });

    switch (result) {
      case AuthSuccess(:final user):
        _passwordController.clear();
        final targetPage =
            widget.onLoggedIn?.call(user) ?? HomeStubPage(user: user);
        await Navigator.of(context).pushReplacement(
          MaterialPageRoute<void>(builder: (_) => targetPage),
        );
      case AuthFailure(:final message, :final lockedUntil):
        setState(() {
          _hasFailedAttempt = true;
          _errorMessage = message;
          _lockedUntil = lockedUntil;
        });
    }
  }

  void _showPrivacyPolicyDialog() {
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Политика конфиденциальности (152-ФЗ)'),
        content: const SingleChildScrollView(
          child: Text(
            'В рамках MVP SmartCampus используются тестовые данные. '
                'Обработка персональных данных осуществляется с учетом требований '
                '152-ФЗ; хранение данных предусматривается на серверах на территории РФ. '
                'Вы можете управлять видимостью контактных данных в настройках профиля.',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Понятно'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final isLocked = _lockedUntil != null && now.isBefore(_lockedUntil!);
    final colorScheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 16,
        title: Row(
          children: [
            Image.asset(
              'assets/images/smart_campus_logo.png',
              width: 34,
              height: 34,
              fit: BoxFit.contain,
            ),
            const SizedBox(width: 10),
            const Text(
              'SmartCampus',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
          ],
        ),
      ),
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            return SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  minHeight: constraints.maxHeight - 40,
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const SizedBox(height: 12),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          'Вход в экосистему университета',
                          style:
                          Theme.of(context).textTheme.headlineSmall?.copyWith(
                            fontWeight: FontWeight.bold,
                            color: const Color(0xFF0C4A6E),
                          ),
                        ),
                        const SizedBox(height: 6),
                        const Text(
                          'Используйте единую учетную запись вуза',
                          style: TextStyle(color: Color(0xFF0369A1)),
                        ),
                        const SizedBox(height: 24),
                        TextField(
                          controller: _emailController,
                          keyboardType: TextInputType.emailAddress,
                          textInputAction: TextInputAction.next,
                          enabled: !_isLoading && !isLocked,
                          decoration: const InputDecoration(
                            labelText: 'Логин / корпоративный email',
                            hintText: 'student@university.ru',
                            filled: true,
                            fillColor: Colors.white,
                            border: OutlineInputBorder(),
                            prefixIcon: Icon(Icons.email_outlined),
                          ),
                        ),
                        const SizedBox(height: 16),
                        TextField(
                          controller: _passwordController,
                          obscureText: _obscurePassword,
                          textInputAction: TextInputAction.done,
                          enabled: !_isLoading && !isLocked,
                          onSubmitted: (_) => _onLoginPressed(),
                          decoration: InputDecoration(
                            labelText: 'Пароль',
                            hintText: 'Введите пароль',
                            filled: true,
                            fillColor: Colors.white,
                            border: const OutlineInputBorder(),
                            prefixIcon: const Icon(Icons.lock_outline),
                            suffixIcon: IconButton(
                              onPressed: () {
                                setState(() {
                                  _obscurePassword = !_obscurePassword;
                                });
                              },
                              icon: Icon(
                                _obscurePassword
                                    ? Icons.visibility_outlined
                                    : Icons.visibility_off_outlined,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 16),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Checkbox(
                              value: _consentAccepted,
                              onChanged: _isLoading
                                  ? null
                                  : (value) {
                                setState(() {
                                  _consentAccepted = value ?? false;
                                });
                              },
                            ),
                            Expanded(
                              child: Padding(
                                padding: const EdgeInsets.only(top: 10),
                                child: Wrap(
                                  children: [
                                    const Text(
                                      'Я даю согласие на обработку моих персональных данных в соответствии с ',
                                    ),
                                    InkWell(
                                      onTap: _showPrivacyPolicyDialog,
                                      child: Text(
                                        'Политикой конфиденциальности',
                                        style: TextStyle(
                                          color: colorScheme.primary,
                                          decoration: TextDecoration.underline,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                        if (_hasFailedAttempt && _errorMessage != null) ...[
                          const SizedBox(height: 12),
                          Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: colorScheme.errorContainer,
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(color: colorScheme.error),
                            ),
                            child: Text(
                              _errorMessage!,
                              style: TextStyle(
                                color: colorScheme.onErrorContainer,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                    Padding(
                      padding: const EdgeInsets.only(top: 24),
                      child: SizedBox(
                        height: 52,
                        child: FilledButton(
                          onPressed:
                          (_isLoading || isLocked) ? null : _onLoginPressed,
                          child: _isLoading
                              ? const SizedBox(
                            width: 22,
                            height: 22,
                            child: CircularProgressIndicator(
                              strokeWidth: 2.5,
                              color: Colors.white,
                            ),
                          )
                              : const Text(
                            'Войти',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}