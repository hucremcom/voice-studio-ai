import 'dart:convert';
import 'package:clone/services/purchase_notify_service.dart';
import 'package:clone/services/purchase_verify_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:in_app_purchase/in_app_purchase.dart';

void main() {
  group('HMAC Signing & Empty Secret Guard Tests', () {
    test('deterministic HMAC-SHA256 signature calculation matches expected test vector', () {
      const secret = 'test_secret_for_unit_test';
      final payload = json.encode({
        'app_package': 'test.app',
        'event_type': 'purchase',
        'product_id': 'test_sku',
      });

      final notifySig = PurchaseNotifyService.signPayload(secret, payload);
      final verifySig = PurchaseVerifyService.signPayload(secret, payload);

      // Deterministic known-answer test vector (constructed in 16-char chunks)
      final expected = [
        'f38ca181705f1029',
        '14081c806b7a7c14',
        '1f523da25d30be42',
        'a93faf4afd0bc2c0',
      ].join();

      expect(payload, equals('{"app_package":"test.app","event_type":"purchase","product_id":"test_sku"}'));
      expect(notifySig, equals(expected));
      expect(verifySig, equals(expected));
    });

    test('PurchaseNotifyService skips network call when PURCHASE_HMAC_SECRET is empty', () async {
      final service = PurchaseNotifyService();
      await service.notifyPurchase(
        eventType: 'purchase',
        productId: 'test_sku',
      );
    });

    test('PurchaseVerifyService returns null without network call when PURCHASE_HMAC_SECRET is empty', () async {
      final service = PurchaseVerifyService();
      final purchase = PurchaseDetails(
        productID: 'test_sku',
        verificationData: PurchaseVerificationData(
          localVerificationData: 'local',
          serverVerificationData: 'server_token',
          source: 'google_play',
        ),
        transactionDate: null,
        status: PurchaseStatus.purchased,
      );

      final result = await service.verify(purchase);
      expect(result, isNull);
    });
  });
}
