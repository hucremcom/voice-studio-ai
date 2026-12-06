import 'package:flutter/material.dart';
import '../models/subscription_tier.dart';
import '../l10n/l10n.dart';

class PremiumBanner extends StatelessWidget {
  final SubscriptionTier tier;
  final int remainingUses;
  final VoidCallback? onUpgrade;

  const PremiumBanner({
    super.key,
    required this.tier,
    required this.remainingUses,
    this.onUpgrade,
  });

  @override
  Widget build(BuildContext context) {
    if (tier.isPremium) {
      return Container(
        constraints: const BoxConstraints(minHeight: 48),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        decoration: BoxDecoration(
          gradient: const LinearGradient(colors: [Color(0xFF16213E), Color(0xFF1A1A2E)]),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: const Color(0xFFE6B91E).withValues(alpha: 0.4)),
        ),
        child: Row(
          children: [
            const Icon(Icons.workspace_premium, color: Color(0xFFE6B91E), size: 22),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                L10n.tr('premiumActive'),
                style: const TextStyle(
                  color: Color(0xFFE6B91E),
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                ),
                overflow: TextOverflow.ellipsis,
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: const Color(0xFFE6B91E).withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                L10n.tr('unlimited'),
                style: const TextStyle(
                  color: Color(0xFFE6B91E),
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
      );
    }

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onUpgrade,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          constraints: const BoxConstraints(minHeight: 48),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          decoration: BoxDecoration(
            color: const Color(0xFF161B22),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: const Color(0xFF30363D)),
          ),
          child: Row(
            children: [
              const Icon(Icons.star, color: Color(0xFFE6B91E), size: 20),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      L10n.tr('noAds'),
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                    Text(
                      '${L10n.tr('remaining')}: $remainingUses/${SubscriptionTier.free.maxDailyUses}',
                      style: const TextStyle(
                        color: Color(0xFFC9D1D9),
                        fontSize: 11,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Container(
                constraints: const BoxConstraints(minHeight: 36, minWidth: 84),
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  color: const Color(0xFFE6B91E),
                  borderRadius: BorderRadius.circular(8),
                ),
                alignment: Alignment.center,
                child: Text(
                  L10n.tr('premium'),
                  style: const TextStyle(
                    color: Colors.black,
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
