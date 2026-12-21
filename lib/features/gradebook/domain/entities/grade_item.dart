class GradeItem {
  final int id;
  final String userId;
  final int semester;
  final String subject;
  final String controlType;
  final String grade;
  final String teacher;
  final String examDate;

  const GradeItem({
    required this.id,
    required this.userId,
    required this.semester,
    required this.subject,
    required this.controlType,
    required this.grade,
    required this.teacher,
    required this.examDate,
  });

  int? get numericGrade {
    if (grade.contains('(5)')) {
      return 5;
    }
    if (grade.contains('(4)')) {
      return 4;
    }
    if (grade.contains('(3)')) {
      return 3;
    }
    if (grade.contains('(2)')) {
      return 2;
    }
    return null;
  }
}