import 'package:flutter/foundation.dart';

/// Central AdMob identifiers and configuration for Voice Studio AI.
/// Defaults are Google's official public test ad IDs.
/// In debug mode (kDebugMode), test IDs are always returned to prevent invalid traffic.
/// In release mode, values can be overridden via --dart-define.
class AdIds {
  AdIds._();

  static const String _testAppId = 'ca-app-pub-3940256099942544~3347511713';
  static const String _testInterstitial = 'ca-app-pub-3940256099942544/1033173712';
  static const String _testRewarded = 'ca-app-pub-3940256099942544/5224354917';
  static const String _testRewardedInterstitial = 'ca-app-pub-3940256099942544/5354046379';
  static const String _testAppOpen = 'ca-app-pub-3940256099942544/9257395921';

  static String get appId {
    if (kDebugMode) return _testAppId;
    return const String.fromEnvironment('ADMOB_APP_ID', defaultValue: _testAppId);
  }

  static String get interstitialId {
    if (kDebugMode) return _testInterstitial;
    return const String.fromEnvironment('ADMOB_INTERSTITIAL_ID', defaultValue: _testInterstitial);
  }

  static String get rewardedId {
    if (kDebugMode) return _testRewarded;
    return const String.fromEnvironment('ADMOB_REWARDED_ID', defaultValue: _testRewarded);
  }

  static String get rewardedInterstitialId {
    if (kDebugMode) return _testRewardedInterstitial;
    return const String.fromEnvironment('ADMOB_REWARDED_INTERSTITIAL_ID', defaultValue: _testRewardedInterstitial);
  }

  static String get appOpenId {
    if (kDebugMode) return _testAppOpen;
    return const String.fromEnvironment('ADMOB_APP_OPEN_ID', defaultValue: _testAppOpen);
  }
}
