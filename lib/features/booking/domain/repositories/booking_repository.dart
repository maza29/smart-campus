import '../entities/booking_slot.dart';

abstract interface class BookingRepository {
  Future<List<BookingSlot>> getSlots({
    required String building,
  });

  Future<BookingResult> bookSlot({
    required String slotId,
    required String userId,
  });

  Future<bool> cancelBooking({required String slotId, required String userId});
}
