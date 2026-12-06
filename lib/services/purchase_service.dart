import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:in_app_purchase/in_app_purchase.dart';
import '../models/subscription_tier.dart';
import 'premium_service.dart';
import 'purchase_notify_service.dart';
import 'purchase_verify_service.dart';

class PurchaseService {
  static final PurchaseService _instance = PurchaseService._();
  factory PurchaseService() => _instance;
  PurchaseService._();

  bool _initialized = false;
  bool _loading = false;
  List<ProductDetails> _products = [];
  StreamSubscription<List<PurchaseDetails>>? _subscription;
  String _appName = 'app';
  void Function(bool success, String message)? onPurchaseResult;

  final _notifyService = PurchaseNotifyService();
  final _verifyService = PurchaseVerifyService();

  bool get loading => _loading;
  List<ProductDetails> get products => _products;

  String get monthlyId => '${_appName}_pro_monthly';
  String get yearlyId => '${_appName}_pro_yearly';

  Set<String> get productIds => {monthlyId, yearlyId};

  void init(String appName) {
    var clean = appName.toLowerCase().replaceAll('hucrem', '').replaceAll(RegExp(r'[^a-z0-9]'), '');
    if (clean.isEmpty) clean = 'app';
    _appName = clean;

    if (_initialized) return;
    _initialized = true;

    final purchaseUpdated = InAppPurchase.instance.purchaseStream;
    _subscription = purchaseUpdated.listen(
      _onPurchases,
      onDone: () => _subscription?.cancel(),
      onError: (err) {
        if (kDebugMode) debugPrint('[PurchaseService] Stream error: $err');
      },
    );

    loadProducts();
  }

  Future<void> loadProducts() async {
    _loading = true;
    try {
      final available = await InAppPurchase.instance.isAvailable();
      if (!available) {
        _loading = false;
        return;
      }
      final response = await InAppPurchase.instance.queryProductDetails(productIds);
      _products = response.productDetails;
    } catch (e) {
      if (kDebugMode) debugPrint('[PurchaseService] Error loading products: $e');
    } finally {
      _loading = false;
    }
  }

  ProductDetails? productFor(String id) {
    try {
      return _products.firstWhere((p) => p.id == id);
    } catch (_) {
      return null;
    }
  }

  Future<bool> buy(String productId) async {
    final available = await InAppPurchase.instance.isAvailable();
    if (!available) return false;

    ProductDetails? product = productFor(productId);
    if (product == null && _products.isNotEmpty) {
      product = _products.firstWhere((p) => p.id == productId, orElse: () => _products.first);
    }
    if (product == null) {
      return false;
    }

    final param = PurchaseParam(productDetails: product);
    return await InAppPurchase.instance.buyNonConsumable(purchaseParam: param);
  }

  Future<void> restore() async {
    final available = await InAppPurchase.instance.isAvailable();
    if (!available) return;
    await InAppPurchase.instance.restorePurchases();
  }

  Future<void> _onPurchases(List<PurchaseDetails> purchases) async {
    for (final purchase in purchases) {
      if (purchase.status == PurchaseStatus.purchased ||
          purchase.status == PurchaseStatus.restored) {
        
        bool? isValid;
        try {
          isValid = await _verifyService.verify(purchase);
        } catch (_) {
          isValid = null;
        }

        // Spec rule: premium must be granted only after the existing purchase flow succeeds
        // AND (if the spec's verify step is reachable) the server verify result is not an explicit 'invalid';
        // network errors during verification must not lock out a legitimately purchased user (grant provisionally, re-verify later).
        if (isValid != false) {
          await PremiumService.setTier(SubscriptionTier.premium);
          final product = productFor(purchase.productID);
          await _notifyService.notifyPurchase(
            eventType: purchase.status == PurchaseStatus.restored ? 'restore' : 'purchase',
            productId: purchase.productID,
            price: product?.price,
            priceAmount: product?.rawPrice,
            priceCurrency: product?.currencyCode,
          );
          if (purchase.pendingCompletePurchase) {
            await InAppPurchase.instance.completePurchase(purchase);
          }
          onPurchaseResult?.call(true, 'Success');
        } else {
          await PremiumService.setTier(SubscriptionTier.free);
          if (purchase.pendingCompletePurchase) {
            await InAppPurchase.instance.completePurchase(purchase);
          }
          onPurchaseResult?.call(false, 'Verification failed');
        }
      } else if (purchase.status == PurchaseStatus.error) {
        if (purchase.pendingCompletePurchase) {
          await InAppPurchase.instance.completePurchase(purchase);
        }
        onPurchaseResult?.call(false, purchase.error?.message ?? 'Purchase error');
      }
    }
  }

  void dispose() {
    _subscription?.cancel();
    _initialized = false;
  }
}
