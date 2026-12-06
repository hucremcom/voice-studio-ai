import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:http/http.dart' as http;
import 'hucrem_auth_service.dart';
import '../../config/api_config.dart';

class AuthHttpClient {
  static final AuthHttpClient _instance = AuthHttpClient._();
  factory AuthHttpClient() => _instance;
  AuthHttpClient._();

  final http.Client _inner = http.Client();
  final HucremAuthService _auth = HucremAuthService();

  Map<String, String> _headers({String? token}) => {
    'Authorization': 'Bearer ${token ?? ""}',
    'X-Source-App': ApiConfig.appIdentifier,
    'X-Consent-Version': 'consent_v1',
    'User-Agent': 'HucremAI/1.0 Flutter',
  };

  Future<String> multipartRequest({
    required String url,
    File? file,
    String? fileField,
    Map<String, String> fields = const {},
    Duration timeout = const Duration(seconds: 90),
  }) async {
    final token = await _auth.ensureTokenReady();
    final uri = Uri.parse(url);
    final request = http.MultipartRequest('POST', uri);
    request.headers.addAll(_headers(token: token));
    request.fields.addAll(fields);
    if (file != null && fileField != null) {
      request.files.add(await http.MultipartFile.fromPath(fileField, file.path));
    }
    final streamed = await _inner.send(request).timeout(timeout);
    final response = await http.Response.fromStream(streamed);
    if (response.statusCode == 200) return response.body;
    if (response.statusCode == 401) {
      final newToken = await _auth.refreshAccessToken();
      return _retryMultipart(url: url, token: newToken, file: file, fileField: fileField, fields: fields, timeout: timeout);
    }
    throw HttpException('Error ${response.statusCode}: ${response.body}');
  }

  Future<String> _retryMultipart({
    required String url,
    required String token,
    File? file,
    String? fileField,
    Map<String, String> fields = const {},
    Duration timeout = const Duration(seconds: 90),
  }) async {
    final uri = Uri.parse(url);
    final request = http.MultipartRequest('POST', uri);
    request.headers.addAll(_headers(token: token));
    request.fields.addAll(fields);
    if (file != null && fileField != null) {
      request.files.add(await http.MultipartFile.fromPath(fileField, file.path));
    }
    final streamed = await _inner.send(request).timeout(timeout);
    final response = await http.Response.fromStream(streamed);
    if (response.statusCode == 200) return response.body;
    throw HttpException('Error ${response.statusCode}: ${response.body}');
  }

  Future<List<int>> multipartRequestBytes({
    required String url,
    File? file,
    String? fileField,
    Map<String, String> fields = const {},
    Duration timeout = const Duration(seconds: 90),
  }) async {
    final token = await _auth.ensureTokenReady();
    final uri = Uri.parse(url);
    final request = http.MultipartRequest('POST', uri);
    request.headers.addAll(_headers(token: token));
    request.fields.addAll(fields);
    if (file != null && fileField != null) {
      request.files.add(await http.MultipartFile.fromPath(fileField, file.path));
    }
    final streamed = await _inner.send(request).timeout(timeout);
    final response = await http.Response.fromStream(streamed);
    if (response.statusCode == 200) return response.bodyBytes;
    if (response.statusCode == 401) {
      final newToken = await _auth.refreshAccessToken();
      return _retryMultipartBytes(url: url, token: newToken, file: file, fileField: fileField, fields: fields, timeout: timeout);
    }
    throw HttpException('Error ${response.statusCode}: ${response.body}');
  }

  Future<List<int>> _retryMultipartBytes({
    required String url,
    required String token,
    File? file,
    String? fileField,
    Map<String, String> fields = const {},
    Duration timeout = const Duration(seconds: 90),
  }) async {
    final uri = Uri.parse(url);
    final request = http.MultipartRequest('POST', uri);
    request.headers.addAll(_headers(token: token));
    request.fields.addAll(fields);
    if (file != null && fileField != null) {
      request.files.add(await http.MultipartFile.fromPath(fileField, file.path));
    }
    final streamed = await _inner.send(request).timeout(timeout);
    final response = await http.Response.fromStream(streamed);
    if (response.statusCode == 200) return response.bodyBytes;
    throw HttpException('Error ${response.statusCode}: ${response.body}');
  }

  Future<String> jsonRequest({
    required String url,
    Map<String, dynamic> body = const {},
    Duration timeout = const Duration(seconds: 90),
  }) async {
    final token = await _auth.ensureTokenReady();
    final uri = Uri.parse(url);
    final response = await _inner
        .post(uri, headers: {'Content-Type': 'application/json', ..._headers(token: token)}, body: jsonEncode(body))
        .timeout(timeout);
    if (response.statusCode == 200) return response.body;
    if (response.statusCode == 401) {
      final newToken = await _auth.refreshAccessToken();
      return _retryJson(url: url, token: newToken, body: body, timeout: timeout);
    }
    throw HttpException('Error ${response.statusCode}: ${response.body}');
  }

  Future<String> _retryJson({
    required String url,
    required String token,
    Map<String, dynamic> body = const {},
    Duration timeout = const Duration(seconds: 90),
  }) async {
    final uri = Uri.parse(url);
    final response = await _inner
        .post(uri, headers: {'Content-Type': 'application/json', ..._headers(token: token)}, body: jsonEncode(body))
        .timeout(timeout);
    if (response.statusCode == 200) return response.body;
    throw HttpException('Error ${response.statusCode}: ${response.body}');
  }

  Future<String> multipartFilesRequest({
    required String url,
    required String fileField,
    required List<File> files,
    Map<String, String> fields = const {},
    Duration timeout = const Duration(seconds: 90),
  }) async {
    final token = await _auth.ensureTokenReady();
    final uri = Uri.parse(url);
    final request = http.MultipartRequest('POST', uri);
    request.headers.addAll(_headers(token: token));
    request.fields.addAll(fields);
    for (final f in files) {
      request.files.add(await http.MultipartFile.fromPath(fileField, f.path));
    }
    final streamed = await _inner.send(request).timeout(timeout);
    final response = await http.Response.fromStream(streamed);
    if (response.statusCode == 200) return response.body;
    if (response.statusCode == 401) {
      final newToken = await _auth.refreshAccessToken();
      return _retryMultipartFiles(url: url, token: newToken, fileField: fileField, files: files, fields: fields, timeout: timeout);
    }
    throw HttpException('Error ${response.statusCode}: ${response.body}');
  }

  Future<String> _retryMultipartFiles({
    required String url,
    required String token,
    required String fileField,
    required List<File> files,
    Map<String, String> fields = const {},
    Duration timeout = const Duration(seconds: 90),
  }) async {
    final uri = Uri.parse(url);
    final request = http.MultipartRequest('POST', uri);
    request.headers.addAll(_headers(token: token));
    request.fields.addAll(fields);
    for (final f in files) {
      request.files.add(await http.MultipartFile.fromPath(fileField, f.path));
    }
    final streamed = await _inner.send(request).timeout(timeout);
    final response = await http.Response.fromStream(streamed);
    if (response.statusCode == 200) return response.body;
    throw HttpException('Error ${response.statusCode}: ${response.body}');
  }

  Future<List<int>> multipartFilesRequestBytes({
    required String url,
    required String fileField,
    required List<File> files,
    Map<String, String> fields = const {},
    Duration timeout = const Duration(seconds: 90),
  }) async {
    final token = await _auth.ensureTokenReady();
    final uri = Uri.parse(url);
    final request = http.MultipartRequest('POST', uri);
    request.headers.addAll(_headers(token: token));
    request.fields.addAll(fields);
    for (final f in files) {
      request.files.add(await http.MultipartFile.fromPath(fileField, f.path));
    }
    final streamed = await _inner.send(request).timeout(timeout);
    final response = await http.Response.fromStream(streamed);
    if (response.statusCode == 200) return response.bodyBytes;
    if (response.statusCode == 401) {
      final newToken = await _auth.refreshAccessToken();
      return _retryMultipartFilesBytes(url: url, token: newToken, fileField: fileField, files: files, fields: fields, timeout: timeout);
    }
    throw HttpException('Error ${response.statusCode}: ${response.body}');
  }

  Future<List<int>> _retryMultipartFilesBytes({
    required String url,
    required String token,
    required String fileField,
    required List<File> files,
    Map<String, String> fields = const {},
    Duration timeout = const Duration(seconds: 90),
  }) async {
    final uri = Uri.parse(url);
    final request = http.MultipartRequest('POST', uri);
    request.headers.addAll(_headers(token: token));
    request.fields.addAll(fields);
    for (final f in files) {
      request.files.add(await http.MultipartFile.fromPath(fileField, f.path));
    }
    final streamed = await _inner.send(request).timeout(timeout);
    final response = await http.Response.fromStream(streamed);
    if (response.statusCode == 200) return response.bodyBytes;
    throw HttpException('Error ${response.statusCode}: ${response.body}');
  }

  HucremAuthService get auth => _auth;

  void dispose() => _inner.close();
}