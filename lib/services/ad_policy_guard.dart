/// Pure, platform-independent AdMob navigation & frequency-cap policy guard.
///
/// Enforces:
/// - No interstitial or app-open ad on cold start / app launch.
/// - No interstitial on back-press, exit, tab switch, or route navigation.
/// - Interstitials only at explicit natural breaks after a completed task
///   result has been shown to the user.
/// - Never on the first session before the user has completed a task.
/// - At most one interstitial per [minInterstitialInterval] (4 minutes).
/// - Never two interstitials in a row (requires at least
///   [minCompletedTasksBetweenInterstitials] completed tasks between shows).
/// - Never back-to-back full-screen ads across formats (e.g. App Open after
///   dismissing an Interstitial or Rewarded ad).
/// - App-open ads only after being backgrounded/away for at least
///   [minAppOpenAwayDuration] (4 hours), at most once per
///   [minAppOpenInterval] (4 hours), and never when the cached ad is stale.
/// - Rewarded ads are strictly opt-in (only guarded against overlapping
///   full-screen ads).
class AdPolicyGuard {
  static const Duration minInterstitialInterval = Duration(minutes: 4);
  static const Duration minAppOpenAwayDuration = Duration(hours: 4);
  static const Duration minAppOpenInterval = Duration(hours: 4);
  static const Duration appOpenMaxCacheAge = Duration(hours: 4);
  static const int minCompletedTasksBetweenInterstitials = 2;

  final DateTime Function() _now;

  int _completedTasksInSession = 0;
  bool _hasUnconsumedCompletedTask = false;
  bool _hasShownInterstitialInSession = false;
  int _tasksCompletedSinceLastInterstitial = 0;

  DateTime? _lastInterstitialShown;
  DateTime? _lastAppOpenShown;
  DateTime? _lastFullScreenAdShown;
  DateTime? _backgroundedAt;
  bool _isShowingFullScreenAd = false;

  AdPolicyGuard({DateTime Function()? clock}) : _now = clock ?? DateTime.now;

  int get completedTasksInSession => _completedTasksInSession;
  bool get hasUnconsumedCompletedTask => _hasUnconsumedCompletedTask;
  int get tasksCompletedSinceLastInterstitial =>
      _tasksCompletedSinceLastInterstitial;
  DateTime? get lastInterstitialShown => _lastInterstitialShown;
  DateTime? get lastAppOpenShown => _lastAppOpenShown;
  DateTime? get backgroundedAt => _backgroundedAt;
  bool get isShowingFullScreenAd => _isShowingFullScreenAd;

  void restoreLastAppOpen(DateTime? lastShown) {
    _lastAppOpenShown = lastShown;
  }

  /// Call only after a user task has completed AND its result is visible on
  /// screen with no blocking loading state.
  void recordTaskCompleted() {
    _completedTasksInSession++;
    _hasUnconsumedCompletedTask = true;
    _tasksCompletedSinceLastInterstitial++;
  }

  /// Returns whether an interstitial may be shown right now.
  bool canShowInterstitial({
    required bool isPremium,
    required bool isNaturalBreak,
  }) {
    if (isPremium) return false;
    if (!isNaturalBreak) return false;
    if (_isShowingFullScreenAd) return false;

    // Never on first session (or any session) before a task has completed
    // and its result was shown.
    if (_completedTasksInSession < 1 || !_hasUnconsumedCompletedTask) {
      return false;
    }

    // Never two interstitials in a row: after showing one, require at least
    // 2 newly completed tasks (skipping at least one natural break).
    if (_hasShownInterstitialInSession &&
        _tasksCompletedSinceLastInterstitial <
            minCompletedTasksBetweenInterstitials) {
      return false;
    }

    final now = _now();
    if (_lastInterstitialShown != null &&
        now.difference(_lastInterstitialShown!) < minInterstitialInterval) {
      return false;
    }

    // Prevent back-to-back full-screen ads right after another format.
    if (_lastFullScreenAdShown != null &&
        now.difference(_lastFullScreenAdShown!) < minInterstitialInterval) {
      return false;
    }

    return true;
  }

  /// Marks the current natural break as consumed when an interstitial was
  /// intentionally skipped (so repeated taps without a new completed task
  /// cannot trigger an ad).
  void markNaturalBreakConsumed() {
    _hasUnconsumedCompletedTask = false;
  }

  void onInterstitialShown() {
    final now = _now();
    _isShowingFullScreenAd = true;
    _lastInterstitialShown = now;
    _lastFullScreenAdShown = now;
    _hasShownInterstitialInSession = true;
    _tasksCompletedSinceLastInterstitial = 0;
    _hasUnconsumedCompletedTask = false;
  }

  /// Rewarded ads are strictly opt-in; only prevent simultaneous overlays.
  bool canShowRewarded() => !_isShowingFullScreenAd;

  void onRewardedShown() {
    final now = _now();
    _isShowingFullScreenAd = true;
    _lastFullScreenAdShown = now;
  }

  /// Records when the app entered background. Ignored if paused because a
  /// full-screen ad activity is currently on top of our activity.
  void onAppBackgrounded() {
    if (_isShowingFullScreenAd) return;
    _backgroundedAt ??= _now();
  }

  /// Evaluates app-open eligibility upon resuming from background and consumes
  /// the background timestamp so a single background period can never trigger
  /// multiple resumes.
  bool evaluateAppOpenOnResume({
    required bool isPremium,
    DateTime? adLoadedAt,
  }) {
    final bg = _backgroundedAt;
    _backgroundedAt = null;

    // Cold start or resume from an in-app full-screen ad: never show.
    if (bg == null) return false;
    if (isPremium || _isShowingFullScreenAd) return false;

    final now = _now();
    if (now.difference(bg) < minAppOpenAwayDuration) {
      return false;
    }

    if (_lastAppOpenShown != null &&
        now.difference(_lastAppOpenShown!) < minAppOpenInterval) {
      return false;
    }

    if (_lastFullScreenAdShown != null &&
        now.difference(_lastFullScreenAdShown!) < minInterstitialInterval) {
      return false;
    }

    if (adLoadedAt != null &&
        now.difference(adLoadedAt) >= appOpenMaxCacheAge) {
      return false;
    }

    return true;
  }

  void onAppOpenShown() {
    final now = _now();
    _isShowingFullScreenAd = true;
    _lastAppOpenShown = now;
    _lastFullScreenAdShown = now;
  }

  void onFullScreenAdDismissed() {
    _isShowingFullScreenAd = false;
    _backgroundedAt = null;
  }

  void onFullScreenAdFailedToShow() {
    _isShowingFullScreenAd = false;
    _backgroundedAt = null;
  }

  void reset() {
    _completedTasksInSession = 0;
    _hasUnconsumedCompletedTask = false;
    _hasShownInterstitialInSession = false;
    _tasksCompletedSinceLastInterstitial = 0;
    _lastInterstitialShown = null;
    _lastAppOpenShown = null;
    _lastFullScreenAdShown = null;
    _backgroundedAt = null;
    _isShowingFullScreenAd = false;
  }
}
