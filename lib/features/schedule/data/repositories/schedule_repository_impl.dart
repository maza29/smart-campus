import '../../domain/entities/lesson_item.dart';
import '../../domain/repositories/schedule_repository.dart';
import '../datasources/memory_schedule_local_datasource.dart';
import '../datasources/vyatsu_schedule_remote_datasource.dart';

class ScheduleRepositoryImpl implements ScheduleRepository {
  final VyatsuScheduleRemoteDataSource _remote;
  final MemoryScheduleLocalDataSource _local;

  ScheduleRepositoryImpl({
    required VyatsuScheduleRemoteDataSource remote,
    required MemoryScheduleLocalDataSource local,
  })  : _remote = remote,
        _local = local;

  @override
  Future<ScheduleSnapshot> getSchedule({
    required String groupName,
    String dayOfWeek = 'Пн',
    bool simulateServiceFailure = false,
  }) async {
    try {
      final lessons = await _remote.fetchSchedule(
        groupName: groupName,
        dayOfWeek: dayOfWeek,
        simulateFailure: simulateServiceFailure,
      );

      final snapshot = ScheduleSnapshot(
        lessons: lessons,
        lastUpdated: DateTime.now(),
        isFromCache: false,
      );
      _local.saveSnapshot(snapshot);
      return snapshot;
    } on ServiceTimeoutException catch (e) {
      final cached = _local.getLastSnapshot();
      if (cached != null) {
        return ScheduleSnapshot(
          lessons: cached.lessons,
          lastUpdated: cached.lastUpdated,
          isFromCache: true,
          serviceWarning: e.message,
        );
      }

      final fallbackLessons = await _remote.fetchFallbackFromAssets(
        groupName: groupName,
        dayOfWeek: dayOfWeek,
      );
      return ScheduleSnapshot(
        lessons: fallbackLessons,
        lastUpdated: DateTime.now(),
        isFromCache: true,
        serviceWarning: e.message,
      );
    }
  }

  @override
  Future<bool> reportScheduleError({
    required String lessonId,
    required String comment,
  }) {
    return _remote.sendErrorReport(lessonId: lessonId, comment: comment);
  }
}