import 'package:flutter/services.dart';

/// Schedules local Android notifications. Remote FCM push is a separate setup.
class ReminderService {
  static const _channel = MethodChannel('smart_campus/reminders');

  static int stableId(String value) => value.codeUnits
      .fold<int>(0, (hash, unit) => (hash * 31 + unit) & 0x7fffffff);

  static Future<void> requestPermission() async {
    try {
      await _channel.invokeMethod<bool>('requestPermission');
    } on PlatformException {
      // Unsupported or disabled notifications should not block core app actions.
    } on MissingPluginException {
      // Keep other targets usable.
    }
  }

  static Future<void> schedule(
      {required int id,
      required DateTime at,
      required String title,
      required String body}) async {
    if (!at.isAfter(DateTime.now())) return;
    try {
      await _channel.invokeMethod<bool>('schedule', {
        'id': id,
        'atMillis': at.millisecondsSinceEpoch,
        'title': title,
        'body': body,
      });
    } on PlatformException {
      // Notifications are optional and must not interrupt app actions.
    } on MissingPluginException {
      // Keep other targets usable.
    }
  }

  static Future<void> cancel(int id) async {
    try {
      await _channel.invokeMethod<bool>('cancel', {'id': id});
    } on PlatformException {
      // Ignore if notifications have already been disabled.
    } on MissingPluginException {
      // Keep other targets usable.
    }
  }
}
