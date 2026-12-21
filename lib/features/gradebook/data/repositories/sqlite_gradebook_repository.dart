import '../../../../core/local_database.dart';
import '../../domain/entities/grade_item.dart';

class SqliteGradebookRepository {
  Future<List<GradeItem>> getGradesForUser(String userId) async {
    final db = await LocalDatabase.instance.database;
    final rows = await db.query(
      'grades',
      where: 'user_id = ?',
      whereArgs: [userId],
      orderBy: 'semester ASC, id ASC',
    );
    return rows
        .map(
          (row) => GradeItem(
        id: row['id'] as int,
        userId: row['user_id'] as String,
        semester: row['semester'] as int,
        subject: row['subject'] as String,
        controlType: row['control_type'] as String,
        grade: row['grade'] as String,
        teacher: row['teacher'] as String,
        examDate: row['exam_date'] as String,
      ),
    )
        .toList();
  }
}