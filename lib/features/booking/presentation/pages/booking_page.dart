import 'package:flutter/material.dart';
import '../../../../core/reminder_service.dart';
import '../../domain/entities/booking_slot.dart';
import '../../domain/usecases/book_slot_usecase.dart';
import '../../domain/usecases/cancel_booking_usecase.dart';
import '../../domain/usecases/get_booking_slots_usecase.dart';

class BookingPage extends StatefulWidget {
  final GetBookingSlotsUseCase getSlotsUseCase;
  final BookSlotUseCase bookSlotUseCase;
  final CancelBookingUseCase cancelBookingUseCase;
  final String userId;
  final String initialBuilding;

  const BookingPage({
    super.key,
    required this.getSlotsUseCase,
    required this.bookSlotUseCase,
    required this.cancelBookingUseCase,
    required this.userId,
    this.initialBuilding = 'Корпус 1',
  });

  @override
  State<BookingPage> createState() => _BookingPageState();
}

class _BookingPageState extends State<BookingPage> {
  bool _isLoading = true;
  bool _isSubmitting = false;
  List<BookingSlot> _slots = const [];
  String? _selectedSlotId;
  String? _conflictMessage;
  String? _successMessage;

  @override
  void initState() {
    super.initState();
    _loadSlots();
  }

  Future<void> _loadSlots() async {
    setState(() {
      _isLoading = true;
      _conflictMessage = null;
      _successMessage = null;
    });

    final slots =
        await widget.getSlotsUseCase(building: widget.initialBuilding);
    if (!mounted) return;

    final firstFree =
        slots.where((s) => !s.isBooked).cast<BookingSlot?>().firstWhere(
              (s) => s != null,
              orElse: () => null,
            );

    setState(() {
      _slots = slots;
      _selectedSlotId = firstFree?.id;
      _isLoading = false;
    });
  }

  Future<void> _onBookPressed() async {
    final slotId = _selectedSlotId;
    if (slotId == null || _isSubmitting) return;

    setState(() {
      _isSubmitting = true;
      _conflictMessage = null;
      _successMessage = null;
    });

    final result = await widget.bookSlotUseCase(
      slotId: slotId,
      userId: widget.userId,
    );

    if (result case BookingSuccess(:final slot)) {
      await ReminderService.requestPermission();
      final startText = slot.timeRange.split(RegExp(r'\s*[–—-]\s*')).first;
      final time = startText.split(':');
      final now = DateTime.now();
      var start = DateTime(
          now.year,
          now.month,
          now.day,
          int.tryParse(time.first) ?? now.hour,
          time.length > 1 ? int.tryParse(time[1]) ?? 0 : 0);
      if (!start.isAfter(now)) start = start.add(const Duration(days: 1));
      var remindAt = start.subtract(const Duration(minutes: 10));
      if (!remindAt.isAfter(now)) {
        remindAt = now.add(const Duration(minutes: 1));
      }
      await ReminderService.schedule(
        id: ReminderService.stableId('booking-${slot.id}'),
        at: remindAt,
        title: 'Напоминание о брони',
        body:
            '${slot.roomName}, начало в ${slot.timeRange.split(RegExp(r'\s*[–—-]\s*')).first}',
      );
    }

    final updatedSlots = await widget.getSlotsUseCase(
      building: widget.initialBuilding,
    );

    if (!mounted) return;

    final nextFree = updatedSlots
        .where((s) => !s.isBooked)
        .cast<BookingSlot?>()
        .firstWhere((s) => s != null, orElse: () => null);

    setState(() {
      _slots = updatedSlots;
      _selectedSlotId = nextFree?.id;
      _isSubmitting = false;

      switch (result) {
        case BookingSuccess(:final slot):
          _successMessage =
              'Забронировано: ${slot.timeRange} (${slot.roomName})';
        case BookingConflict(:final message):
          _conflictMessage = message;
      }
    });
  }

  Future<void> _onCancelPressed(BookingSlot slot) async {
    setState(() => _isSubmitting = true);
    final cancelled = await widget.cancelBookingUseCase(
      slotId: slot.id,
      userId: widget.userId,
    );
    if (cancelled) {
      await ReminderService.cancel(
          ReminderService.stableId('booking-${slot.id}'));
    }
    if (!mounted) return;
    await _loadSlots();
    if (!mounted) return;
    setState(() {
      _isSubmitting = false;
      _successMessage = cancelled ? 'Бронь отменена' : null;
      _conflictMessage = cancelled ? null : 'Не удалось отменить бронь';
    });
  }

  @override
  Widget build(BuildContext context) {
    final selectedSlot = _slots
        .where((s) => s.id == _selectedSlotId && !s.isBooked)
        .cast<BookingSlot?>()
        .firstWhere((s) => s != null, orElse: () => null);

    final spaceTitle = _slots.isNotEmpty
        ? _slots.first.roomName
        : 'Коворкинг «Точка кипения» (1-104)';
    final capacityInfo = _slots.isNotEmpty
        ? _slots.first.capacityInfo
        : 'до 6 чел. • Wi-Fi, розетки';

    return Scaffold(
      appBar: AppBar(
        title: const Text('Бронирование мест'),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          spaceTitle,
                          style:
                              Theme.of(context).textTheme.titleMedium?.copyWith(
                                    fontWeight: FontWeight.bold,
                                  ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '${widget.initialBuilding} • $capacityInfo',
                          style: TextStyle(color: Colors.grey[700]),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  'ВЫБЕРИТЕ ВРЕМЕННОЙ СЛОТ',
                  style: Theme.of(context).textTheme.labelMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                        color: Colors.grey[700],
                      ),
                ),
                const SizedBox(height: 8),
                ..._slots.map((slot) {
                  final isSelected =
                      !slot.isBooked && slot.id == _selectedSlotId;
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: InkWell(
                      onTap: slot.isBooked || _isSubmitting
                          ? () {
                              setState(() {
                                _conflictMessage =
                                    'Слот только что заняли. Выберите другое время или соседнюю зону';
                                _successMessage = null;
                              });
                            }
                          : () {
                              setState(() {
                                _selectedSlotId = slot.id;
                                _conflictMessage = null;
                              });
                            },
                      borderRadius: BorderRadius.circular(8),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 12,
                        ),
                        decoration: BoxDecoration(
                          color: slot.isBooked
                              ? Theme.of(context)
                                  .colorScheme
                                  .surfaceContainerHighest
                              : Theme.of(context).colorScheme.surface,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(
                            color: isSelected
                                ? Theme.of(context).colorScheme.primary
                                : Theme.of(context).colorScheme.outlineVariant,
                            width: isSelected ? 2 : 1,
                          ),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              slot.timeRange,
                              style: TextStyle(
                                fontWeight: isSelected
                                    ? FontWeight.bold
                                    : FontWeight.w500,
                                color: slot.isBooked ? Colors.grey[600] : null,
                              ),
                            ),
                            Row(
                              children: [
                                Text(
                                  slot.isBooked
                                      ? 'Занято'
                                      : (isSelected ? 'Выбрано' : 'Свободно'),
                                  style: TextStyle(
                                    fontWeight: isSelected
                                        ? FontWeight.bold
                                        : FontWeight.normal,
                                    color: slot.isBooked
                                        ? Colors.grey[600]
                                        : Theme.of(context).colorScheme.primary,
                                  ),
                                ),
                                if (isSelected) ...[
                                  const SizedBox(width: 6),
                                  Icon(
                                    Icons.check,
                                    size: 18,
                                    color:
                                        Theme.of(context).colorScheme.primary,
                                  ),
                                ],
                                if (slot.bookedByUserId == widget.userId)
                                  IconButton(
                                    tooltip: 'Отменить бронь',
                                    onPressed: _isSubmitting
                                        ? null
                                        : () => _onCancelPressed(slot),
                                    icon: const Icon(Icons.close),
                                  ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                }),
                const SizedBox(height: 12),
                SizedBox(
                  height: 48,
                  child: FilledButton(
                    onPressed: (selectedSlot == null || _isSubmitting)
                        ? null
                        : _onBookPressed,
                    child: _isSubmitting
                        ? const SizedBox(
                            width: 22,
                            height: 22,
                            child: CircularProgressIndicator(strokeWidth: 2.5),
                          )
                        : Text(
                            selectedSlot != null
                                ? 'Забронировать ${selectedSlot.timeRange}'
                                : 'Нет свободных слотов',
                          ),
                  ),
                ),
                if (_successMessage != null) ...[
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Theme.of(context).colorScheme.secondaryContainer,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      _successMessage!,
                      style: TextStyle(
                        color:
                            Theme.of(context).colorScheme.onSecondaryContainer,
                      ),
                    ),
                  ),
                ],
                if (_conflictMessage != null) ...[
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Theme.of(context).colorScheme.errorContainer,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color: Theme.of(context).colorScheme.error,
                      ),
                    ),
                    child: Text(
                      _conflictMessage!,
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.onErrorContainer,
                      ),
                    ),
                  ),
                ],
              ],
            ),
    );
  }
}
