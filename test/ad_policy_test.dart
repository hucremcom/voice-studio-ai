import 'dart:io';

import 'package:clone/config/ad_ids.dart';
import 'package:clone/l10n/l10n.dart';
import 'package:clone/models/subscription_tier.dart';
import 'package:clone/screens/tool_run_screen.dart';
import 'package:clone/services/ad_policy_guard.dart';
import 'package:clone/services/ad_service.dart';
import 'package:clone/services/premium_service.dart';
import 'package:clone/tools/tool_definitions.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('Template App [clone] Ad Policy & Frequency Tests', () {
    setUp(() {
      SharedPreferences.setMockInitialValues({});
      AdService.resetForTesting();
    });

    test('AdIds defaults return official Google test IDs in debug mode', () {
      expect(AdIds.appId, 'ca-app-pub-3940256099942544~3347511713');
      expect(AdIds.interstitialId, 'ca-app-pub-3940256099942544/1033173712');
      expect(AdIds.rewardedId, 'ca-app-pub-3940256099942544/5224354917');
      expect(
        AdIds.rewardedInterstitialId,
        'ca-app-pub-3940256099942544/5354046379',
      );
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

  group('AdPolicyGuard navigation & cadence compliance', () {
    late DateTime now;
    late AdPolicyGuard guard;

    setUp(() {
      now = DateTime(2026, 12, 6, 10, 0, 0);
      guard = AdPolicyGuard(clock: () => now);
    });

    test('Interstitial blocked on first session before a task completes', () {
      expect(
        guard.canShowInterstitial(isPremium: false, isNaturalBreak: true),
        isFalse,
      );
    });

    test('Interstitial blocked on non-natural-break events (nav/back/tab)', () {
      guard.recordTaskCompleted();
      expect(
        guard.canShowInterstitial(isPremium: false, isNaturalBreak: false),
        isFalse,
      );
    });

    test('Interstitial allowed at natural break after completed task result', () {
      guard.recordTaskCompleted();
      expect(
        guard.canShowInterstitial(isPremium: false, isNaturalBreak: true),
        isTrue,
      );
    });

    test('Interstitial never shows two in a row even after >= 4 minutes', () {
      // Task 1 -> natural break -> show interstitial
      guard.recordTaskCompleted();
      expect(
        guard.canShowInterstitial(isPremium: false, isNaturalBreak: true),
        isTrue,
      );
      guard.onInterstitialShown();
      guard.onFullScreenAdDismissed();

      // Advance 10 minutes (> 4m), complete Task 2 -> MUST skip (never 2 in a row)
      now = now.add(const Duration(minutes: 10));
      guard.recordTaskCompleted();
      expect(
        guard.canShowInterstitial(isPremium: false, isNaturalBreak: true),
        isFalse,
      );
      guard.markNaturalBreakConsumed();

      // Complete Task 3 -> now 2 completed tasks since last interstitial and >=4m
      guard.recordTaskCompleted();
      expect(
        guard.canShowInterstitial(isPremium: false, isNaturalBreak: true),
        isTrue,
      );
    });

    test('Interstitial enforces strict 4-minute cooldown even after 2+ tasks', () {
      guard.recordTaskCompleted();
      guard.onInterstitialShown();
      guard.onFullScreenAdDismissed();

      // Complete 2 tasks quickly (3m 59s elapsed) -> still blocked by 4m cap
      now = now.add(const Duration(minutes: 3, seconds: 59));
      guard.recordTaskCompleted();
      guard.markNaturalBreakConsumed();
      guard.recordTaskCompleted();
      expect(
        guard.canShowInterstitial(isPremium: false, isNaturalBreak: true),
        isFalse,
      );

      // 1 more second -> exactly 4m 00s -> allowed
      now = now.add(const Duration(seconds: 1));
      expect(
        guard.canShowInterstitial(isPremium: false, isNaturalBreak: true),
        isTrue,
      );
    });

    test('Repeated natural break taps without a new task cannot re-trigger', () {
      guard.recordTaskCompleted();
      guard.markNaturalBreakConsumed();
      expect(
        guard.canShowInterstitial(isPremium: false, isNaturalBreak: true),
        isFalse,
      );
    });

    test('App Open never shows on cold start (multiple resumes without pause)', () {
      expect(guard.evaluateAppOpenOnResume(isPremium: false), isFalse);
      now = now.add(const Duration(hours: 6));
      expect(guard.evaluateAppOpenOnResume(isPremium: false), isFalse);
    });

    test('App Open blocked after short background (<4h, e.g. share sheet)', () {
      guard.onAppBackgrounded();
      now = now.add(const Duration(seconds: 15));
      expect(guard.evaluateAppOpenOnResume(isPremium: false), isFalse);

      // Even 3h 59m 59s away is blocked
      guard.onAppBackgrounded();
      now = now.add(const Duration(hours: 3, minutes: 59, seconds: 59));
      expect(guard.evaluateAppOpenOnResume(isPremium: false), isFalse);
    });

    test('App Open allowed on warm resume after >= 4h away with fresh ad', () {
      guard.onAppBackgrounded();
      now = now.add(const Duration(hours: 4));
      final loadedAt = now.subtract(const Duration(minutes: 30));

      expect(
        guard.evaluateAppOpenOnResume(isPremium: false, adLoadedAt: loadedAt),
        isTrue,
      );

      // Duplicate resume callback without a new >=4h background period is blocked
      expect(
        guard.evaluateAppOpenOnResume(isPremium: false, adLoadedAt: loadedAt),
        isFalse,
      );
    });

    test('App Open blocked when cached ad is stale (>=4h old)', () {
      final loadedAt = now;
      guard.onAppBackgrounded();
      now = now.add(const Duration(hours: 4, minutes: 1));

      expect(
        guard.evaluateAppOpenOnResume(isPremium: false, adLoadedAt: loadedAt),
        isFalse,
      );
    });

    test('App Open enforces 4-hour minimum interval between impressions', () {
      guard.restoreLastAppOpen(now);
      guard.onAppBackgrounded();
      now = now.add(const Duration(hours: 4));
      // Exactly 4h -> allowed
      expect(guard.evaluateAppOpenOnResume(isPremium: false), isTrue);
      guard.onAppOpenShown();
      guard.onFullScreenAdDismissed();

      // Restored 30m before resume -> blocked even after 4h backgrounded
      guard.onAppBackgrounded();
      now = now.add(const Duration(hours: 4));
      guard.restoreLastAppOpen(now.subtract(const Duration(minutes: 30)));
      expect(guard.evaluateAppOpenOnResume(isPremium: false), isFalse);
    });

    test('Dismissing an Interstitial or Rewarded ad never triggers App Open', () {
      guard.recordTaskCompleted();
      guard.onInterstitialShown();
      // AdActivity causes Flutter to receive paused while ad is showing
      guard.onAppBackgrounded();
      now = now.add(const Duration(hours: 5));
      guard.onFullScreenAdDismissed();
      // MainActivity resumes immediately after ad dismissal
      expect(guard.evaluateAppOpenOnResume(isPremium: false), isFalse);

      // Same for Rewarded ad
      guard.onRewardedShown();
      guard.onAppBackgrounded();
      now = now.add(const Duration(hours: 5));
      guard.onFullScreenAdDismissed();
      expect(guard.evaluateAppOpenOnResume(isPremium: false), isFalse);
    });

    test('Rewarded ads are strictly opt-in and unaffected by interstitial cap', () {
      // Allowed even before completing a task
      expect(guard.canShowRewarded(), isTrue);

      // Allowed right after an interstitial is dismissed
      guard.recordTaskCompleted();
      guard.onInterstitialShown();
      expect(guard.canShowRewarded(), isFalse); // while interstitial is open
      guard.onFullScreenAdDismissed();
      expect(guard.canShowRewarded(), isTrue); // immediately opt-in after dismiss
    });

    test('Premium users are blocked from both Interstitial and App Open', () {
      guard.recordTaskCompleted();
      expect(
        guard.canShowInterstitial(isPremium: true, isNaturalBreak: true),
        isFalse,
      );

      guard.onAppBackgrounded();
      now = now.add(const Duration(hours: 5));
      expect(guard.evaluateAppOpenOnResume(isPremium: true), isFalse);
    });
  });

  group('ToolRunScreen interstitial timing widget test', () {
    const audioChannel = MethodChannel('xyz.luan/audioplayers');
    const audioGlobalChannel = MethodChannel('xyz.luan/audioplayers.global');
    const audioGlobalEventsChannel =
        MethodChannel('xyz.luan/audioplayers.global/events');
    final registeredEventChannels = <MethodChannel>[];

    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      AdService.resetForTesting();
      await L10n.forceLocale('en');
      final messenger =
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      messenger.setMockMethodCallHandler(audioGlobalChannel, (_) async => null);
      messenger.setMockMethodCallHandler(
        audioGlobalEventsChannel,
        (_) async => null,
      );
      messenger.setMockMethodCallHandler(audioChannel, (call) async {
        if (call.method == 'create') {
          final args = call.arguments;
          if (args is Map && args['playerId'] is String) {
            final eventCh = MethodChannel(
              'xyz.luan/audioplayers/events/${args['playerId']}',
            );
            registeredEventChannels.add(eventCh);
            messenger.setMockMethodCallHandler(eventCh, (_) async => null);
          }
        }
        return null;
      });
    });

    tearDown(() {
      final messenger =
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      messenger.setMockMethodCallHandler(audioChannel, null);
      messenger.setMockMethodCallHandler(audioGlobalChannel, null);
      messenger.setMockMethodCallHandler(audioGlobalEventsChannel, null);
      for (final ch in registeredEventChannels) {
        messenger.setMockMethodCallHandler(ch, null);
      }
      registeredEventChannels.clear();
    });

    testWidgets(
      'Speech synthesis completion shows player without triggering interstitial; '
      'only explicit New Synthesis action requests natural-break interstitial',
      (WidgetTester tester) async {
        final tempDir = Directory.systemTemp.createTempSync('voice_studio_ad_test_');
        addTearDown(() {
          if (tempDir.existsSync()) {
            tempDir.deleteSync(recursive: true);
          }
        });
        final fakeWav = File('${tempDir.path}${Platform.pathSeparator}test_output.wav');
        fakeWav.writeAsBytesSync(List<int>.filled(1024, 0));

        final tool = AppTools.categories.first.tools.first;
        final variant = tool.variants.first;

        await tester.pumpWidget(
          MaterialApp(
            home: ToolRunScreen(
              tool: tool,
              variant: variant,
              params: Map<String, dynamic>.from(variant.defaultParams),
              synthesizeOverride: ({
                required text,
                required voice,
                required speed,
                onProgress,
              }) async {
                return fakeWav.path;
              },
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Tap Generate Voice to complete a synthesis task.
        await tester.tap(find.text('Generate Voice'));
        await tester.runAsync(() async {
          await Future<void>.delayed(const Duration(milliseconds: 50));
        });
        await tester.pumpAndSettle();

        // Completed audio result & player must be visible on screen.
        expect(find.text('Generated Audio (WAV)'), findsOneWidget);
        expect(find.text('test_output.wav'), findsOneWidget);
        expect(find.byKey(const Key('new_synthesis_button')), findsOneWidget);

        // Run completion MUST NOT trigger an interstitial on its own.
        expect(AdService.interstitialShowRequestsForTesting, 0);
        expect(AdService.policyGuard.completedTasksInSession, 1);
        expect(AdService.policyGuard.hasUnconsumedCompletedTask, isTrue);

        // Explicitly tapping the separate post-result "New Synthesis" button
        // clears the result and routes through natural-break interstitial logic.
        final newSynthBtn = find.byKey(const Key('new_synthesis_button'));
        await tester.ensureVisible(newSynthBtn);
        await tester.tap(newSynthBtn);
        await tester.pumpAndSettle();

        expect(find.text('Generated Audio (WAV)'), findsNothing);
        expect(AdService.interstitialShowRequestsForTesting, 1);
        expect(AdService.policyGuard.hasUnconsumedCompletedTask, isFalse);
      },
    );
  });
}
