import '../entities/booking_slot.dart';
import '../repositories/booking_repository.dart';

class BookSlotUseCase {
  final BookingRepository _repository;

  const BookSlotUseCase(this._repository);

  Future<BookingResult> call({
    required String slotId,
    required String userId,
  }) {
    return _repository.bookSlot(
      slotId: slotId,
      userId: userId,
    );
  }
}