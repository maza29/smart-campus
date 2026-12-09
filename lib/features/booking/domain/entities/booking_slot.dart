class BookingSlot {
  final String id;
  final String roomName;
  final String building;
  final String capacityInfo;
  final String timeRange;
  final bool isBooked;
  final String? bookedByUserId;

  const BookingSlot({
    required this.id,
    required this.roomName,
    required this.building,
    required this.capacityInfo,
    required this.timeRange,
    required this.isBooked,
    this.bookedByUserId,
  });

  BookingSlot copyWith({
    bool? isBooked,
    String? bookedByUserId,
  }) {
    return BookingSlot(
      id: id,
      roomName: roomName,
      building: building,
      capacityInfo: capacityInfo,
      timeRange: timeRange,
      isBooked: isBooked ?? this.isBooked,
      bookedByUserId: bookedByUserId ?? this.bookedByUserId,
    );
  }
}

sealed class BookingResult {
  const BookingResult();
}

class BookingSuccess extends BookingResult {
  final BookingSlot slot;
  const BookingSuccess(this.slot);
}

class BookingConflict extends BookingResult {
  final String message;
  const BookingConflict(
      this.message,
      );
}