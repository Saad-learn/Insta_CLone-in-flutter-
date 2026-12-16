import 'dart:convert';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:http/http.dart' as http;
import 'package:http_parser/http_parser.dart';
import 'package:image_picker/image_picker.dart';
import 'package:insta_clone/utils/api_config.dart';

class ApiException implements Exception {
  ApiException(this.statusCode, this.message, [this.code]);

  final int statusCode;
  final String message;
  final String? code;

  @override
  String toString() => message;
}

/// Thin wrapper around the self-hosted REST API.
class ApiClient {
  ApiClient._();

  static Future<Map<String, String>> _headers({bool json = true}) async {
    final headers = <String, String>{};
    if (json) headers['Content-Type'] = 'application/json';

    final user = FirebaseAuth.instance.currentUser;
    if (user != null) {
      try {
        final token = await user.getIdToken();
        if (token != null && token.isNotEmpty) {
          headers['Authorization'] = 'Bearer $token';
        }
      } catch (_) {
        // Token retrieval can fail on unsupported platforms; dev auth still works.
      }
      // Used only when the backend has ALLOW_DEV_AUTH=true (local development).
      headers['x-user-id'] = user.uid;
    }

    return headers;
  }

  static Future<dynamic> get(
    String path, {
    Map<String, String>? query,
  }) async {
    final response = await http.get(
      ApiConfig.uri(path, query),
      headers: await _headers(json: false),
    );
    return _decode(response);
  }

  static Future<dynamic> post(
    String path, {
    Object? body,
    Map<String, String>? query,
  }) async {
    final response = await http.post(
      ApiConfig.uri(path, query),
      headers: await _headers(),
      body: jsonEncode(body ?? <String, dynamic>{}),
    );
    return _decode(response);
  }

  static Future<dynamic> patch(
    String path, {
    Object? body,
    Map<String, String>? query,
  }) async {
    final response = await http.patch(
      ApiConfig.uri(path, query),
      headers: await _headers(),
      body: jsonEncode(body ?? <String, dynamic>{}),
    );
    return _decode(response);
  }

  static Future<dynamic> delete(String path) async {
    final response = await http.delete(
      ApiConfig.uri(path),
      headers: await _headers(json: false),
    );
    return _decode(response);
  }

  /// Uploads an image or video and returns the relative storage path to save
  /// in the database (the API turns it back into a full URL when reading).
  static Future<String> uploadFile(
    XFile file, {
    String folder = 'misc',
  }) async {
    final request = http.MultipartRequest(
      'POST',
      ApiConfig.uri('/api/media', <String, String>{'folder': folder}),
    );
    request.headers.addAll(await _headers(json: false));

    final bytes = await file.readAsBytes();
    final name = file.name.isEmpty ? 'upload' : file.name;
    request.files.add(
      http.MultipartFile.fromBytes(
        'file',
        bytes,
        filename: name,
        contentType: _contentTypeFor(file, name),
      ),
    );

    final streamed = await request.send();
    final response = await http.Response.fromStream(streamed);
    final decoded = _decode(response);

    if (decoded is Map && decoded['storagePath'] is String) {
      return decoded['storagePath'] as String;
    }
    throw ApiException(response.statusCode, 'Upload failed.');
  }

  /// Fetches immediately, then re-fetches on an interval. This keeps the
  /// existing `StreamBuilder` UI working without Firestore's realtime streams.
  static Stream<T> poll<T>(
    Future<T> Function() fetch, {
    Duration interval = const Duration(seconds: 3),
  }) async* {
    yield await fetch();
    yield* Stream<void>.periodic(interval).asyncMap((_) => fetch());
  }

  static dynamic _decode(http.Response response) {
    dynamic decoded;
    try {
      decoded = response.body.isEmpty ? null : jsonDecode(response.body);
    } catch (_) {
      decoded = response.body;
    }

    if (response.statusCode >= 200 && response.statusCode < 300) {
      return decoded;
    }

    final message = decoded is Map && decoded['message'] is String
        ? decoded['message'] as String
        : 'Request failed (${response.statusCode}).';
    final code = decoded is Map && decoded['error'] is String
        ? decoded['error'] as String
        : null;
    throw ApiException(response.statusCode, message, code);
  }

  static MediaType _contentTypeFor(XFile file, String name) {
    final declared = file.mimeType;
    if (declared != null && declared.contains('/')) {
      return MediaType.parse(declared);
    }

    final lower = name.toLowerCase();
    if (lower.endsWith('.png')) return MediaType('image', 'png');
    if (lower.endsWith('.webp')) return MediaType('image', 'webp');
    if (lower.endsWith('.gif')) return MediaType('image', 'gif');
    if (lower.endsWith('.mov')) return MediaType('video', 'quicktime');
    if (lower.endsWith('.webm')) return MediaType('video', 'webm');
    if (lower.endsWith('.mp4') || lower.endsWith('.m4v')) {
      return MediaType('video', 'mp4');
    }
    if (lower.endsWith('.jpg') || lower.endsWith('.jpeg')) {
      return MediaType('image', 'jpeg');
    }
    return MediaType('image', 'jpeg');
  }
}
