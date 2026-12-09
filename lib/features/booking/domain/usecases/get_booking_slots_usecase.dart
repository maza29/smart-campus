import '../entities/booking_slot.dart';
import '../repositories/booking_repository.dart';

class GetBookingSlotsUseCase {
  final BookingRepository _repository;

  const GetBookingSlotsUseCase(this._repository);

  Future<List<BookingSlot>> call({required String building}) {
    return _repository.getSlots(building: building);
  }
}