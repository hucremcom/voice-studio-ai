import '../services/ad_service.dart';
import '../services/premium_service.dart';
import 'package:flutter/material.dart';
import '../l10n/l10n.dart';
import '../screens/premium_screen.dart';

class PaywallModal extends StatelessWidget {
  final String? title;
  final String? message;
  final String appName;

  const PaywallModal({super.key, this.title, this.message, this.appName = 'Hucrem'});

  static Future<bool?> show(BuildContext context, {String? title, String? message, String appName = 'Hucrem'}) {
    return showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => PaywallModal(title: title, message: message, appName: appName),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: Color(0xFF0D1117),
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Container(width: 40, height: 4, decoration: BoxDecoration(color: Colors.grey[700], borderRadius: BorderRadius.circular(2))),
            const SizedBox(height: 24),
            Container(
              width: 64, height: 64,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: const Color(0xFFE6B91E).withValues(alpha: 0.1),
              ),
              child: const Icon(Icons.lock_outline, color: Color(0xFFE6B91E), size: 28),
            ),
            const SizedBox(height: 16),
            Text(title ?? L10n.tr('dailyLimitReached'),
              style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Text(message ?? L10n.tr('dailyLimitReachedDesc'),
              style: TextStyle(color: Colors.grey[400], fontSize: 14, height: 1.4),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 24),
            SizedBox(
              width: double.infinity, height: 52,
              child: ElevatedButton(
                onPressed: () async {
                  final result = await Navigator.push<bool>(context, MaterialPageRoute(builder: (_) => PremiumScreen(appName: appName)));
                  if (result == true && context.mounted) Navigator.pop(context, true);
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFFE6B91E),
                  foregroundColor: Colors.black,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                ),
                child: Text(L10n.tr('upgradeToPremium'), style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
              ),
            ),
                        const SizedBox(height: 12),
            OutlinedButton.icon(
              icon: const Icon(Icons.play_circle_outline, color: Color(0xFF58A6FF)),
              label: Text(L10n.tr('watchAdForFreeUse'), style: const TextStyle(color: Color(0xFF58A6FF), fontWeight: FontWeight.w600)),
              style: OutlinedButton.styleFrom(
                side: const BorderSide(color: Color(0xFF58A6FF)),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                minimumSize: const Size(double.infinity, 50),
              ),
              onPressed: () async {
                final success = await AdService.showRewarded(
                  onReward: () async {
                    await PremiumService.addRewardUse();
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text(L10n.tr('adEarnedReward'))),
                      );
                      Navigator.pop(context, true);
                    }
                  },
                );
                if (!success && context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text(L10n.tr('adNotReady'))),
                  );
                }
              },
            ),
            const SizedBox(height: 12),
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: Text(L10n.tr('later'), style: const TextStyle(color: Color(0xFF8B949E))),
            ),
          ]),
        ),
      ),
    );
  }
}
