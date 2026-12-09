import 'dart:async';
import 'package:flutter/material.dart';
import 'package:qr_flutter/qr_flutter.dart';
import '../../domain/entities/qr_pass_token.dart';
import '../../domain/usecases/generate_qr_pass_usecase.dart';

class QrPassPage extends StatefulWidget {
  final GenerateQrPassUseCase generateQrPassUseCase;
  final String userId;
  final String holderName;
  final String holderStatus;

  const QrPassPage({
    super.key,
    required this.generateQrPassUseCase,
    required this.userId,
    required this.holderName,
    this.holderStatus = 'Студент • Бакалавриат (1 курс)',
  });

  @override
  State<QrPassPage> createState() => _QrPassPageState();
}

class _QrPassPageState extends State<QrPassPage> {
  QrPassToken? _token;
  Timer? _ticker;
  Duration _remaining = const Duration(seconds: 60);
  bool _isRefreshing = false;

  @override
  void initState() {
    super.initState();
    _issueNewToken();
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) => _onTick());
  }

  @override
  void dispose() {
    _ticker?.cancel();
    super.dispose();
  }

  Future<void> _issueNewToken() async {
    if (_isRefreshing) return;
    setState(() => _isRefreshing = true);

    final token = await widget.generateQrPassUseCase(
      userId: widget.userId,
      holderName: widget.holderName,
      holderStatus: widget.holderStatus,
    );

    if (!mounted) return;
    setState(() {
      _token = token;
      _remaining = token.remainingTime(DateTime.now());
      _isRefreshing = false;
    });
  }

  void _onTick() {
    final token = _token;
    if (token == null || _isRefreshing) return;

    final left = token.remainingTime(DateTime.now());
    if (left == Duration.zero) {
      _issueNewToken();
    } else if (mounted) {
      setState(() => _remaining = left);
    }
  }

  String _formatCountdown(Duration d) {
    final totalSeconds = d.inSeconds;
    final minutes = (totalSeconds ~/ 60).toString().padLeft(2, '0');
    final seconds = (totalSeconds % 60).toString().padLeft(2, '0');
    return '$minutes:$seconds';
  }

  @override
  Widget build(BuildContext context) {
    final token = _token;
    final totalSec = token?.ttl.inSeconds ?? 60;
    final progress = totalSec > 0
        ? (_remaining.inSeconds / totalSec).clamp(0.0, 1.0)
        : 0.0;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Электронный пропуск'),
      ),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Card(
              elevation: 2,
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  children: [
                    if (token == null)
                      const SizedBox(
                        width: 200,
                        height: 200,
                        child: Center(child: CircularProgressIndicator()),
                      )
                    else
                      QrImageView(
                        data: token.payload,
                        version: QrVersions.auto,
                        size: 200,
                        backgroundColor: Colors.white,
                      ),
                    const SizedBox(height: 16),
                    Text(
                      'Код обновится через: ${_formatCountdown(_remaining)}',
                      style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 8),
                    LinearProgressIndicator(value: progress),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      widget.holderName,
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(widget.holderStatus),
                    const SizedBox(height: 4),
                    Text(
                      'Действует во всех корпусах кампуса',
                      style: TextStyle(color: Colors.grey[700]),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.surfaceContainerHighest,
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Text(
                'Скриншоты недействительны: код обновляется каждые 60 секунд.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 12),
              ),
            ),
          ],
        ),
      ),
    );
  }
}