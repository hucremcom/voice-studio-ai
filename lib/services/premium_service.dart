import 'package:shared_preferences/shared_preferences.dart';
import '../models/subscription_tier.dart';

class PremiumService {
  static const _tierKey = 'hucrem_tier';
  static const _usesKey = 'hucrem_daily_uses';
  static const _dateKey = 'hucrem_use_date';

  static Future<SubscriptionTier> getTier() async {
    final prefs = await SharedPreferences.getInstance();
    final tier = prefs.getString(_tierKey) ?? 'free';
    return tier == 'premium' ? SubscriptionTier.premium : SubscriptionTier.free;
  }

  static Future<void> setTier(SubscriptionTier tier) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_tierKey, tier.name);
  }

  static Future<bool> isPremium() async {
    final tier = await getTier();
    return tier == SubscriptionTier.premium;
  }

  static Future<void> addRewardUse() async {
    final prefs = await SharedPreferences.getInstance();
    final extra = prefs.getInt('hucrem_reward_extra_uses') ?? 0;
    await prefs.setInt('hucrem_reward_extra_uses', extra + 1);
  }

  static Future<bool> canUse() async {
    if (await isPremium()) return true;
    final prefs = await SharedPreferences.getInstance();
    final today = DateTime.now().toIso8601String().substring(0, 10);
    final lastDate = prefs.getString(_dateKey) ?? '';
    if (lastDate != today) {
      await prefs.setString(_dateKey, today);
      await prefs.setInt(_usesKey, 0);
    }
    final tier = await getTier();
    final uses = prefs.getInt(_usesKey) ?? 0;
    final extra = prefs.getInt('hucrem_reward_extra_uses') ?? 0;
    return uses < (tier.maxDailyUses + extra);
  }

  static Future<int> getRemainingUses() async {
    if (await isPremium()) return 999999;
    final tier = await getTier();
    final prefs = await SharedPreferences.getInstance();
    final extra = prefs.getInt('hucrem_reward_extra_uses') ?? 0;
    final uses = prefs.getInt(_usesKey) ?? 0;
    return (tier.maxDailyUses + extra) - uses;
  }

  static Future<void> recordUse() async {
    final prefs = await SharedPreferences.getInstance();
    final extra = prefs.getInt('hucrem_reward_extra_uses') ?? 0;
    if (extra > 0) {
      await prefs.setInt('hucrem_reward_extra_uses', extra - 1);
    } else {
      final uses = (prefs.getInt(_usesKey) ?? 0) + 1;
      await prefs.setInt(_usesKey, uses);
    }
  }
}
