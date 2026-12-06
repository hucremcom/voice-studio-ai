import 'dart:io';
import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';
import 'package:path_provider/path_provider.dart';
import '../l10n/l10n.dart';
import '../models/tool_contract.dart';
import '../core/preferences_service.dart';
import '../core/profile_service.dart';
import '../models/subscription_tier.dart';
import '../services/premium_service.dart';
import '../screens/premium_screen.dart';
import 'language_selector.dart';
import 'privacy_screen.dart';
import 'about_open_source_screen.dart';

class SettingsPanel extends StatefulWidget {
  final PreferencesService prefs;
  final ProfileService profiles;
  final UserSettings settings;
  final ValueChanged<UserSettings> onChanged;
  final String appName;

  const SettingsPanel({
    super.key,
    required this.prefs,
    required this.profiles,
    required this.settings,
    required this.onChanged,
    this.appName = 'Hucrem',
  });

  @override
  State<SettingsPanel> createState() => _SettingsPanelState();
}

class _SettingsPanelState extends State<SettingsPanel> {
  final List<ToolProfile> _savedProfiles = [];

  @override
  void initState() {
    super.initState();
    _loadProfiles();
  }

  Future<void> _loadProfiles() async {
    final profiles = await widget.profiles.load();
    if (mounted) setState(() => _savedProfiles.addAll(profiles));
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        _buildPremiumCard(),
        const SizedBox(height: 24),
        _section(L10n.tr('settings'), [
          _buildLanguageSelector(),
        ]),
        const SizedBox(height: 24),
        _section(L10n.tr('export'), [
          _button(L10n.tr('settingsExport'), Icons.upload_file, _exportSettings),
          _button(L10n.tr('settingsImport'), Icons.download, _importSettings),
          _button(L10n.tr('profilesExport'), Icons.upload_file, _exportProfiles),
          _button(L10n.tr('profilesImport'), Icons.download, _importProfiles),
          _button(L10n.tr('privacyPolicy'), Icons.privacy_tip, () {
            Navigator.push(context, MaterialPageRoute(builder: (_) => PrivacyScreen(appName: widget.appName)));
          }),
          _button(L10n.tr('aboutOpenSource'), Icons.info_outline, () {
            Navigator.push(context, MaterialPageRoute(builder: (_) => AboutOpenSourceScreen(appName: widget.appName)));
          }),
        ]),
        if (_savedProfiles.isNotEmpty) ...[
          const SizedBox(height: 24),
          _section('${L10n.tr('savedProfiles')} (${_savedProfiles.length})', [
            ..._savedProfiles.map((p) => ListTile(
              dense: true,
              leading: const Icon(Icons.bookmark, color: Color(0xFF58A6FF), size: 20),
              title: Text(p.name, style: const TextStyle(color: Colors.white, fontSize: 14)),
              subtitle: Text('${p.toolId} / ${p.variantId}', style: const TextStyle(color: Color(0xFF8B949E), fontSize: 11)),
              trailing: IconButton(
                icon: const Icon(Icons.delete_outline, color: Color(0xFFDA3633), size: 18),
                onPressed: () async {
                  await widget.profiles.delete(p.id);
                  if (mounted) setState(() => _savedProfiles.removeWhere((x) => x.id == p.id));
                },
              ),
            )),
          ]),
        ],
      ]),
    );
  }

  Widget _buildLanguageSelector() {
    return ListTile(
      leading: const Icon(Icons.language, color: Color(0xFF58A6FF), size: 20),
      title: Text(L10n.tr('language'), style: const TextStyle(color: Colors.white, fontSize: 14)),
      subtitle: Text(L10n.localeNames[L10n.currentLocale] ?? L10n.currentLocale, style: const TextStyle(color: Color(0xFF8B949E), fontSize: 12)),
      trailing: const Icon(Icons.chevron_right, color: Color(0xFF8B949E), size: 20),
      onTap: () async {
        final selected = await Navigator.push<String>(
          context,
          MaterialPageRoute(builder: (_) => const LanguageSelector()),
        );
        if (selected != null && mounted) {
          setState(() {});
        }
      },
    );
  }

  Widget _buildPremiumCard() {
    return FutureBuilder<SubscriptionTier>(
      future: PremiumService.getTier(),
      builder: (ctx, snap) {
        final tier = snap.data ?? SubscriptionTier.free;
        return Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            gradient: tier.isPremium
                ? const LinearGradient(colors: [Color(0xFF1a1a2e), Color(0xFF16213e)])
                : const LinearGradient(colors: [Color(0xFF1F2937), Color(0xFF161B22)]),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: tier.isPremium
                  ? const Color(0xFFE6B91E).withValues(alpha: 0.3)
                  : const Color(0xFF30363D),
            ),
          ),
          child: Column(children: [
            Row(children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: tier.isPremium
                      ? const Color(0xFFE6B91E).withValues(alpha: 0.15)
                      : const Color(0xFF30363D).withValues(alpha: 0.3),
                ),
                child: Icon(
                  tier.isPremium ? Icons.workspace_premium : Icons.star_border,
                  color: tier.isPremium ? const Color(0xFFE6B91E) : const Color(0xFF8B949E),
                  size: 24,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(
                    tier.isPremium ? L10n.tr('premiumActive') : L10n.tr('premium'),
                    style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    tier.isPremium ? L10n.tr('unlimitedUsage') : L10n.tr('upgradeToPremium'),
                    style: TextStyle(color: Colors.grey[400], fontSize: 12),
                  ),
                ]),
              ),
              if (!tier.isPremium)
                ElevatedButton(
                  onPressed: () async {
                    final res = await Navigator.push<bool>(
                      context,
                      MaterialPageRoute(builder: (_) => PremiumScreen(appName: widget.appName)),
                    );
                    if (res == true && mounted) setState(() {});
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFFE6B91E),
                    foregroundColor: Colors.black,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                  ),
                  child: Text(L10n.tr('upgradeNow'), style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
                ),
            ]),
          ]),
        );
      },
    );
  }

  Widget _section(String title, List<Widget> children) {
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(title, style: TextStyle(color: Colors.grey[500], fontSize: 12, fontWeight: FontWeight.w600)),
      const SizedBox(height: 8),
      Container(
        decoration: BoxDecoration(
          color: const Color(0xFF161B22),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: const Color(0xFF30363D)),
        ),
        child: Column(children: children),
      ),
    ]);
  }

  Widget _button(String title, IconData icon, VoidCallback onTap) {
    return ListTile(
      leading: Icon(icon, color: const Color(0xFF58A6FF), size: 20),
      title: Text(title, style: const TextStyle(color: Colors.white, fontSize: 14)),
      trailing: const Icon(Icons.chevron_right, color: Color(0xFF8B949E), size: 20),
      onTap: onTap,
    );
  }

  Future<void> _exportSettings() async {
    final json = await widget.prefs.exportSettings();
    final dir = await getApplicationDocumentsDirectory();
    final file = File('${dir.path}/hucrem_settings_${DateTime.now().millisecondsSinceEpoch}.json');
    await file.writeAsString(json);
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('${L10n.tr("save")}: ${file.path}')));
    }
  }

  Future<void> _importSettings() async {
    final result = await FilePicker.platform.pickFiles(type: FileType.custom, allowedExtensions: ['json']);
    if (result != null && result.files.single.path != null) {
      final file = File(result.files.single.path!);
      final content = await file.readAsString();
      await widget.prefs.importSettings(content);
      final updated = await widget.prefs.load();
      widget.onChanged(updated);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(L10n.tr('completed'))));
      }
    }
  }

  Future<void> _exportProfiles() async {
    final json = await widget.profiles.export();
    final dir = await getApplicationDocumentsDirectory();
    final file = File('${dir.path}/hucrem_profiles_${DateTime.now().millisecondsSinceEpoch}.json');
    await file.writeAsString(json);
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('${L10n.tr("save")}: ${file.path}')));
    }
  }

  Future<void> _importProfiles() async {
    final result = await FilePicker.platform.pickFiles(type: FileType.custom, allowedExtensions: ['json']);
    if (result != null && result.files.single.path != null) {
      final file = File(result.files.single.path!);
      final content = await file.readAsString();
      await widget.profiles.importProfiles(content);
      await _loadProfiles();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(L10n.tr('completed'))));
      }
    }
  }
}
