import 'dart:convert';
import 'dart:io';
import 'package:crypto/crypto.dart';
import 'package:device_info_plus/device_info_plus.dart';
import 'package:http/http.dart' as http;
import 'package:package_info_plus/package_info_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';

class PurchaseNotifyService {
  static const String _baseUrl = 'https://hucrem.com/app/money';
  static const String _appPackage = 'com.hucrem.clone';
  static const String _hmacSecret = String.fromEnvironment(
    'PURCHASE_HMAC_SECRET',
    defaultValue: '',
  );

  static const _kDeviceIdKey = 'purchase_notify_device_id';

  Future<String> _deviceId() async {
    final prefs = await SharedPreferences.getInstance();
    var id = prefs.getString(_kDeviceIdKey);
    if (id == null) {
      id = DateTime.now().microsecondsSinceEpoch.toRadixString(36);
      await prefs.setString(_kDeviceIdKey, id);
    }
    return id;
  }

  Future<Map<String, String>> _deviceMeta() async {
    final platform = Platform.operatingSystem;
    var device = 'unknown';
    var os = Platform.operatingSystemVersion;
    try {
      final deviceInfo = DeviceInfoPlugin();
      if (Platform.isAndroid) {
        final info = await deviceInfo.androidInfo;
        device = '${info.manufacturer} ${info.model}';
        os = 'Android ${info.version.release} (SDK ${info.version.sdkInt})';
      } else if (Platform.isIOS) {
        final info = await deviceInfo.iosInfo;
        device = info.utsname.machine;
        os = '${info.systemName} ${info.systemVersion}';
      }
    } catch (_) {}
    return {
      'platform': platform,
      'device': device,
      'os': os,
      'language': Platform.localeName,
    };
  }

  static String signPayload(String secret, String body) {
    return Hmac(sha256, utf8.encode(secret)).convert(utf8.encode(body)).toString();
  }

  Future<void> notifyPurchase({
    required String eventType,
    required String productId,
    String? basePlanId,
    String? price,
    double? priceAmount,
    String? priceCurrency,
  }) async {
    if (_hmacSecret.isEmpty) return;
    try {
      final deviceId = await _deviceId();
      final packageInfo = await PackageInfo.fromPlatform();
      final meta = await _deviceMeta();
      final body = json.encode({
        'app_package': _appPackage,
        'event_type': eventType,
        'product_id': productId,
        'base_plan_id': basePlanId,
        'price': price ?? 'unknown',
        'price_amount': priceAmount,
        'price_currency': priceCurrency,
        'app_version': '${packageInfo.version}+${packageInfo.buildNumber}',
        'device_id': deviceId,
        'platform': meta['platform'],
        'device_model': meta['device'],
        'os_version': meta['os'],
        'language': meta['language'],
      });
      final signature = signPayload(_hmacSecret, body);

      await http.post(
        Uri.parse('$_baseUrl/notify.php'),
        headers: {'Content-Type': 'application/json', 'X-Signature': signature},
        body: body,
      ).timeout(const Duration(seconds: 8));
    } catch (_) {}
  }
}
