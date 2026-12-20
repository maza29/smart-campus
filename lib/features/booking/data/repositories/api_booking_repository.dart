import 'dart:io';
import '../../../../core/api_session.dart';
import '../../domain/entities/booking_slot.dart';
import '../../domain/repositories/booking_repository.dart';

class ApiBookingRepository implements BookingRepository {
  @override
  Future<List<BookingSlot>> getSlots({required String building}) async {
    final encoded = Uri.encodeQueryComponent(building);
    final data =
        await ApiSession.request('GET', '/api/booking-slots?building=$encoded');
    return (data['items'] as List<dynamic>).map((raw) {
      final item = raw as Map<String, dynamic>;
      return BookingSlot(
        id: item['id'] as String,
        roomName: item['roomName'] as String,
        building: item['building'] as String,
        capacityInfo: item['capacityInfo'] as String,
        timeRange: item['timeRange'] as String,
        isBooked: item['isBooked'] as bool,
        bookedByUserId: item['bookedByUserId'] as String?,
      );
    }).toList();
  }

  @override
  Future<BookingResult> bookSlot(
      {required String slotId, required String userId}) async {
    try {
      await ApiSession.request('POST', '/api/bookings/from-slot',
          body: {'slotId': slotId}, authenticated: true);
      final parts = slotId.split('|');
      final slots = await getSlots(building: parts.first);
      final booked = slots.firstWhere((slot) => slot.id == slotId);
      return BookingSuccess(
          booked.copyWith(isBooked: true, bookedByUserId: userId));
    } on HttpException catch (error) {
      return BookingConflict(error.message);
    } on SocketException {
      return const BookingConflict('Сервер бронирования не отвечает');
    } catch (_) {
      return const BookingConflict('Не удалось создать бронь');
    }
  }

  @override
  Future<bool> cancelBooking(
      {required String slotId, required String userId}) async {
    try {
      await ApiSession.request(
          'DELETE', '/api/bookings?slotId=${Uri.encodeQueryComponent(slotId)}',
          authenticated: true);
      return true;
    } on HttpException {
      return false;
    } on SocketException {
      return false;
    }
  }
}
