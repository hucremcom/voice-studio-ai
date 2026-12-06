import 'dart:convert';
import 'dart:math';
import 'package:http/http.dart' as http;
import 'secure_storage_service.dart';
import '../../config/api_config.dart';

class HucremAuthService {
  static final HucremAuthService _instance = HucremAuthService._();
  factory HucremAuthService() => _instance;
  HucremAuthService._();

  final SecureStorageService _storage = SecureStorageService();
  String? _accessToken;
  bool _bootstrapped = false;

  bool get isAuthenticated => _accessToken != null && _accessToken!.isNotEmpty;
  String? get currentToken => _accessToken;

  String get _tokenUrl => '${ApiConfig.authBaseUrl}token.php';

  Future<String> ensureTokenReady() async {
    if (_accessToken != null && _accessToken!.isNotEmpty) return _accessToken!;
    if (_bootstrapped) {
      try {
        final stored = await _storage.getAccessToken();
        if (stored != null && stored.isNotEmpty) {
          _accessToken = stored;
          return stored;
        }
      } catch (_) {}
    }
    try {
      return await _bootstrap();
    } catch (_) {
      return '';
    }
  }

  Future<String> _bootstrap() async {
    _bootstrapped = true;
    try {
      final refreshToken = await _storage.getRefreshToken();
      if (refreshToken != null && refreshToken.isNotEmpty) {
        try {
          return await _refresh(refreshToken);
        } catch (_) {}
      }
    } catch (_) {}
    return _generate();
  }

  Future<String> _generate() async {
    try {
      final deviceId = await _ensureDeviceId();
      final response = await http
          .post(
            Uri.parse(_tokenUrl),
            body: {'user_id': deviceId, 'app_name': ApiConfig.appIdentifier},
          )
          .timeout(const Duration(seconds: 15));
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body) as Map<String, dynamic>;
        if (data['ok'] == true && data['access_token'] != null) {
          final access = data['access_token'] as String;
          final refresh = data['refresh_token'] as String?;
          _accessToken = access;
          await _storage.saveAccessToken(access);
          if (refresh != null && refresh.isNotEmpty) {
            await _storage.saveRefreshToken(refresh);
          }
          return access;
        }
      }
    } catch (_) {}
    return '';
  }

  Future<String> _refresh(String refreshToken) async {
    try {
      final response = await http
          .post(
            Uri.parse(_tokenUrl),
            body: {'refresh_token': refreshToken, 'app_name': ApiConfig.appIdentifier},
          )
          .timeout(const Duration(seconds: 15));
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body) as Map<String, dynamic>;
        if (data['access_token'] != null) {
          final access = data['access_token'] as String;
          final newRefresh = data['refresh_token'] as String?;
          _accessToken = access;
          await _storage.saveAccessToken(access);
          if (newRefresh != null && newRefresh.isNotEmpty) {
            await _storage.saveRefreshToken(newRefresh);
          }
          return access;
        }
      }
      await _storage.clearTokens();
    } catch (_) {}
    return _generate();
  }

  Future<String> refreshAccessToken() async {
    try {
      final refreshToken = await _storage.getRefreshToken();
      if (refreshToken != null && refreshToken.isNotEmpty) {
        try {
          return await _refresh(refreshToken);
        } catch (_) {}
      }
    } catch (_) {}
    return _generate();
  }

  Future<String> _ensureDeviceId() async {
    try {
      final existing = await _storage.getDeviceId();
      if (existing != null && existing.isNotEmpty) return existing;
    } catch (_) {}
    const chars = 'abcdef0123456789';
    final rng = Random();
    final id = List.generate(32, (_) => chars[rng.nextInt(chars.length)]).join();
    try {
      await _storage.saveDeviceId(id);
    } catch (_) {}
    return id;
  }

  Future<void> clearSession() async {
    _accessToken = null;
    _bootstrapped = false;
    try {
      await _storage.clearTokens();
    } catch (_) {}
  }
}
