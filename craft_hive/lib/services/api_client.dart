import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';

class CraftHiveApi {
  CraftHiveApi({http.Client? client, String? baseUrl})
    : _client = client ?? http.Client(),
      baseUrl = baseUrl ?? _defaultBaseUrl;

  static const tokenStorageKey = 'crafthive_api_token';
  static const _configuredBaseUrl = String.fromEnvironment('API_BASE_URL');

  static String get _defaultBaseUrl {
    if (_configuredBaseUrl.isNotEmpty) {
      return _configuredBaseUrl;
    }

    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      return 'http://10.0.2.2:8000/api';
    }

    return 'http://127.0.0.1:8000/api';
  }

  final http.Client _client;
  final String baseUrl;
  final FlutterSecureStorage _secureStorage = const FlutterSecureStorage();
  String? _token;

  String? get token => _token;

  Future<String?> readStoredToken() =>
      _secureStorage.read(key: tokenStorageKey);

  Future<void> saveToken(String token) async {
    _token = token;
    await _secureStorage.write(key: tokenStorageKey, value: token);
  }

  Future<void> clearToken() async {
    _token = null;
    await _secureStorage.delete(key: tokenStorageKey);
  }

  Future<Map<String, dynamic>> login({
    required String email,
    required String password,
  }) {
    return _send(
      'POST',
      '/auth/login',
      body: {'email': email, 'password': password, 'device_name': 'CraftHive'},
    );
  }

  Future<Map<String, dynamic>> register({
    required String name,
    required String email,
    required String password,
  }) {
    return _send(
      'POST',
      '/auth/register',
      body: {
        'name': name,
        'email': email,
        'password': password,
        'password_confirmation': password,
        'device_name': 'CraftHive',
      },
    );
  }

  Future<Map<String, dynamic>> me() => _send('GET', '/auth/me');

  Future<Map<String, dynamic>> logout() => _send('DELETE', '/auth/logout');

  Future<Map<String, dynamic>> categories() => _send('GET', '/categories');

  Future<Map<String, dynamic>> posts({
    String? search,
    int? categoryId,
    String? topic,
    String? author,
    int? minLikes,
    String sort = 'trending',
  }) {
    final query = <String, String>{'sort': sort, 'per_page': '20'};
    if (search != null && search.trim().isNotEmpty) {
      query['search'] = search.trim();
    }
    if (categoryId != null) {
      query['category_id'] = '$categoryId';
    }
    if (topic != null && topic.isNotEmpty) {
      query['topic'] = topic;
    }
    if (author != null && author.isNotEmpty) {
      query['author'] = author;
    }
    if (minLikes != null) {
      query['min_likes'] = '$minLikes';
    }
    return _send('GET', '/posts', query: query);
  }

  Future<Map<String, dynamic>> post(int id) => _send('GET', '/posts/$id');

  Future<Map<String, dynamic>> createPost({
    required String title,
    required String body,
    String? topic,
    int? categoryId,
    XFile? image,
  }) async {
    final fields = <String, String>{'title': title, 'body': body};
    if (topic != null && topic.isNotEmpty) {
      fields['topic'] = topic;
    }
    if (categoryId != null) {
      fields['category_id'] = '$categoryId';
    }

    if (image == null) {
      return _send('POST', '/posts', body: fields);
    }

    final request = http.MultipartRequest('POST', _uri('/posts'));
    request.headers.addAll(_headers(json: false));
    request.fields.addAll(fields);
    request.files.add(
      http.MultipartFile.fromBytes(
        'image',
        await image.readAsBytes(),
        filename: image.name,
      ),
    );
    return _decodeStreamed(_client.send(request));
  }

  Future<Map<String, dynamic>> like(int postId) =>
      _send('PUT', '/posts/$postId/like');

  Future<Map<String, dynamic>> unlike(int postId) =>
      _send('DELETE', '/posts/$postId/like');

  Future<Map<String, dynamic>> comments(int postId) =>
      _send('GET', '/posts/$postId/comments');

  Future<Map<String, dynamic>> comment(int postId, String body) =>
      _send('POST', '/posts/$postId/comments', body: {'body': body});

  Future<Map<String, dynamic>> reportPost(int postId, String reason) =>
      _send('POST', '/posts/$postId/reports', body: {'reason': reason});

  Future<Map<String, dynamic>> dashboard() => _send('GET', '/dashboard');

  Future<Map<String, dynamic>> notifications() =>
      _send('GET', '/notifications');

  Future<Map<String, dynamic>> markNotificationRead(String id) =>
      _send('POST', '/notifications/$id/read');

  Future<Map<String, dynamic>> markAllNotificationsRead() =>
      _send('POST', '/notifications/read-all');

  Future<Map<String, dynamic>> profile(int id) => _send('GET', '/users/$id');

  Future<Map<String, dynamic>> follow(int userId) =>
      _send('POST', '/users/$userId/follow');

  Future<Map<String, dynamic>> unfollow(int userId) =>
      _send('DELETE', '/users/$userId/follow');

  Future<Map<String, dynamic>> users() => _send('GET', '/admin/users');

  Future<Map<String, dynamic>> updateUser(
    int id, {
    String? role,
    bool? isActive,
  }) {
    final body = <String, dynamic>{};
    if (role != null) {
      body['role'] = role;
    }
    if (isActive != null) {
      body['is_active'] = isActive;
    }
    return _send('PATCH', '/admin/users/$id', body: body);
  }

  Future<Map<String, dynamic>> createCategory({
    required String name,
    String? description,
  }) {
    return _send(
      'POST',
      '/categories',
      body: {
        'name': name,
        if (description != null && description.isNotEmpty)
          'description': description,
      },
    );
  }

  Future<Map<String, dynamic>> reports({String? status}) => _send(
    'GET',
    '/moderation/reports',
    query: status == null ? null : {'status': status},
  );

  Future<Map<String, dynamic>> resolveReport(
    int reportId, {
    required String status,
    required bool hideContent,
  }) {
    return _send(
      'PATCH',
      '/moderation/reports/$reportId',
      body: {'status': status, 'hide_content': hideContent},
    );
  }

  Future<Map<String, dynamic>> _send(
    String method,
    String path, {
    Map<String, String>? query,
    Object? body,
  }) async {
    final uri = _uri(path, query: query);
    final headers = _headers();

    final response = switch (method) {
      'GET' => await _client.get(uri, headers: headers),
      'POST' => await _client.post(
        uri,
        headers: headers,
        body: jsonEncode(body),
      ),
      'PUT' => await _client.put(uri, headers: headers, body: jsonEncode(body)),
      'PATCH' => await _client.patch(
        uri,
        headers: headers,
        body: jsonEncode(body),
      ),
      'DELETE' => await _client.delete(uri, headers: headers),
      _ => throw ArgumentError.value(
        method,
        'method',
        'Unsupported HTTP method',
      ),
    };

    return _parseResponse(response.statusCode, response.body);
  }

  Uri _uri(String path, {Map<String, String>? query}) {
    final root = baseUrl.endsWith('/')
        ? baseUrl.substring(0, baseUrl.length - 1)
        : baseUrl;
    return Uri.parse('$root$path').replace(queryParameters: query);
  }

  Map<String, String> _headers({bool json = true}) => {
    'Accept': 'application/json',
    if (json) 'Content-Type': 'application/json',
    if (_token != null) 'Authorization': 'Bearer $_token',
  };

  Future<Map<String, dynamic>> _decodeStreamed(
    Future<http.StreamedResponse> response,
  ) async {
    final resolved = await response;
    final body = await resolved.stream.bytesToString();
    return _parseResponse(resolved.statusCode, body);
  }

  Map<String, dynamic> _parseResponse(int statusCode, String body) {
    final decoded = body.isEmpty
        ? <String, dynamic>{}
        : jsonDecode(body) as Map<String, dynamic>;
    if (statusCode < 200 || statusCode >= 300) {
      final errors = decoded['errors'];
      final message = errors is Map
          ? errors.values.expand((value) => value as List).join('\n')
          : decoded['message']?.toString();
      throw ApiException(
        message ?? 'Request failed ($statusCode).',
        statusCode,
      );
    }
    return decoded;
  }
}

class ApiException implements Exception {
  const ApiException(this.message, this.statusCode);

  final String message;
  final int statusCode;

  @override
  String toString() => message;
}
