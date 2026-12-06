import 'package:flutter/material.dart';
import '../services/purchase_service.dart';
import '../l10n/l10n.dart';

class PremiumScreen extends StatefulWidget {
  final String appName;
  const PremiumScreen({super.key, this.appName = 'Hucrem'});

  @override
  State<PremiumScreen> createState() => _PremiumScreenState();
}

class _PremiumScreenState extends State<PremiumScreen> {
  int _selectedPlan = 0;
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    PurchaseService().init(widget.appName);
    PurchaseService().onPurchaseResult = (success, message) {
      if (!mounted) return;
      final messenger = ScaffoldMessenger.of(context);
      final nav = Navigator.of(context);
      setState(() => _isLoading = false);
      if (success) {
        nav.pop(true);
        messenger.showSnackBar(SnackBar(
          content: Text(L10n.tr('premiumActive')),
          backgroundColor: const Color(0xFF238636),
        ));
      } else {
        messenger.showSnackBar(SnackBar(
          content: Text('${L10n.tr('error')}: $message'),
          backgroundColor: const Color(0xFFDA3633),
        ));
      }
    };
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0D1117),
      body: CustomScrollView(
        slivers: [
          SliverAppBar(
            backgroundColor: const Color(0xFF0D1117),
            elevation: 0,
            leading: IconButton(
              icon: const Icon(Icons.close, color: Colors.white),
              onPressed: () => Navigator.pop(context),
            ),
            actions: [
              TextButton(
                onPressed: _isLoading
                    ? null
                    : () async {
                        setState(() => _isLoading = true);
                        final messenger = ScaffoldMessenger.of(context);
                        try {
                          await PurchaseService().restore();
                        } catch (e) {
                          if (mounted) {
                            messenger.showSnackBar(SnackBar(
                              content: Text('${L10n.tr('error')}: $e'),
                              backgroundColor: const Color(0xFFDA3633),
                            ));
                          }
                        } finally {
                          if (mounted) setState(() => _isLoading = false);
                        }
                      },
                child: Text(L10n.tr('restore'), style: const TextStyle(color: Color(0xFF8B949E), fontSize: 13)),
              ),
            ],
          ),
          SliverToBoxAdapter(child: _buildHeader()),
          SliverToBoxAdapter(child: _buildPricingCards()),
          SliverToBoxAdapter(child: _buildFeatureList()),
          SliverToBoxAdapter(child: _buildCTA()),
          SliverToBoxAdapter(child: _buildFooter()),
        ],
      ),
    );
  }

  Widget _buildHeader() {
    return Container(
      margin: const EdgeInsets.fromLTRB(24, 0, 24, 24),
      padding: const EdgeInsets.symmetric(vertical: 32, horizontal: 24),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF1a1a2e), Color(0xFF16213e), Color(0xFF0a0a1a)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: const Color(0xFFE6B91E).withValues(alpha: 0.2)),
      ),
      child: Column(children: [
        Container(
          width: 72,
          height: 72,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: const LinearGradient(colors: [Color(0xFFE6B91E), Color(0xFFF0C929)]),
            boxShadow: [BoxShadow(color: const Color(0xFFE6B91E).withValues(alpha: 0.3), blurRadius: 20)],
          ),
          child: const Icon(Icons.workspace_premium, color: Colors.black, size: 36),
        ),
        const SizedBox(height: 16),
        Text(L10n.tr('upgradeToPremium'),
            style: const TextStyle(color: Colors.white, fontSize: 26, fontWeight: FontWeight.bold, letterSpacing: -0.5)),
        const SizedBox(height: 8),
        Text(L10n.tr('premiumUnlock'), style: TextStyle(color: Colors.grey[400], fontSize: 14, height: 1.4)),
        const SizedBox(height: 4),
        Container(
          margin: const EdgeInsets.only(top: 12),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
          decoration: BoxDecoration(
            color: const Color(0xFF238636).withValues(alpha: 0.15),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: const Color(0xFF238636).withValues(alpha: 0.3)),
          ),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            const Icon(Icons.card_giftcard, color: Color(0xFF238636), size: 16),
            const SizedBox(width: 6),
            Text(L10n.tr('freeTrial'),
                style: const TextStyle(color: Color(0xFF238636), fontSize: 12, fontWeight: FontWeight.w600)),
          ]),
        ),
      ]),
    );
  }

  Widget _buildPricingCards() {
    final plans = [
      {'id': PurchaseService().monthlyId, 'title': L10n.tr('monthly'), 'price': '9.99', 'period': '/${L10n.tr("monthly").toLowerCase()}', 'total': '9.99', 'badge': ''},
      {'id': PurchaseService().yearlyId, 'title': L10n.tr('yearly'), 'price': '4.17', 'period': '/${L10n.tr("monthly").toLowerCase()}', 'total': '49.99', 'badge': 'mostPopular'},
    ];

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(L10n.tr('choosePlan'), style: TextStyle(color: Colors.grey[500], fontSize: 12, fontWeight: FontWeight.w600)),
        const SizedBox(height: 12),
        SizedBox(
          height: 180,
          child: PageView.builder(
            controller: PageController(viewportFraction: 0.85, initialPage: 0),
            onPageChanged: (i) => setState(() => _selectedPlan = i),
            itemCount: plans.length,
            itemBuilder: (ctx, i) {
              final p = plans[i];
              final selected = _selectedPlan == i;
              return GestureDetector(
                onTap: () => setState(() => _selectedPlan = i),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 250),
                  margin: const EdgeInsets.symmetric(horizontal: 6),
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    gradient: selected
                        ? const LinearGradient(colors: [Color(0xFF1F2937), Color(0xFF16213e)])
                        : null,
                    color: selected ? null : const Color(0xFF161B22),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: selected ? const Color(0xFFE6B91E) : const Color(0xFF30363D),
                      width: selected ? 1.5 : 1,
                    ),
                    boxShadow: selected ? [BoxShadow(color: const Color(0xFFE6B91E).withValues(alpha: 0.08), blurRadius: 16)] : null,
                  ),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                      Text(p['title'] as String, style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w600)),
                      if (p['badge'] == 'mostPopular')
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(colors: [Color(0xFFE6B91E), Color(0xFFF0C929)]),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(L10n.tr('popular'), style: const TextStyle(color: Colors.black, fontSize: 9, fontWeight: FontWeight.bold)),
                        ),
                    ]),
                    const Spacer(),
                    Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
                      Text('\$${p['price']}', style: TextStyle(
                        color: selected ? const Color(0xFFE6B91E) : Colors.white,
                        fontSize: 32, fontWeight: FontWeight.bold,
                      )),
                      const SizedBox(width: 4),
                      Padding(
                        padding: const EdgeInsets.only(bottom: 6),
                        child: Text(p['period'] as String, style: TextStyle(color: Colors.grey[500], fontSize: 13)),
                      ),
                    ]),
                    const SizedBox(height: 4),
                    Text('\$${p['total']} total', style: TextStyle(color: Colors.grey[500], fontSize: 12)),
                  ]),
                ),
              );
            },
          ),
        ),
      ]),
    );
  }

  Widget _buildFeatureList() {
    final features = [
      {'icon': Icons.all_inclusive, 'title': L10n.tr('unlimitedUsage'), 'desc': L10n.tr('unlimitedUsageDesc')},
      {'icon': Icons.block, 'title': L10n.tr('noAds'), 'desc': L10n.tr('noAdsDesc')},
      {'icon': Icons.rocket_launch, 'title': L10n.tr('priorityProcessing'), 'desc': L10n.tr('priorityProcessingDesc')},
      {'icon': Icons.category, 'title': L10n.tr('allVariants'), 'desc': L10n.tr('allVariantsDesc')},
      {'icon': Icons.dynamic_feed, 'title': L10n.tr('batchProcessing'), 'desc': L10n.tr('batchProcessingDesc')},
      {'icon': Icons.high_quality, 'title': L10n.tr('highQuality'), 'desc': L10n.tr('highQualityDesc')},
    ];

    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 24, 24, 0),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(L10n.tr('allFeatures'), style: TextStyle(color: Colors.grey[500], fontSize: 12, fontWeight: FontWeight.w600)),
        const SizedBox(height: 12),
        ...features.map((f) => Padding(
          padding: const EdgeInsets.only(bottom: 14),
          child: Row(children: [
            Container(width: 44, height: 44,
              decoration: BoxDecoration(
                color: const Color(0xFFE6B91E).withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(f['icon'] as IconData, color: const Color(0xFFE6B91E), size: 20),
            ),
            const SizedBox(width: 14),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(f['title'] as String, style: const TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.w500)),
              const SizedBox(height: 2),
              Text(f['desc'] as String, style: TextStyle(color: Colors.grey[500], fontSize: 12)),
            ])),
          ]),
        )),
      ]),
    );
  }

  Widget _buildCTA() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 24, 24, 0),
      child: Column(children: [
        SizedBox(
          width: double.infinity, height: 56,
          child: DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              gradient: const LinearGradient(colors: [Color(0xFFE6B91E), Color(0xFFF0C929)]),
              boxShadow: [BoxShadow(color: const Color(0xFFE6B91E).withValues(alpha: 0.25), blurRadius: 20, offset: const Offset(0, 4))],
            ),
            child: ElevatedButton(
              onPressed: _isLoading
                  ? null
                  : () async {
                      setState(() => _isLoading = true);
                      final messenger = ScaffoldMessenger.of(context);
                      final productId = _selectedPlan == 0
                          ? PurchaseService().monthlyId
                          : PurchaseService().yearlyId;
                      final ok = await PurchaseService().buy(productId);
                      if (!ok && mounted) {
                        setState(() => _isLoading = false);
                        messenger.showSnackBar(SnackBar(
                          content: Text(L10n.tr('purchaseError')),
                          backgroundColor: const Color(0xFFDA3633),
                        ));
                      }
                    },
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.transparent,
                shadowColor: Colors.transparent,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              ),
              child: _isLoading
                  ? const SizedBox(width: 24, height: 24, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.black))
                  : Text(L10n.tr('upgradeToPremium'), style: const TextStyle(color: Colors.black, fontSize: 17, fontWeight: FontWeight.bold)),
            ),
          ),
        ),
        const SizedBox(height: 12),
        Text(L10n.tr('cancelAnytime'), style: TextStyle(color: Colors.grey[600], fontSize: 12)),
      ]),
    );
  }

  Widget _buildFooter() {
    return Container(
      padding: const EdgeInsets.fromLTRB(24, 24, 24, 40),
      child: Column(children: [
        Text('${L10n.tr("privacyPolicy")} • ${L10n.tr("contentPolicy")}', style: TextStyle(color: Colors.grey[700], fontSize: 11)),
        const SizedBox(height: 8),
        Text(L10n.tr('paymentTerms'),
          style: TextStyle(color: Colors.grey[700], fontSize: 10, height: 1.4),
          textAlign: TextAlign.center,
        ),
      ]),
    );
  }
}
