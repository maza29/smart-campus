import '../entities/lesson_item.dart';
import '../repositories/schedule_repository.dart';

class GetScheduleUseCase {
  final ScheduleRepository _repository;

  const GetScheduleUseCase(this._repository);

  Future<ScheduleSnapshot> call({
    required String groupName,
    String dayOfWeek = 'Пн',
    bool simulateServiceFailure = false,
  }) {
    return _repository.getSchedule(
      groupName: groupName,
      dayOfWeek: dayOfWeek,
      simulateServiceFailure: simulateServiceFailure,
    );
  }
}