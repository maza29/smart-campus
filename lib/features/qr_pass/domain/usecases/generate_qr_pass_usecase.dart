import '../entities/qr_pass_token.dart';
import '../repositories/qr_pass_repository.dart';

class GenerateQrPassUseCase {
  final QrPassRepository _repository;

  const GenerateQrPassUseCase(this._repository);

  Future<QrPassToken> call({
    required String userId,
    required String holderName,
    required String holderStatus,
  }) {
    return _repository.issueToken(
      userId: userId,
      holderName: holderName,
      holderStatus: holderStatus,
    );
  }
}