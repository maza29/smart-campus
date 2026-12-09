import '../entities/lesson_item.dart';

abstract interface class ScheduleRepository {
  Future<ScheduleSnapshot> getSchedule({
    required String groupName,
    String dayOfWeek = 'Пн',
    bool simulateServiceFailure = false,
  });

  Future<bool> reportScheduleError({
    required String lessonId,
    required String comment,
  });
}