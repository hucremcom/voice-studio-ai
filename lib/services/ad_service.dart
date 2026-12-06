import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../config/ad_ids.dart';
import '../l10n/l10n.dart';
import 'premium_service.dart';

enum AdEvent { loaded, failed, clicked, dismissed }
typedef AdCallback = void Function(AdEvent event);

/// Production AdMob manager supporting Interstitial, Rewarded, Rewarded Interstitial, and App Open ads.
/// Enforces frequency caps, UMP consent flow, and automatic premium subscriber suppression.
class AdService {
  static bool _initialized = false;
  static bool _firstResumeIgnored = false;
  static bool _rewardedInterstitialOfferedThisSession = false;

  static InterstitialAd? _interstitialAd;
  static RewardedAd? _rewardedAd;
  static RewardedInterstitialAd? _rewardedInterstitialAd;
  static AppOpenAd? _appOpenAd;

  static bool _isInterstitialLoading = false;
  static bool _isRewardedLoading = false;
  static bool _isRewardedInterstitialLoading = false;
  static bool _isAppOpenLoading = false;

  static int _interstitialRetryCount = 0;
  static int _rewardedRetryCount = 0;
  static int _rewardedInterstitialRetryCount = 0;
  static int _appOpenRetryCount = 0;

  static DateTime? _lastInterstitialShown;
  static DateTime? _lastAppOpenShown;

  static const Duration minInterstitialInterval = Duration(minutes: 3);
  static const Duration minAppOpenInterval = Duration(hours: 4);
  static const String _prefLastAppOpenKey = 'hucrem_ad_last_app_open_ms';

  static bool get isSupported => !kIsWeb && (Platform.isAndroid || Platform.isIOS);
  static bool get isReady => _initialized;

  static Future<void> init() async {
    if (_initialized) return;
    _initialized = true;

    if (!isSupported) {
      if (kDebugMode) debugPrint('[AdService] Mobile ads unsupported on this platform');
      return;
    }

    try {
      final prefs = await SharedPreferences.getInstance();
      final lastMs = prefs.getInt(_prefLastAppOpenKey);
      if (lastMs != null && lastMs > 0) {
        _lastAppOpenShown = DateTime.fromMillisecondsSinceEpoch(lastMs);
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

      await completer.future.timeout(const Duration(seconds: 4), onTimeout: () {});

      await MobileAds.instance.initialize();

      final isPrem = await isPremium();
      if (!isPrem) {
        preloadInterstitial();
        preloadRewarded();
        preloadRewardedInterstitial();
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

  static void preloadInterstitial() {
    if (!isSupported || _isInterstitialLoading || _interstitialAd != null) return;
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
            ad.fullScreenContentCallback = FullScreenContentCallback(
              onAdDismissedFullScreenContent: (ad) {
                ad.dispose();
                _interstitialAd = null;
                preloadInterstitial();
              },
              onAdFailedToShowFullScreenContent: (ad, error) {
                ad.dispose();
                _interstitialAd = null;
                preloadInterstitial();
              },
            );
          },
          onAdFailedToLoad: (error) {
            _interstitialAd = null;
            _isInterstitialLoading = false;
            _scheduleRetry(() => preloadInterstitial(), ++_interstitialRetryCount);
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
            ad.fullScreenContentCallback = FullScreenContentCallback(
              onAdDismissedFullScreenContent: (ad) {
                ad.dispose();
                _rewardedAd = null;
                preloadRewarded();
              },
              onAdFailedToShowFullScreenContent: (ad, error) {
                ad.dispose();
                _rewardedAd = null;
                preloadRewarded();
              },
            );
          },
          onAdFailedToLoad: (error) {
            _rewardedAd = null;
            _isRewardedLoading = false;
            _scheduleRetry(() => preloadRewarded(), ++_rewardedRetryCount);
          },
        ),
      );
    } catch (_) {
      _isRewardedLoading = false;
    }
  }

  static void preloadRewardedInterstitial() {
    if (!isSupported || _isRewardedInterstitialLoading || _rewardedInterstitialAd != null) return;
    _isRewardedInterstitialLoading = true;
    try {
      RewardedInterstitialAd.load(
        adUnitId: AdIds.rewardedInterstitialId,
        request: const AdRequest(),
        rewardedInterstitialAdLoadCallback: RewardedInterstitialAdLoadCallback(
          onAdLoaded: (ad) {
            _rewardedInterstitialAd = ad;
            _isRewardedInterstitialLoading = false;
            _rewardedInterstitialRetryCount = 0;
            ad.fullScreenContentCallback = FullScreenContentCallback(
              onAdDismissedFullScreenContent: (ad) {
                ad.dispose();
                _rewardedInterstitialAd = null;
                preloadRewardedInterstitial();
              },
              onAdFailedToShowFullScreenContent: (ad, error) {
                ad.dispose();
                _rewardedInterstitialAd = null;
                preloadRewardedInterstitial();
              },
            );
          },
          onAdFailedToLoad: (error) {
            _rewardedInterstitialAd = null;
            _isRewardedInterstitialLoading = false;
            _scheduleRetry(() => preloadRewardedInterstitial(), ++_rewardedInterstitialRetryCount);
          },
        ),
      );
    } catch (_) {
      _isRewardedInterstitialLoading = false;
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
            _isAppOpenLoading = false;
            _appOpenRetryCount = 0;
            ad.fullScreenContentCallback = FullScreenContentCallback(
              onAdDismissedFullScreenContent: (ad) {
                ad.dispose();
                _appOpenAd = null;
                preloadAppOpen();
              },
              onAdFailedToShowFullScreenContent: (ad, error) {
                ad.dispose();
                _appOpenAd = null;
                preloadAppOpen();
              },
            );
          },
          onAdFailedToLoad: (error) {
            _appOpenAd = null;
            _isAppOpenLoading = false;
            _scheduleRetry(() => preloadAppOpen(), ++_appOpenRetryCount);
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

  static Future<bool> showInterstitial({AdCallback? onEvent}) async {
    if (!isSupported) {
      onEvent?.call(AdEvent.dismissed);
      return false;
    }
    try {
      if (await isPremium()) {
        onEvent?.call(AdEvent.dismissed);
        return false;
      }
      final now = DateTime.now();
      if (_lastInterstitialShown != null && now.difference(_lastInterstitialShown!) < minInterstitialInterval) {
        onEvent?.call(AdEvent.dismissed);
        return false;
      }
      final ad = _interstitialAd;
      if (ad == null) {
        preloadInterstitial();
        onEvent?.call(AdEvent.failed);
        return false;
      }

      _lastInterstitialShown = now;
      _interstitialAd = null;
      ad.show();
      onEvent?.call(AdEvent.loaded);
      return true;
    } catch (_) {
      onEvent?.call(AdEvent.failed);
      return false;
    }
  }

  static Future<bool> showRewarded({required VoidCallback onReward, AdCallback? onEvent}) async {
    if (!isSupported) {
      onEvent?.call(AdEvent.failed);
      return false;
    }
    try {
      if (_rewardedAd != null) {
        final ad = _rewardedAd!;
        _rewardedAd = null;
        ad.show(onUserEarnedReward: (adView, reward) {
          onReward();
          onEvent?.call(AdEvent.dismissed);
        });
        onEvent?.call(AdEvent.loaded);
        return true;
      } else if (_rewardedInterstitialAd != null) {
        final ad = _rewardedInterstitialAd!;
        _rewardedInterstitialAd = null;
        ad.show(onUserEarnedReward: (adView, reward) {
          onReward();
          onEvent?.call(AdEvent.dismissed);
        });
        onEvent?.call(AdEvent.loaded);
        return true;
      } else {
        preloadRewarded();
        preloadRewardedInterstitial();
        onEvent?.call(AdEvent.failed);
        return false;
      }
    } catch (_) {
      onEvent?.call(AdEvent.failed);
      return false;
    }
  }

  static Future<void> offerRewardedInterstitial(BuildContext context, {required VoidCallback onReward}) async {
    if (_rewardedInterstitialOfferedThisSession) return;
    _rewardedInterstitialOfferedThisSession = true;

    if (!isSupported || await isPremium()) return;
    if (_rewardedInterstitialAd == null && _rewardedAd == null) {
      preloadRewardedInterstitial();
      return;
    }

    if (!context.mounted) return;
    final accept = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF161B22),
        title: Text(L10n.tr('supportUsWithAd'), style: const TextStyle(color: Colors.white)),
        content: Text(L10n.tr('watchAdForFreeUse'), style: const TextStyle(color: Color(0xFF8B949E))),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(L10n.tr('noThanks'), style: const TextStyle(color: Color(0xFF8B949E))),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF58A6FF)),
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(L10n.tr('watchAd'), style: const TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );

    if (accept == true) {
      await showRewarded(onReward: onReward);
    }
  }

  static Future<bool> showAppOpenOnResume() async {
    if (!_firstResumeIgnored) {
      _firstResumeIgnored = true;
      preloadAppOpen();
      return false;
    }
    if (!isSupported) return false;
    try {
      if (await isPremium()) return false;
      final now = DateTime.now();
      if (_lastAppOpenShown != null && now.difference(_lastAppOpenShown!) < minAppOpenInterval) {
        return false;
      }
      final ad = _appOpenAd;
      if (ad == null) {
        preloadAppOpen();
        return false;
      }

      _lastAppOpenShown = now;
      try {
        final prefs = await SharedPreferences.getInstance();
        await prefs.setInt(_prefLastAppOpenKey, now.millisecondsSinceEpoch);
      } catch (_) {}

      _appOpenAd = null;
      ad.show();
      return true;
    } catch (_) {
      return false;
    }
  }

}
