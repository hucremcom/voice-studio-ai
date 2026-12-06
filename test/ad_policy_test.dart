import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:clone/config/ad_ids.dart';
import 'package:clone/services/ad_service.dart';
import 'package:clone/services/premium_service.dart';
import 'package:clone/models/subscription_tier.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('Template App [clone] Ad Policy & Frequency Tests', () {
    setUp(() {
      SharedPreferences.setMockInitialValues({});
    });

    test('AdIds defaults return official Google test IDs in debug mode', () {
      expect(AdIds.appId, 'ca-app-pub-3940256099942544~3347511713');
      expect(AdIds.interstitialId, 'ca-app-pub-3940256099942544/1033173712');
      expect(AdIds.rewardedId, 'ca-app-pub-3940256099942544/5224354917');
      expect(AdIds.rewardedInterstitialId, 'ca-app-pub-3940256099942544/5354046379');
      expect(AdIds.appOpenId, 'ca-app-pub-3940256099942544/9257395921');
    });

    test('Premium subscribers bypass full-screen ads', () async {
      await PremiumService.setTier(SubscriptionTier.premium);
      final isPrem = await AdService.isPremium();
      expect(isPrem, isTrue);

      final shown = await AdService.showInterstitial();
      expect(shown, isFalse);

      final appOpenShown = await AdService.showAppOpenOnResume();
      expect(appOpenShown, isFalse);
    });

    test('Rewarded video adds free use to limit mechanism', () async {
      await PremiumService.setTier(SubscriptionTier.free);
      final initialRemaining = await PremiumService.getRemainingUses();

      await PremiumService.addRewardUse();
      final updatedRemaining = await PremiumService.getRemainingUses();

      expect(updatedRemaining, initialRemaining + 1);
    });

    test('App open ad never triggers on first launch / cold start', () async {
      await PremiumService.setTier(SubscriptionTier.free);
      final firstResult = await AdService.showAppOpenOnResume();
      expect(firstResult, isFalse);
    });
  });
}
