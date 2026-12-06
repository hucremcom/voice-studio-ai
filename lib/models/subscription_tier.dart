import '../l10n/l10n.dart';
enum SubscriptionTier {
  free,
  premium,
}

extension SubscriptionTierExt on SubscriptionTier {
  bool get isPremium => this == SubscriptionTier.premium;
  String get label {
    switch (this) {
      case SubscriptionTier.free: return L10n.tr('free');
      case SubscriptionTier.premium: return 'Premium';
    }
  }
  int get maxDailyUses {
    switch (this) {
      case SubscriptionTier.free: return 5;
      case SubscriptionTier.premium: return 999999;
    }
  }
}
