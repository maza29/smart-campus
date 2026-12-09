import '../../domain/entities/qr_pass_token.dart';
import '../../domain/repositories/qr_pass_repository.dart';

class MockQrPassRepository implements QrPassRepository {
  int _counter = 0;

  @override
  Future<QrPassToken> issueToken({
    required String userId,
    required String holderName,
    required String holderStatus,
  }) async {
    _counter++;
    final now = DateTime.now();
    final payload = 'SC|$userId|${now.millisecondsSinceEpoch}|#$_counter';

    return QrPassToken(
      payload: payload,
      holderName: holderName,
      holderStatus: holderStatus,
      issuedAt: now,
      ttl: const Duration(seconds: 60),
    );
  }
}