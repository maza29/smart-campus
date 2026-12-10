import '../repositories/booking_repository.dart';

class CancelBookingUseCase {
  final BookingRepository _repository;
  const CancelBookingUseCase(this._repository);

  Future<bool> call({required String slotId, required String userId}) =>
      _repository.cancelBooking(slotId: slotId, userId: userId);
}
