import 'package:flutter/material.dart';
import '../models/tool_contract.dart';
import '../widgets/tool_grid.dart';
import '../widgets/history_panel.dart';
import '../widgets/settings_panel.dart';
import '../widgets/variant_selector.dart';
import '../widgets/ai_compliance.dart';
import '../widgets/paywall_modal.dart';
import '../widgets/premium_banner.dart';
import '../widgets/first_run_tour.dart';
import '../core/history_service.dart';
import '../core/preferences_service.dart';
import '../core/profile_service.dart';
import '../l10n/l10n.dart';
import '../models/subscription_tier.dart';
import '../services/premium_service.dart';
import '../services/ad_service.dart';
import 'premium_screen.dart';

typedef ToolProvider = List<ToolCategory> Function();

class DashboardScreen extends StatefulWidget {
  final String appName;
  final String appIcon;
  final ToolProvider toolProvider;
  final Widget Function(ToolContract tool, ToolVariant variant, Map<String, dynamic> params) toolScreenBuilder;
  final String? appVersion;

  const DashboardScreen({
    super.key,
    required this.appName,
    this.appIcon = 'auto_awesome',
    required this.toolProvider,
    required this.toolScreenBuilder,
    this.appVersion,
  });

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> with WidgetsBindingObserver {
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused || state == AppLifecycleState.hidden) {
      AdService.onAppBackgrounded();
    } else if (state == AppLifecycleState.resumed) {
      AdService.showAppOpenOnResume();
    }
  }

  int _tabIndex = 0;
  final _historyService = HistoryService();
  final _prefsService = PreferencesService();
  final _profileService = ProfileService();
  UserSettings _settings = UserSettings();
  List<ToolCategory> _categories = [];
  SubscriptionTier _tier = SubscriptionTier.free;
  int _remainingUses = 5;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _categories = widget.toolProvider();
    L10n.addListener(_onLocaleChanged);
    _loadSettings();
    _loadTier();
    AdService.init();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) FirstRunTour.show(context);
    });
  }

  Future<void> _loadSettings() async {
    final settings = await _prefsService.load();
    if (mounted) setState(() => _settings = settings);
  }

  Future<void> _loadTier() async {
    final tier = await PremiumService.getTier();
    final remaining = await PremiumService.getRemainingUses();
    if (mounted) {
      setState(() {
        _tier = tier;
        _remainingUses = remaining;
      });
    }
  }

  void _openTool(ToolContract tool, ToolVariant variant) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => _ToolConfigSheet(
        tool: tool,
        initialVariant: variant,
        initialParams: Map.from(variant.defaultParams),
        historyService: _historyService,
        profileService: _profileService,
        appName: widget.appName,
        onStart: (tool, variant, params) {
          Navigator.pop(ctx);
          Navigator.push(context, MaterialPageRoute(
            builder: (_) => widget.toolScreenBuilder(tool, variant, params),
          ));
        },
      ),
    );
  }

  @override
  void dispose() {
    L10n.removeListener(_onLocaleChanged);
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  void _onLocaleChanged() {
    if (mounted) setState(() { _categories = widget.toolProvider(); });
  }

  @override
  Widget build(BuildContext context) {
    return AIComplianceScaffold(
      appBar: AppBar(
        backgroundColor: const Color(0xFF161B22),
        elevation: 0,
        title: Row(
          children: [
            Icon(_iconFor(widget.appIcon), color: const Color(0xFF58A6FF), size: 24),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                widget.appName,
                style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 18),
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.help_outline, color: Color(0xFFC9D1D9), size: 22),
            constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
            tooltip: 'Quick Guide',
            onPressed: () => FirstRunTour.show(context, force: true),
          ),
          InkWell(
            onTap: () async {
              await Navigator.push(context, MaterialPageRoute(builder: (_) => PremiumScreen(appName: widget.appName)));
              _loadTier();
            },
            borderRadius: BorderRadius.circular(16),
            child: Container(
              constraints: const BoxConstraints(minHeight: 48),
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
              alignment: Alignment.center,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: const Color(0xFF1F2937),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: _tier.isPremium ? const Color(0xFFE6B91E) : const Color(0xFF30363D)),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      _tier.isPremium ? Icons.workspace_premium : Icons.star,
                      color: const Color(0xFFE6B91E),
                      size: 14,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      _tier.isPremium ? 'PRO' : '$_remainingUses/${SubscriptionTier.free.maxDailyUses}',
                      style: TextStyle(
                        color: _tier.isPremium ? const Color(0xFFE6B91E) : const Color(0xFFC9D1D9),
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          if (_tabIndex == 0)
            IconButton(
              icon: const Icon(Icons.info_outline, color: Color(0xFFC9D1D9), size: 20),
              constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
              onPressed: () => AICompliance.showContentPolicy(context),
            ),
          AICompliance.reportButton(context),
        ],
      ),
      body: _tabIndex == 0
          ? ToolGrid(
              categories: _categories,
              localize: (s) => L10n.tr(s),
              onToolTap: _openTool,
            )
          : _tabIndex == 1
              ? HistoryPanel(
                  history: _historyService,
                  onExploreTools: () => setState(() => _tabIndex = 0),
                  onTap: (entry) {
                    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('${entry.toolId}: ${entry.inputLabel}')));
                  },
                  onRetry: (entry) {
                    for (final cat in _categories) {
                      for (final tool in cat.tools) {
                        if (tool.id == entry.toolId) {
                          final variant = tool.variants.firstWhere((v) => v.id == entry.variantId, orElse: () => tool.defaultVariant);
                          _openTool(tool, variant);
                          return;
                        }
                      }
                    }
                  },
                )
              : SettingsPanel(
                  prefs: _prefsService,
                  profiles: _profileService,
                  settings: _settings,
                  appName: widget.appName,
                  onChanged: (s) => setState(() => _settings = s),
                ),
      bottomNavigationBar: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 6, 16, 6),
            child: PremiumBanner(
              tier: _tier,
              remainingUses: _remainingUses,
              onUpgrade: () async {
                await Navigator.push(context, MaterialPageRoute(builder: (_) => PremiumScreen(appName: widget.appName)));
                _loadTier();
              },
            ),
          ),
          Container(
            decoration: const BoxDecoration(
              color: Color(0xFF161B22),
              border: Border(top: BorderSide(color: Color(0xFF30363D))),
            ),
            child: NavigationBar(
              selectedIndex: _tabIndex,
              onDestinationSelected: (i) {
                setState(() => _tabIndex = i);
                _loadTier();
              },
              backgroundColor: const Color(0xFF161B22),
              indicatorColor: const Color(0xFF58A6FF).withValues(alpha: 0.15),
              destinations: [
                NavigationDestination(
                  icon: const Icon(Icons.grid_view, color: Color(0xFFC9D1D9)),
                  selectedIcon: const Icon(Icons.grid_view, color: Color(0xFF58A6FF)),
                  label: L10n.tr('tools'),
                ),
                NavigationDestination(
                  icon: const Icon(Icons.history, color: Color(0xFFC9D1D9)),
                  selectedIcon: const Icon(Icons.history, color: Color(0xFF58A6FF)),
                  label: L10n.tr('history'),
                ),
                NavigationDestination(
                  icon: const Icon(Icons.settings, color: Color(0xFFC9D1D9)),
                  selectedIcon: const Icon(Icons.settings, color: Color(0xFF58A6FF)),
                  label: L10n.tr('settings'),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  IconData _iconFor(String name) {
    switch (name) {
      case 'smart_toy': return Icons.smart_toy;
      case 'bookmark': return Icons.bookmark;
      case 'cleaning_services': return Icons.cleaning_services;
      case 'record_voice_over': return Icons.record_voice_over;
      case 'school': return Icons.school;
      case 'download': return Icons.download;
      case 'translate': return Icons.translate;
      case 'image': return Icons.image;
      case 'chat': return Icons.chat;
      case 'video_file': return Icons.video_file;
      case 'document_scanner': return Icons.document_scanner;
      case 'account_tree': return Icons.account_tree;
      case 'movie': return Icons.movie;
      case 'slideshow': return Icons.slideshow;
      case 'mic': return Icons.mic;
      case 'volume_up': return Icons.volume_up;
      case 'visibility': return Icons.visibility;
      case 'psychology': return Icons.psychology;
      default: return Icons.auto_awesome;
    }
  }
}

class _ToolConfigSheet extends StatefulWidget {
  final ToolContract tool;
  final ToolVariant initialVariant;
  final Map<String, dynamic> initialParams;
  final HistoryService historyService;
  final ProfileService profileService;
  final String appName;
  final void Function(ToolContract tool, ToolVariant variant, Map<String, dynamic> params) onStart;

  const _ToolConfigSheet({
    required this.tool,
    required this.initialVariant,
    required this.initialParams,
    required this.historyService,
    required this.profileService,
    required this.appName,
    required this.onStart,
  });

  @override
  State<_ToolConfigSheet> createState() => _ToolConfigSheetState();
}

class _ToolConfigSheetState extends State<_ToolConfigSheet> {
  late ToolVariant _selectedVariant;
  late Map<String, dynamic> _params;
  final _profileNameController = TextEditingController();
  bool _savingProfile = false;

  @override
  void initState() {
    super.initState();
    _selectedVariant = widget.initialVariant;
    _params = Map.from(widget.initialParams);
  }

  @override
  void dispose() {
    _profileNameController.dispose();
    super.dispose();
  }

  Future<void> _checkAndStart() async {
    if (_selectedVariant.isPremium) {
      final tier = await PremiumService.getTier();
      if (!tier.isPremium) {
        if (!mounted) return;
        final res = await PaywallModal.show(context, appName: widget.appName);
        if (res != true) return;
      }
    }

    final canUse = await PremiumService.canUse();
    if (!canUse) {
      if (!mounted) return;
      final res = await PaywallModal.show(context, appName: widget.appName);
      if (res != true) return;
    }

    await PremiumService.recordUse();
    widget.onStart(widget.tool, _selectedVariant, _params);
  }

  Future<void> _saveAsProfile() async {
    final name = _profileNameController.text.trim();
    if (name.isEmpty) return;
    final profile = ToolProfile(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      name: name,
      toolId: widget.tool.id,
      variantId: _selectedVariant.id,
      params: _params,
      createdAt: DateTime.now(),
    );
    await widget.profileService.save(profile);
    if (mounted) {
      setState(() => _savingProfile = false);
      _profileNameController.clear();
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(L10n.tr('completed'))));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: Color(0xFF0D1117),
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom + 24,
        top: 16, left: 24, right: 24,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(
            child: Container(width: 40, height: 4, decoration: BoxDecoration(color: Colors.grey[700], borderRadius: BorderRadius.circular(2))),
          ),
          const SizedBox(height: 20),
          Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(color: const Color(0xFF1F2937), borderRadius: BorderRadius.circular(12)),
                child: const Icon(Icons.tune, color: Color(0xFF58A6FF), size: 24),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(L10n.tr(widget.tool.label), style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
                    if (widget.tool.description.isNotEmpty) ...[
                      const SizedBox(height: 3),
                      Text(L10n.tr(widget.tool.description), style: const TextStyle(color: Color(0xFFC9D1D9), fontSize: 13)),
                    ],
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          VariantSelector(
            tool: widget.tool,
            selectedVariant: _selectedVariant,
            params: _params,
            onVariantChanged: (v) => setState(() {
              _selectedVariant = v;
              _params = Map.from(v.defaultParams);
            }),
            onParamsChanged: (p) => setState(() => _params = p),
          ),
          const SizedBox(height: 24),
          if (_savingProfile) ...[
            TextField(
              controller: _profileNameController,
              autofocus: true,
              style: const TextStyle(color: Colors.white, fontSize: 14),
              decoration: InputDecoration(
                hintText: L10n.tr('profileName'),
                hintStyle: const TextStyle(color: Color(0xFFC9D1D9)),
                filled: true,
                fillColor: const Color(0xFF161B22),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Color(0xFF30363D))),
                enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Color(0xFF30363D))),
                focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Color(0xFF58A6FF))),
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: TextButton(
                    onPressed: () => setState(() => _savingProfile = false),
                    style: TextButton.styleFrom(minimumSize: const Size(48, 48)),
                    child: Text(L10n.tr('cancel'), style: const TextStyle(color: Color(0xFFC9D1D9), fontSize: 14)),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton(
                    onPressed: _saveAsProfile,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF238636),
                      foregroundColor: Colors.white,
                      minimumSize: const Size(48, 48),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                    child: Text(L10n.tr('save'), style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold)),
                  ),
                ),
              ],
            ),
          ] else ...[
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => setState(() => _savingProfile = true),
                    icon: const Icon(Icons.bookmark_add_outlined, size: 20),
                    label: Text(L10n.tr('saveProfile'), style: const TextStyle(fontSize: 14)),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: const Color(0xFFC9D1D9),
                      side: const BorderSide(color: Color(0xFF30363D)),
                      minimumSize: const Size(48, 48),
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  flex: 2,
                  child: ElevatedButton.icon(
                    onPressed: _checkAndStart,
                    icon: const Icon(Icons.play_arrow, size: 22),
                    label: Text(L10n.tr('start'), style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF58A6FF),
                      foregroundColor: Colors.black,
                      minimumSize: const Size(48, 48),
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
