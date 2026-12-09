import '../../domain/entities/lesson_item.dart';

class MemoryScheduleLocalDataSource {
  ScheduleSnapshot? _cachedSnapshot;

  ScheduleSnapshot? getLastSnapshot() => _cachedSnapshot;

  void saveSnapshot(ScheduleSnapshot snapshot) {
    _cachedSnapshot = snapshot;
  }
}