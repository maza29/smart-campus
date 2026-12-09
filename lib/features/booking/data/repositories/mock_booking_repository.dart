import '../../domain/entities/booking_slot.dart';
import '../../domain/repositories/booking_repository.dart';

class MockBookingRepository implements BookingRepository {
  final List<BookingSlot> _slots = [
    const BookingSlot(
      id: 's-1',
      roomName: 'Коворкинг «Точка кипения» (1-104)',
      building: 'Корпус 1',
      capacityInfo: 'до 6 чел. • Wi-Fi, розетки',
      timeRange: '12:00 – 13:00',
      isBooked: true,
      bookedByUserId: 'other-user',
    ),
    const BookingSlot(
      id: 's-2',
      roomName: 'Коворкинг «Точка кипения» (1-104)',
      building: 'Корпус 1',
      capacityInfo: 'до 6 чел. • Wi-Fi, розетки',
      timeRange: '13:00 – 14:00',
      isBooked: true,
      bookedByUserId: 'other-user',
    ),
    const BookingSlot(
      id: 's-3',
      roomName: 'Коворкинг «Точка кипения» (1-104)',
      building: 'Корпус 1',
      capacityInfo: 'до 6 чел. • Wi-Fi, розетки',
      timeRange: '14:00 – 15:00',
      isBooked: false,
    ),
    const BookingSlot(
      id: 's-4',
      roomName: 'Коворкинг «Точка кипения» (1-104)',
      building: 'Корпус 1',
      capacityInfo: 'до 6 чел. • Wi-Fi, розетки',
      timeRange: '15:00 – 16:00',
      isBooked: false,
    ),
  ];

  @override
  Future<List<BookingSlot>> getSlots({required String building}) async {
    await Future<void>.delayed(const Duration(milliseconds: 250));
    return _slots.where((s) => s.building == building).toList();
  }

  @override
  Future<BookingResult> bookSlot({
    required String slotId,
    required String userId,
  }) async {
    await Future<void>.delayed(const Duration(milliseconds: 300));

    final index = _slots.indexWhere((s) => s.id == slotId);
    if (index == -1) {
      return const BookingConflict(
        'Слот только что заняли. Выберите другое время или соседнюю зону',
      );
    }

    final current = _slots[index];
    if (current.isBooked) {
      return const BookingConflict(
        'Слот только что заняли. Выберите другое время или соседнюю зону',
      );
    }

    final updated = current.copyWith(
      isBooked: true,
      bookedByUserId: userId,
    );
    _slots[index] = updated;
    return BookingSuccess(updated);
  }
}