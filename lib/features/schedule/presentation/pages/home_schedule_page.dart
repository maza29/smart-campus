import 'package:flutter/material.dart';
import '../../../../core/reminder_service.dart';
import '../../../auth/domain/entities/auth_session.dart';
import '../../../auth/domain/usecases/login_usecase.dart';
import '../../../auth/presentation/pages/login_page.dart';
import '../../../booking/domain/usecases/book_slot_usecase.dart';
import '../../../booking/domain/usecases/cancel_booking_usecase.dart';
import '../../../booking/domain/usecases/get_booking_slots_usecase.dart';
import '../../../booking/presentation/pages/booking_page.dart';
import '../../../campus_map/presentation/campus_map_page.dart';
import 'vyatsu_schedule_page.dart';
import '../../../qr_pass/domain/usecases/generate_qr_pass_usecase.dart';
import '../../../qr_pass/presentation/pages/qr_pass_page.dart';
import '../../domain/entities/lesson_item.dart';
import '../../domain/usecases/get_schedule_usecase.dart';
import '../../domain/usecases/report_schedule_error_usecase.dart';

class HomeSchedulePage extends StatefulWidget {
  final AuthUser user;
  final GetScheduleUseCase getScheduleUseCase;
  final ReportScheduleErrorUseCase reportScheduleErrorUseCase;
  final GenerateQrPassUseCase generateQrPassUseCase;
  final GetBookingSlotsUseCase getBookingSlotsUseCase;
  final BookSlotUseCase bookSlotUseCase;
  final CancelBookingUseCase cancelBookingUseCase;
  final LoginUseCase loginUseCase;

  const HomeSchedulePage({
    super.key,
    required this.user,
    required this.getScheduleUseCase,
    required this.reportScheduleErrorUseCase,
    required this.generateQrPassUseCase,
    required this.getBookingSlotsUseCase,
    required this.bookSlotUseCase,
    required this.cancelBookingUseCase,
    required this.loginUseCase,
  });

  @override
  State<HomeSchedulePage> createState() => _HomeSchedulePageState();
}

class _HomeSchedulePageState extends State<HomeSchedulePage> {
  static const List<String> _days = ['Пн', 'Вт', 'Ср', 'Чт', 'Пт', 'Сб'];

  late String _selectedDay;
  bool _isLoading = true;
  ScheduleSnapshot? _snapshot;
  String? _fatalError;

  @override
  void initState() {
    super.initState();
    _selectedDay = _todayDayCode();
    _loadSchedule();
  }

  String _todayDayCode() {
    final weekday = DateTime.now().weekday;
    if (weekday >= 1 && weekday <= 6) {
      return _days[weekday - 1];
    }
    return 'Пн';
  }

  bool get _isSelectedToday => _selectedDay == _todayDayCode();

  int _parseMinutes(String hhmm) {
    final parts = hhmm.trim().split(':');
    if (parts.length != 2) return 0;
    final h = int.tryParse(parts[0]) ?? 0;
    final m = int.tryParse(parts[1]) ?? 0;
    return h * 60 + m;
  }

  (int startMin, int endMin)? _lessonRangeMinutes(String timeRange) {
    final normalized = timeRange.replaceAll('—', '-').replaceAll('–', '-');
    final parts = normalized.split('-');
    if (parts.length != 2) return null;
    return (_parseMinutes(parts[0]), _parseMinutes(parts[1]));
  }

  bool _isLessonFinished(LessonItem lesson, DateTime now) {
    final range = _lessonRangeMinutes(lesson.timeRange);
    if (range == null) return false;
    final nowMin = now.hour * 60 + now.minute;
    return nowMin >= range.$2;
  }

  Future<void> _loadSchedule() async {
    setState(() {
      _isLoading = true;
      _fatalError = null;
    });

    try {
      final snapshot = await widget.getScheduleUseCase(
        groupName: widget.user.groupName,
        dayOfWeek: _selectedDay,
      );
      if (_selectedDay == _todayDayCode()) {
        await ReminderService.requestPermission();
        final now = DateTime.now();
        for (final lesson in snapshot.lessons) {
          final range = _lessonRangeMinutes(lesson.timeRange);
          if (range == null) continue;
          final start = DateTime(
              now.year, now.month, now.day, range.$1 ~/ 60, range.$1 % 60);
          if (!start.isAfter(now)) continue;
          var remindAt = start.subtract(const Duration(hours: 1));
          if (!remindAt.isAfter(now)) {
            remindAt = now.add(const Duration(minutes: 1));
          }
          await ReminderService.schedule(
            id: ReminderService.stableId('lesson-${lesson.id}'),
            at: remindAt,
            title: 'Пара скоро начнётся',
            body:
                '${lesson.subject} — ${lesson.timeRange}, ${lesson.building}, ауд. ${lesson.room}',
          );
        }
      }
      if (!mounted) return;
      setState(() {
        _snapshot = snapshot;
        _isLoading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _fatalError = 'Сервис временно недоступен';
        _isLoading = false;
      });
    }
  }

  String _formatTime(DateTime dt) {
    final hh = dt.hour.toString().padLeft(2, '0');
    final mm = dt.minute.toString().padLeft(2, '0');
    return '$hh:$mm';
  }

  void _openStub(String title, String description) {
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: Text(description),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Закрыть'),
          ),
        ],
      ),
    );
  }

  void _openCampusMap(String? building) {
    Navigator.of(context).push(MaterialPageRoute<void>(
      builder: (_) => CampusMapPage(initialBuilding: building),
    ));
  }

  Future<void> _openReportErrorDialog(LessonItem lesson) async {
    final controller = TextEditingController();
    final sent = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        bool sending = false;
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: const Text('Сообщить об ошибке'),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${lesson.subject} (${lesson.timeRange})',
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: controller,
                    maxLines: 3,
                    decoration: const InputDecoration(
                      hintText:
                          'Например: неверная аудитория или преподаватель',
                      border: OutlineInputBorder(),
                    ),
                  ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: sending
                      ? null
                      : () => Navigator.of(dialogContext).pop(false),
                  child: const Text('Отмена'),
                ),
                FilledButton(
                  onPressed: sending
                      ? null
                      : () async {
                          setDialogState(() => sending = true);
                          final ok = await widget.reportScheduleErrorUseCase(
                            lessonId: lesson.id,
                            comment: controller.text,
                          );
                          if (!dialogContext.mounted) return;
                          Navigator.of(dialogContext).pop(ok);
                        },
                  child: const Text('Отправить'),
                ),
              ],
            );
          },
        );
      },
    );

    controller.dispose();

    if (!mounted) return;
    if (sent == true) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Обращение об ошибке отправлено в учебную часть'),
        ),
      );
    }
  }

  void _logout() {
    Navigator.of(context).pushReplacement(
      MaterialPageRoute<void>(
        builder: (_) => LoginPage(
          loginUseCase: widget.loginUseCase,
          onLoggedIn: (user) => HomeSchedulePage(
            user: user,
            getScheduleUseCase: widget.getScheduleUseCase,
            reportScheduleErrorUseCase: widget.reportScheduleErrorUseCase,
            generateQrPassUseCase: widget.generateQrPassUseCase,
            getBookingSlotsUseCase: widget.getBookingSlotsUseCase,
            bookSlotUseCase: widget.bookSlotUseCase,
            cancelBookingUseCase: widget.cancelBookingUseCase,
            loginUseCase: widget.loginUseCase,
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final lessons = _snapshot?.lessons ?? const <LessonItem>[];
    final now = DateTime.now();

    final activeOrUpcoming = _isSelectedToday
        ? lessons.where((l) => !_isLessonFinished(l, now)).toList()
        : lessons;
    final allTodayFinished =
        _isSelectedToday && lessons.isNotEmpty && activeOrUpcoming.isEmpty;

    final primaryLesson = _isSelectedToday && activeOrUpcoming.isNotEmpty
        ? activeOrUpcoming.first
        : null;
    final secondaryLessons = _isSelectedToday
        ? (primaryLesson != null ? activeOrUpcoming.skip(1).toList() : lessons)
        : lessons;

    return Scaffold(
      appBar: AppBar(
        title: const Text('SmartCampus — Расписание'),
        actions: [
          IconButton(
            onPressed: () => Navigator.of(context).push(MaterialPageRoute<void>(
              builder: (_) =>
                  VyatsuSchedulePage(initialGroup: widget.user.groupName),
            )),
            tooltip: 'Официальное расписание ВятГУ',
            icon: const Icon(Icons.public),
          ),
          IconButton(
            onPressed: _logout,
            tooltip: 'Выйти',
            icon: const Icon(Icons.logout),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _loadSchedule,
        child: LayoutBuilder(
          builder: (context, constraints) {
            return SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(16),
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  minHeight: constraints.maxHeight - 32,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                widget.user.fullName,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: Theme.of(context)
                                    .textTheme
                                    .titleMedium
                                    ?.copyWith(
                                      fontWeight: FontWeight.bold,
                                      color: const Color(0xFF0C4A6E),
                                    ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                'Группа: ${widget.user.groupName} • ${widget.user.course}',
                                style: const TextStyle(
                                  fontSize: 13,
                                  color: Color(0xFF0369A1),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        OutlinedButton.icon(
                          onPressed: () {
                            Navigator.of(context).push(
                              MaterialPageRoute<void>(
                                builder: (_) => QrPassPage(
                                  generateQrPassUseCase:
                                      widget.generateQrPassUseCase,
                                  userId: widget.user.id,
                                  holderName: widget.user.fullName,
                                  holderStatus:
                                      'Студент • ${widget.user.course} (${widget.user.groupName})',
                                ),
                              ),
                            );
                          },
                          icon: const Icon(Icons.qr_code_2, size: 18),
                          label: const Text('QR-пропуск'),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: _days.map((day) {
                          final isSelected = day == _selectedDay;
                          return Padding(
                            padding: const EdgeInsets.only(right: 8),
                            child: ChoiceChip(
                              label: Text(day),
                              selected: isSelected,
                              onSelected: _isLoading
                                  ? null
                                  : (_) {
                                      setState(() => _selectedDay = day);
                                      _loadSchedule();
                                    },
                            ),
                          );
                        }).toList(),
                      ),
                    ),
                    if (_snapshot != null &&
                        (_snapshot!.isFromCache ||
                            _snapshot!.serviceWarning != null)) ...[
                      const SizedBox(height: 12),
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: const Color(0xFFE0F2FE),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: const Color(0xFF0284C7)),
                        ),
                        child: Text(
                          '${_snapshot!.serviceWarning ?? 'Сервис временно недоступен'}. '
                          'Показаны сохраненные данные (${_formatTime(_snapshot!.lastUpdated)}).',
                        ),
                      ),
                    ],
                    const SizedBox(height: 16),
                    if (_isLoading)
                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: 48),
                        child: Center(child: CircularProgressIndicator()),
                      )
                    else if (_fatalError != null)
                      Card(
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            children: [
                              Text(_fatalError!),
                              const SizedBox(height: 12),
                              FilledButton(
                                onPressed: _loadSchedule,
                                child: const Text('Повторить'),
                              ),
                            ],
                          ),
                        ),
                      )
                    else if (lessons.isEmpty)
                      Card(
                        color: Colors.white,
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: Text(
                            'На выбранный день ($_selectedDay) занятий нет.',
                            style: const TextStyle(color: Color(0xFF0369A1)),
                          ),
                        ),
                      )
                    else ...[
                      if (allTodayFinished) ...[
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: const Color(0xFFE0F2FE),
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(color: const Color(0xFF0284C7)),
                          ),
                          child: const Text(
                            'На сегодня пары уже прошли.',
                            style: TextStyle(
                              fontWeight: FontWeight.w600,
                              color: Color(0xFF0C4A6E),
                            ),
                          ),
                        ),
                        const SizedBox(height: 14),
                      ],
                      if (primaryLesson != null) ...[
                        const Text(
                          'СЕЙЧАС / СЛЕДУЮЩАЯ ПАРА',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF0369A1),
                          ),
                        ),
                        const SizedBox(height: 8),
                        _PrimaryLessonCard(
                          lesson: primaryLesson,
                          onMapPressed: () =>
                              _openCampusMap(primaryLesson.building),
                          onErrorPressed: () =>
                              _openReportErrorDialog(primaryLesson),
                        ),
                        const SizedBox(height: 16),
                      ],
                      Text(
                        _isSelectedToday
                            ? 'РАСПИСАНИЕ НА СЕГОДНЯ ($_selectedDay)'
                            : 'РАСПИСАНИЕ НА $_selectedDay',
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF0369A1),
                        ),
                      ),
                      const SizedBox(height: 8),
                      ...secondaryLessons.map(
                        (item) => Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: Card(
                            color: Colors.white,
                            child: ListTile(
                              title: Text(
                                item.subject,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              subtitle: Text(
                                '${item.timeRange} • ${item.lessonType}\n'
                                '${item.building}, ${item.room} • ${item.teacher}',
                              ),
                              isThreeLine: true,
                              trailing: IconButton(
                                icon: const Icon(Icons.warning_amber_outlined),
                                tooltip: 'Ошибка',
                                onPressed: () => _openReportErrorDialog(item),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                    const SizedBox(height: 20),
                    const Text(
                      'БЫСТРЫЕ ДЕЙСТВИЯ',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF0369A1),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                          child: SizedBox(
                            height: 48,
                            child: FilledButton.tonal(
                              onPressed: () => _openStub(
                                'Зачетка (заглушка)',
                                'Раздел электронной зачетки будет подключен следующим этапом.',
                              ),
                              child: const Text('Зачетка'),
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: SizedBox(
                            height: 48,
                            child: FilledButton(
                              onPressed: () {
                                Navigator.of(context).push(
                                  MaterialPageRoute<void>(
                                    builder: (_) => BookingPage(
                                      getSlotsUseCase:
                                          widget.getBookingSlotsUseCase,
                                      bookSlotUseCase: widget.bookSlotUseCase,
                                      cancelBookingUseCase:
                                          widget.cancelBookingUseCase,
                                      userId: widget.user.id,
                                    ),
                                  ),
                                );
                              },
                              child: const Text('Бронь мест'),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

class _PrimaryLessonCard extends StatelessWidget {
  final LessonItem lesson;
  final VoidCallback onMapPressed;
  final VoidCallback onErrorPressed;

  const _PrimaryLessonCard({
    required this.lesson,
    required this.onMapPressed,
    required this.onErrorPressed,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      color: Colors.white,
      elevation: 1,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  lesson.timeRange,
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                ),
                Chip(
                  label: Text(lesson.lessonType),
                  visualDensity: VisualDensity.compact,
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              lesson.subject,
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
            ),
            const SizedBox(height: 4),
            Text('${lesson.building}, ${lesson.room} • ${lesson.teacher}'),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: FilledButton.icon(
                    onPressed: onMapPressed,
                    icon: const Icon(Icons.location_on_outlined),
                    label: const Text('На карте'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: onErrorPressed,
                    icon: const Icon(Icons.warning_amber_outlined),
                    label: const Text('Ошибка'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
