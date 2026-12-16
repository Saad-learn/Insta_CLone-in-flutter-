import 'package:flutter/foundation.dart';

/// Where the self-hosted backend lives.
///
/// Override it for a physical device or a deployed server:
///   flutter run --dart-define=API_BASE_URL=http://192.168.1.50:4000
class ApiConfig {
  ApiConfig._();

  static const String _override = String.fromEnvironment('API_BASE_URL');

  static String get baseUrl {
    if (_override.isNotEmpty) return _trim(_override);
    if (kIsWeb) return 'http://localhost:4000';
    if (defaultTargetPlatform == TargetPlatform.android) {
      // The Android emulator reaches the host machine through 10.0.2.2.
      return 'http://10.0.2.2:4000';
    }
    return 'http://localhost:4000';
  }

  /// Turns a stored relative path (e.g. `/uploads/posts/x.jpg`) into a full URL.
  static String resolve(String url) {
    if (url.isEmpty) return '';
    if (url.startsWith('http://') || url.startsWith('https://')) return url;
    if (url.startsWith('data:')) return url;
    if (url.startsWith('/')) return '$baseUrl$url';
    return '$baseUrl/$url';
  }

  static Uri uri(String path, [Map<String, String>? query]) {
    final parsed = Uri.parse('$baseUrl$path');
    if (query == null || query.isEmpty) return parsed;
    return parsed.replace(queryParameters: query);
  }

  static String _trim(String value) {
    return value.endsWith('/') ? value.substring(0, value.length - 1) : value;
  }
}
