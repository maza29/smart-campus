import 'dart:async';
import 'dart:convert';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import '../../domain/entities/lesson_item.dart';

class ServiceTimeoutException implements Exception {
  final String message;
  const ServiceTimeoutException([
    this.message = 'Сервис временно недоступен',
  ]);

  @override
  String toString() => message;
}

class VyatsuScheduleRemoteDataSource {
  // Ссылка на актуальный JSON, который обновляет GitHub Actions
  static const String remoteJsonUrl =
      'https://raw.githubusercontent.com/maza29/smart-campus/develop/assets/mock_data/schedules.json';
  static const String fallbackAssetPath = 'assets/mock_data/schedules.json';

  Map<String, dynamic>? _cachedRemoteJson;

  Future<Map<String, dynamic>> _fetchRemoteJson() async {
    try {
      final response = await http
          .get(Uri.parse(remoteJsonUrl))
          .timeout(const Duration(seconds: 5));

      if (response.statusCode == 200) {
        final decoded =
        jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>;
        _cachedRemoteJson = decoded;
        return decoded;
      }
      throw const ServiceTimeoutException('Не удалось загрузить расписание');
    } on TimeoutException {
      throw const ServiceTimeoutException('Превышено время ожидания (5 сек)');
    } catch (_) {
      throw const ServiceTimeoutException('Нет подключения к интернету');
    }
  }

  Future<List<LessonItem>> fetchSchedule({
    required String groupName,
    String dayOfWeek = 'Пн',
    bool simulateFailure = false,
  }) async {
    if (simulateFailure) {
      throw const ServiceTimeoutException('Сервис временно недоступен');
    }

    final schedulesMap = _cachedRemoteJson ?? await _fetchRemoteJson();
    return _extractLessons(schedulesMap, groupName, dayOfWeek);
  }

  /// Резервная загрузка из встроенного JSON, если нет сети при первом запуске
  Future<List<LessonItem>> fetchFallbackFromAssets({
    required String groupName,
    String dayOfWeek = 'Пн',
  }) async {
    final rawJson = await rootBundle.loadString(fallbackAssetPath);
    final schedulesMap = jsonDecode(rawJson) as Map<String, dynamic>;
    return _extractLessons(schedulesMap, groupName, dayOfWeek);
  }

  List<LessonItem> _extractLessons(
      Map<String, dynamic> schedulesMap,
      String groupName,
      String dayOfWeek,
      ) {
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