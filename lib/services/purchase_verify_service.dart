import 'dart:convert';
import 'package:crypto/crypto.dart';
import 'package:http/http.dart' as http;
import 'package:in_app_purchase/in_app_purchase.dart';
import 'package:shared_preferences/shared_preferences.dart';

class PurchaseVerifyService {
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

  static String signPayload(String secret, String body) {
    return Hmac(sha256, utf8.encode(secret)).convert(utf8.encode(body)).toString();
  }

  Future<bool?> verify(PurchaseDetails purchase, {String? productId, String? basePlanId}) async {
    if (_hmacSecret.isEmpty) return null;
    final token = purchase.verificationData.serverVerificationData;
    if (token.isEmpty) return null;

    try {
      final deviceId = await _deviceId();
      const isSubscription = true;
      final body = json.encode({
        'app_package': _appPackage,
        'purchase_token': token,
        'product_id': productId ?? purchase.productID,
        'base_plan_id': basePlanId,
        'is_subscription': isSubscription,
        'device_id': deviceId,
      });
      final signature = signPayload(_hmacSecret, body);

      final response = await http.post(
        Uri.parse('$_baseUrl/verify_android.php'),
        headers: {'Content-Type': 'application/json', 'X-Signature': signature},
        body: body,
      ).timeout(const Duration(seconds: 12));

      if (response.statusCode != 200) return null;
      final result = json.decode(response.body) as Map<String, dynamic>;
      if (result['status'] != 'ok') return false;
      return result['valid'] == true;
    } catch (_) {
      return null;
    }
  }
}
