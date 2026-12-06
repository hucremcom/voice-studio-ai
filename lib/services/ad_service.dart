import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../config/ad_ids.dart';
import 'ad_policy_guard.dart';
import 'premium_service.dart';

enum AdEvent { loaded, failed, clicked, dismissed }

typedef AdCallback = void Function(AdEvent event);

/// Production AdMob manager supporting Interstitial (natural-break only),
/// opt-in Rewarded, and warm-resume (>=4h away) App Open ads.
///
/// Enforces navigation-safe frequency caps via [AdPolicyGuard], UMP consent
/// flow, and automatic premium subscriber suppression.
class AdService {
  static bool _initialized = false;
  static AdPolicyGuard _guard = AdPolicyGuard();
  static int _interstitialShowRequests = 0;

  static InterstitialAd? _interstitialAd;
  static RewardedAd? _rewardedAd;
  static AppOpenAd? _appOpenAd;
  static DateTime? _appOpenLoadedAt;

  static bool _isInterstitialLoading = false;
  static bool _isRewardedLoading = false;
  static bool _isAppOpenLoading = false;

  static int _interstitialRetryCount = 0;
  static int _rewardedRetryCount = 0;
  static int _appOpenRetryCount = 0;

  static const Duration minInterstitialInterval =
      AdPolicyGuard.minInterstitialInterval;
  static const Duration minAppOpenInterval = AdPolicyGuard.minAppOpenInterval;
  static const Duration minAppOpenAwayDuration =
      AdPolicyGuard.minAppOpenAwayDuration;
  static const String _prefLastAppOpenKey = 'hucrem_ad_last_app_open_ms';

  static bool get isSupported =>
      !kIsWeb && (Platform.isAndroid || Platform.isIOS);
  static bool get isReady => _initialized;

  @visibleForTesting
  static AdPolicyGuard get policyGuard => _guard;

  @visibleForTesting
  static int get interstitialShowRequestsForTesting =>
      _interstitialShowRequests;

  @visibleForTesting
  static void resetForTesting({DateTime Function()? clock}) {
    _initialized = false;
    _guard = AdPolicyGuard(clock: clock);
    _interstitialShowRequests = 0;
    _interstitialAd = null;
    _rewardedAd = null;
    _appOpenAd = null;
    _appOpenLoadedAt = null;
    _isInterstitialLoading = false;
    _isRewardedLoading = false;
    _isAppOpenLoading = false;
    _interstitialRetryCount = 0;
    _rewardedRetryCount = 0;
    _appOpenRetryCount = 0;
  }

  static Future<void> init() async {
    if (_initialized) return;
    _initialized = true;

    if (!isSupported) {
      if (kDebugMode) {
        debugPrint('[AdService] Mobile ads unsupported on this platform');
      }
      return;
    }

    try {
      final prefs = await SharedPreferences.getInstance();
      final lastMs = prefs.getInt(_prefLastAppOpenKey);
      if (lastMs != null && lastMs > 0) {
        _guard.restoreLastAppOpen(
          DateTime.fromMillisecondsSinceEpoch(lastMs),
        );
      }
    } catch (_) {}

    try {
      final completer = Completer<void>();
      final params = ConsentRequestParameters();
      ConsentInformation.instance.requestConsentInfoUpdate(
        params,
        () async {
          try {
            if (await ConsentInformation.instance.isConsentFormAvailable()) {
              ConsentForm.loadAndShowConsentFormIfRequired((formError) {
                if (!completer.isCompleted) completer.complete();
              });
            } else {
              if (!completer.isCompleted) completer.complete();
            }
          } catch (_) {
            if (!completer.isCompleted) completer.complete();
          }
        },
        (FormError error) {
          if (!completer.isCompleted) completer.complete();
        },
      );

      await completer.future
          .timeout(const Duration(seconds: 4), onTimeout: () {});

      await MobileAds.instance.initialize();

      final isPrem = await isPremium();
      if (!isPrem) {
        preloadInterstitial();
        preloadRewarded();
        preloadAppOpen();
      }
    } catch (e) {
      if (kDebugMode) debugPrint('[AdService] Init exception: $e');
    }
  }

  static Future<bool> isPremium() async {
    try {
      return await PremiumService.isPremium();
    } catch (_) {
      return false;
    }
  }

  /// Must be called after a task completes and its result has been rendered on
  /// screen (never while a loading spinner is blocking the UI).
  static void recordTaskCompleted() {
    _guard.recordTaskCompleted();
  }

  /// Must be called when the app enters the background (`paused` / `hidden`).
  static void onAppBackgrounded() {
    _guard.onAppBackgrounded();
  }

  static void preloadInterstitial() {
    if (!isSupported || _isInterstitialLoading || _interstitialAd != null) {
      return;
    }
    _isInterstitialLoading = true;
    try {
      InterstitialAd.load(
        adUnitId: AdIds.interstitialId,
        request: const AdRequest(),
        adLoadCallback: InterstitialAdLoadCallback(
          onAdLoaded: (ad) {
            _interstitialAd = ad;
            _isInterstitialLoading = false;
            _interstitialRetryCount = 0;
          },
          onAdFailedToLoad: (error) {
            _interstitialAd = null;
            _isInterstitialLoading = false;
            _scheduleRetry(preloadInterstitial, ++_interstitialRetryCount);
          },
        ),
      );
    } catch (_) {
      _isInterstitialLoading = false;
    }
  }

  static void preloadRewarded() {
    if (!isSupported || _isRewardedLoading || _rewardedAd != null) return;
    _isRewardedLoading = true;
    try {
      RewardedAd.load(
        adUnitId: AdIds.rewardedId,
        request: const AdRequest(),
        rewardedAdLoadCallback: RewardedAdLoadCallback(
          onAdLoaded: (ad) {
            _rewardedAd = ad;
            _isRewardedLoading = false;
            _rewardedRetryCount = 0;
          },
          onAdFailedToLoad: (error) {
            _rewardedAd = null;
            _isRewardedLoading = false;
            _scheduleRetry(preloadRewarded, ++_rewardedRetryCount);
          },
        ),
      );
    } catch (_) {
      _isRewardedLoading = false;
    }
  }

  static void preloadAppOpen() {
    if (!isSupported || _isAppOpenLoading || _appOpenAd != null) return;
    _isAppOpenLoading = true;
    try {
      AppOpenAd.load(
        adUnitId: AdIds.appOpenId,
        request: const AdRequest(),
        adLoadCallback: AppOpenAdLoadCallback(
          onAdLoaded: (ad) {
            _appOpenAd = ad;
            _appOpenLoadedAt = DateTime.now();
            _isAppOpenLoading = false;
            _appOpenRetryCount = 0;
          },
          onAdFailedToLoad: (error) {
            _appOpenAd = null;
            _appOpenLoadedAt = null;
            _isAppOpenLoading = false;
            _scheduleRetry(preloadAppOpen, ++_appOpenRetryCount);
          },
        ),
      );
    } catch (_) {
      _isAppOpenLoading = false;
    }
  }

  static void _scheduleRetry(VoidCallback callback, int retryCount) {
    if (retryCount > 4) return;
    final delaySeconds = 2 * (1 << (retryCount - 1));
    Timer(Duration(seconds: delaySeconds), callback);
  }

  /// Shows an interstitial strictly at a natural break (after a completed task
  /// result has been shown and the user tapped a clearly separate action).
  static Future<bool> showInterstitialAtNaturalBreak({
    AdCallback? onEvent,
  }) async {
    _interstitialShowRequests++;
    if (!isSupported) {
      _guard.markNaturalBreakConsumed();
      onEvent?.call(AdEvent.dismissed);
      return false;
    }
    try {
      final prem = await isPremium();
      if (!_guard.canShowInterstitial(isPremium: prem, isNaturalBreak: true)) {
        _guard.markNaturalBreakConsumed();
        onEvent?.call(AdEvent.dismissed);
        return false;
      }

      final ad = _interstitialAd;
      if (ad == null) {
        _guard.markNaturalBreakConsumed();
        preloadInterstitial();
        onEvent?.call(AdEvent.failed);
        return false;
      }

      _interstitialAd = null;
      _guard.onInterstitialShown();

      final completer = Completer<bool>();
      ad.fullScreenContentCallback = FullScreenContentCallback(
        onAdDismissedFullScreenContent: (ad) {
          ad.dispose();
          _guard.onFullScreenAdDismissed();
          preloadInterstitial();
          onEvent?.call(AdEvent.dismissed);
          if (!completer.isCompleted) completer.complete(true);
        },
        onAdFailedToShowFullScreenContent: (ad, error) {
          ad.dispose();
          _guard.onFullScreenAdFailedToShow();
          _scheduleRetry(preloadInterstitial, ++_interstitialRetryCount);
          onEvent?.call(AdEvent.failed);
          if (!completer.isCompleted) completer.complete(false);
        },
      );

      ad.show();
      onEvent?.call(AdEvent.loaded);
      return await completer.future.timeout(
        const Duration(seconds: 60),
        onTimeout: () {
          _guard.onFullScreenAdDismissed();
          return true;
        },
      );
    } catch (_) {
      _guard.onFullScreenAdFailedToShow();
      onEvent?.call(AdEvent.failed);
      return false;
    }
  }

  /// Backward-compatible alias enforcing the same natural-break policy guard.
  static Future<bool> showInterstitial({AdCallback? onEvent}) {
    return showInterstitialAtNaturalBreak(onEvent: onEvent);
  }

  /// Strictly opt-in rewarded ad triggered only when the user explicitly chooses
  /// to watch an ad for an extra use.
  static Future<bool> showRewarded({
    required VoidCallback onReward,
    AdCallback? onEvent,
  }) async {
    if (!isSupported || !_guard.canShowRewarded()) {
      onEvent?.call(AdEvent.failed);
      return false;
    }
    try {
      final ad = _rewardedAd;
      if (ad == null) {
        preloadRewarded();
        onEvent?.call(AdEvent.failed);
        return false;
      }

      _rewardedAd = null;
      _guard.onRewardedShown();

      ad.fullScreenContentCallback = FullScreenContentCallback(
        onAdDismissedFullScreenContent: (ad) {
          ad.dispose();
          _guard.onFullScreenAdDismissed();
          preloadRewarded();
          onEvent?.call(AdEvent.dismissed);
        },
        onAdFailedToShowFullScreenContent: (ad, error) {
          ad.dispose();
          _guard.onFullScreenAdFailedToShow();
          _scheduleRetry(preloadRewarded, ++_rewardedRetryCount);
          onEvent?.call(AdEvent.failed);
        },
      );

      ad.show(
        onUserEarnedReward: (adView, reward) {
          onReward();
        },
      );
      onEvent?.call(AdEvent.loaded);
      return true;
    } catch (_) {
      _guard.onFullScreenAdFailedToShow();
      onEvent?.call(AdEvent.failed);
      return false;
    }
  }

  /// Shows an App Open ad only on a warm resume after the user has been away
  /// for at least 4 hours (never on cold start, never after short switches,
  /// share-sheet returns, or closing another full-screen ad).
  static Future<bool> showAppOpenOnResume() async {
    if (!isSupported) {
      _guard.evaluateAppOpenOnResume(isPremium: true);
      return false;
    }
    try {
      final prem = await isPremium();
      final loadedAt = _appOpenLoadedAt;
      final allowed = _guard.evaluateAppOpenOnResume(
        isPremium: prem,
        adLoadedAt: loadedAt,
      );

      if (!allowed) {
        // Dispose stale cached app-open ads (>=4h old) and refresh silently.
        if (_appOpenAd != null &&
            loadedAt != null &&
            DateTime.now().difference(loadedAt) >=
                AdPolicyGuard.appOpenMaxCacheAge) {
          _appOpenAd!.dispose();
          _appOpenAd = null;
          _appOpenLoadedAt = null;
          if (!prem) preloadAppOpen();
        }
        return false;
      }

      final ad = _appOpenAd;
      if (ad == null) {
        preloadAppOpen();
        return false;
      }

      _appOpenAd = null;
      _appOpenLoadedAt = null;
      _guard.onAppOpenShown();

      try {
        final prefs = await SharedPreferences.getInstance();
        await prefs.setInt(
          _prefLastAppOpenKey,
          (_guard.lastAppOpenShown ?? DateTime.now()).millisecondsSinceEpoch,
        );
      } catch (_) {}

      ad.fullScreenContentCallback = FullScreenContentCallback(
        onAdDismissedFullScreenContent: (ad) {
          ad.dispose();
          _guard.onFullScreenAdDismissed();
          preloadAppOpen();
        },
        onAdFailedToShowFullScreenContent: (ad, error) {
          ad.dispose();
          _guard.onFullScreenAdFailedToShow();
          _scheduleRetry(preloadAppOpen, ++_appOpenRetryCount);
        },
      );

      ad.show();
      return true;
    } catch (_) {
      _guard.onFullScreenAdFailedToShow();
      return false;
    }
  }
}
