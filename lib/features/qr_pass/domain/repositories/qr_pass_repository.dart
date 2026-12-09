import '../entities/qr_pass_token.dart';

abstract interface class QrPassRepository {
  Future<QrPassToken> issueToken({
    required String userId,
    required String holderName,
    required String holderStatus,
  });
}