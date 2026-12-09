import '../repositories/schedule_repository.dart';

class ReportScheduleErrorUseCase {
  final ScheduleRepository _repository;

  const ReportScheduleErrorUseCase(this._repository);

  Future<bool> call({
    required String lessonId,
    required String comment,
  }) async {
    final trimmed = comment.trim();
    if (trimmed.isEmpty) return false;
    return _repository.reportScheduleError(
      lessonId: lessonId,
      comment: trimmed,
    );
  }
}