import 'dart:convert';
import 'dart:io';

/// Shared HTTP session for the optional SQLite API mode.
class ApiSession {
  static const baseUrl = String.fromEnvironment('SMARTCAMPUS_API');
  static String? token;

  static Future<Map<String, dynamic>> request(
    String method,
    String path, {
    Map<String, Object?>? body,
    bool authenticated = false,
  }) async {
    final client = HttpClient()..connectionTimeout = const Duration(seconds: 8);
    try {
      final request = await client.openUrl(method, Uri.parse('$baseUrl$path'));
      request.headers.contentType = ContentType.json;
      if (authenticated && token != null) {
        request.headers.set(HttpHeaders.authorizationHeader, 'Bearer $token');
      }
      if (body != null) request.write(jsonEncode(body));
      final response = await request.close();
      final text = await response.transform(utf8.decoder).join();
      final data = text.isEmpty
          ? <String, dynamic>{}
          : jsonDecode(text) as Map<String, dynamic>;
      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw HttpException(data['error']?.toString() ??
            'Ошибка сервера (${response.statusCode})');
      }
      return data;
    } finally {
      client.close(force: true);
    }
  }
}
