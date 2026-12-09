class LessonItem {
  final String id;
  final String timeRange;
  final String subject;
  final String lessonType; // Лекция, Практика, Лабораторная
  final String building;
  final String room;
  final String teacher;
  final String groupName;

  const LessonItem({
    required this.id,
    required this.timeRange,
    required this.subject,
    required this.lessonType,
    required this.building,
    required this.room,
    required this.teacher,
    required this.groupName,
  });

  factory LessonItem.fromJson(
      Map<String, dynamic> json, {
        required String groupName,
      }) {
    return LessonItem(
      id: json['id'] as String,
      timeRange: json['timeRange'] as String,
      subject: json['subject'] as String,
      lessonType: json['lessonType'] as String,
      building: json['building'] as String,
      room: json['room'] as String,
      teacher: json['teacher'] as String,
      groupName: groupName,
    );
  }
}

class ScheduleSnapshot {
  final List<LessonItem> lessons;
  final DateTime lastUpdated;
  final bool isFromCache;
  final String? serviceWarning;

  const ScheduleSnapshot({
    required this.lessons,
    required this.lastUpdated,
    this.isFromCache = false,
    this.serviceWarning,
  });
}