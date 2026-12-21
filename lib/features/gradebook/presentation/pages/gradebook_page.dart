import 'package:flutter/material.dart';
import '../../../auth/domain/entities/auth_session.dart';
import '../../data/repositories/sqlite_gradebook_repository.dart';
import '../../domain/entities/grade_item.dart';

class GradebookPage extends StatefulWidget {
  final AuthUser user;
  final SqliteGradebookRepository repository;

  const GradebookPage({
    super.key,
    required this.user,
    required this.repository,
  });

  @override
  State<GradebookPage> createState() => _GradebookPageState();
}

class _GradebookPageState extends State<GradebookPage> {
  bool _isLoading = true;
  List<GradeItem> _allGrades = const [];
  List<int> _semesters = const [];
  int? _selectedSemester;

  @override
  void initState() {
    super.initState();
    _loadGrades();
  }

  Future<void> _loadGrades() async {
    final items = await widget.repository.getGradesForUser(widget.user.id);
    if (!mounted) {
      return;
    }
    final semesters = items.map((e) => e.semester).toSet().toList()..sort();
    setState(() {
      _allGrades = items;
      _semesters = semesters;
      _selectedSemester = semesters.isNotEmpty ? semesters.last : null;
      _isLoading = false;
    });
  }

  double? _averageScore(List<GradeItem> items) {
    final scores = items
        .map((e) => e.numericGrade)
        .whereType<int>()
        .toList();
    if (scores.isEmpty) {
      return null;
    }
    final sum = scores.reduce((a, b) => a + b);
    return sum / scores.length;
  }

  @override
  Widget build(BuildContext context) {
    final visibleGrades = _selectedSemester == null
        ? const <GradeItem>[]
        : _allGrades.where((g) => g.semester == _selectedSemester).toList();
    final avgAll = _averageScore(_allGrades);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Электронная зачётка'),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    widget.user.fullName,
                    style:
                    Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                      color: const Color(0xFF0C4A6E),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Группа: ${widget.user.groupName} • ${widget.user.course}',
                    style: const TextStyle(color: Color(0xFF0369A1)),
                  ),
                  if (avgAll != null) ...[
                    const SizedBox(height: 10),
                    Text(
                      'Средний балл: ${avgAll.toStringAsFixed(2)}',
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 15,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),
          if (_semesters.isEmpty)
            const Card(
              child: Padding(
                padding: EdgeInsets.all(16),
                child: Text(
                  'Оценок в зачётной книжке пока нет — первая сессия ещё впереди.',
                ),
              ),
            )
          else ...[
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: _semesters.map((sem) {
                  return Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: Text('$sem семестр'),
                      selected: sem == _selectedSemester,
                      onSelected: (_) {
                        setState(() => _selectedSemester = sem);
                      },
                    ),
                  );
                }).toList(),
              ),
            ),
            const SizedBox(height: 12),
            ...visibleGrades.map(
                  (item) => Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Card(
                  child: ListTile(
                    title: Text(
                      item.subject,
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                    subtitle: Text(
                      '${item.controlType} • ${item.teacher}\nДата: ${item.examDate}',
                    ),
                    isThreeLine: true,
                    trailing: Chip(
                      label: Text(
                        item.grade,
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 12,
                        ),
                      ),
                      visualDensity: VisualDensity.compact,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}