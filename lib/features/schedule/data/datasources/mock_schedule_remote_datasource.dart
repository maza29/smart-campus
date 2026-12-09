import 'dart:async';
import 'dart:convert';
import 'package:flutter/services.dart';
import '../../domain/entities/lesson_item.dart';

class ServiceTimeoutException implements Exception {
  final String message;
  const ServiceTimeoutException([
    this.message = 'Сервис временно недоступен',
  ]);
}

class MockScheduleRemoteDataSource {
  static const String assetPath = 'assets/mock_data/schedules.json';
  Map<String, dynamic>? _cachedJson;

  Future<Map<String, dynamic>> _loadSchedulesMap() async {
    if (_cachedJson != null) return _cachedJson!;
    final rawJson = await rootBundle.loadString(assetPath);
    _cachedJson = jsonDecode(rawJson) as Map<String, dynamic>;
    return _cachedJson!;
  }

  Future<List<LessonItem>> fetchSchedule({
    required String groupName,
    String dayOfWeek = 'Пн',
    bool simulateFailure = false,
  }) async {
    if (simulateFailure) {
      await Future<void>.delayed(const Duration(seconds: 5));
      throw const ServiceTimeoutException('Сервис временно недоступен');
    }

    await Future<void>.delayed(const Duration(milliseconds: 300));

    final schedulesMap = await _loadSchedulesMap();
    final groupMap = schedulesMap[groupName] as Map<String, dynamic>?;
    if (groupMap == null) return const [];

    final dayList = groupMap[dayOfWeek] as List<dynamic>? ?? const [];
    return dayList
        .cast<Map<String, dynamic>>()
        .map((item) => LessonItem.fromJson(item, groupName: groupName))
        .toList();
  }

  Future<bool> sendErrorReport({
    required String lessonId,
    required String comment,
  }) async {
    await Future<void>.delayed(const Duration(milliseconds: 300));
    return lessonId.isNotEmpty && comment.isNotEmpty;
  }
}