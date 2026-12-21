import 'package:sqflite/sqflite.dart';
import '../../../../core/local_database.dart';
import '../../domain/entities/booking_slot.dart';
import '../../domain/repositories/booking_repository.dart';

class CoworkingSpace {
  final String building;
  final String room;
  final String roomName;
  final String capacityInfo;

  const CoworkingSpace({
    required this.building,
    required this.room,
    required this.roomName,
    required this.capacityInfo,
  });
}

class SqliteBookingRepository implements BookingRepository {
  static const List<CoworkingSpace> spaces = [
    CoworkingSpace(
      building: 'Учебный корпус №1',
      room: '1-207',
      roomName: 'Коворкинг на 2 этаже (1-207)',
      capacityInfo: 'до 16 чел. • Wi-Fi, розетки, монитор, доска',
    ),
    CoworkingSpace(
      building: 'Учебный корпус №2',
      room: '2-208',
      roomName: 'Коворкинг (ауд. 2-208)',
      capacityInfo: 'до 8 чел. • Wi-Fi, розетки',
    ),
    CoworkingSpace(
      building: 'Учебный корпус №15',
      room: '15-321',
      roomName: 'Коворкинг на 1 этаже (15-321)',
      capacityInfo: 'до 10 чел. • Wi-Fi, розетки, проектор',
    ),
    CoworkingSpace(
      building: 'Учебный корпус №16',
      room: '16-316',
      roomName: 'Коворкинг на 1 этаже (16-316)',
      capacityInfo: 'до 6 чел. • Wi-Fi, розетки',
    ),
  ];

  static CoworkingSpace _spaceForBuilding(String building) {
    return spaces.firstWhere(
          (s) => s.building == building,
      orElse: () => spaces.first,
    );
  }

  static String _dateKey(DateTime dt) {
    final y = dt.year.toString().padLeft(4, '0');
    final m = dt.month.toString().padLeft(2, '0');
    final d = dt.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }

  static String _formatHour(int hour) => '${hour.toString().padLeft(2, '0')}:00';

  @override
  Future<List<BookingSlot>> getSlots({required String building}) async {
    final space = _spaceForBuilding(building);
    final now = DateTime.now();

    // Если уже 21:00 или позже — показываем слоты на завтра с 08:00
    final isTomorrow = now.hour >= 21;
    final targetDate =
    isTomorrow ? now.add(const Duration(days: 1)) : now;
    final slotDate = _dateKey(targetDate);
    final firstHour = isTomorrow ? 8 : now.hour.clamp(8, 20);

    final db = await LocalDatabase.instance.database;
    final rows = await db.query(
      'bookings',
      where: 'building = ? AND room = ? AND slot_date = ?',
      whereArgs: [space.building, space.room, slotDate],
    );

    final bookedByHour = <int, String>{};
    for (final row in rows) {
      bookedByHour[row['start_hour'] as int] = row['user_id'] as String;
    }

    final slots = <BookingSlot>[];
    for (int hour = firstHour; hour <= 20; hour++) {
      final bookedUserId = bookedByHour[hour];
      slots.add(
        BookingSlot(
          id: '${space.building}|${space.room}|$slotDate|$hour',
          roomName: space.roomName,
          building: space.building,
          capacityInfo: space.capacityInfo,
          timeRange: '${_formatHour(hour)} – ${_formatHour(hour + 1)}',
          isBooked: bookedUserId != null,
          bookedByUserId: bookedUserId,
        ),
      );
    }
    return slots;
  }

  @override
  Future<BookingResult> bookSlot({
    required String slotId,
    required String userId,
  }) async {
    final parts = slotId.split('|');
    if (parts.length != 4) {
      return const BookingConflict('Некорректный идентификатор слота');
    }

    final building = parts[0];
    final room = parts[1];
    final slotDate = parts[2];
    final startHour = int.tryParse(parts[3]);
    if (startHour == null) {
      return const BookingConflict('Некорректное время слота');
    }

    final db = await LocalDatabase.instance.database;
    try {
      await db.insert(
        'bookings',
        {
          'id': slotId,
          'user_id': userId,
          'building': building,
          'room': room,
          'slot_date': slotDate,
          'start_hour': startHour,
          'end_hour': startHour + 1,
          'created_at': DateTime.now().toIso8601String(),
        },
        conflictAlgorithm: ConflictAlgorithm.abort,
      );
    } on DatabaseException {
      return const BookingConflict(
        'Слот только что заняли. Выберите другое время или другой корпус',
      );
    }

    final space = _spaceForBuilding(building);
    return BookingSuccess(
      BookingSlot(
        id: slotId,
        roomName: space.roomName,
        building: building,
        capacityInfo: space.capacityInfo,
        timeRange: '${_formatHour(startHour)} – ${_formatHour(startHour + 1)}',
        isBooked: true,
        bookedByUserId: userId,
      ),
    );
  }

  @override
  Future<bool> cancelBooking({
    required String slotId,
    required String userId,
  }) async {
    final db = await LocalDatabase.instance.database;
    final deleted = await db.delete(
      'bookings',
      where: 'id = ? AND user_id = ?',
      whereArgs: [slotId, userId],
    );
    return deleted > 0;
  }
}