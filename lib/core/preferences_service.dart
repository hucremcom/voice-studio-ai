import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/tool_contract.dart';

class PreferencesService {
  static const _key = 'hucrem_prefs';

  Future<UserSettings> load() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_key);
    if (raw != null) {
      return UserSettings.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    }
    return UserSettings(values: _defaults());
  }

  Future<void> save(UserSettings settings) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_key, jsonEncode(settings.toJson()));
  }

  Future<void> setValue(String key, dynamic value) async {
    final settings = await load();
    final map = Map<String, dynamic>.from(settings.values);
    map[key] = value;
    await save(UserSettings(values: map));
  }

  Future<String> exportSettings() async {
    final settings = await load();
    return settings.exportJson();
  }

  Future<void> importSettings(String jsonStr) async {
    final settings = UserSettings.importJson(jsonStr);
    await save(settings);
  }

  Map<String, dynamic> _defaults() => {
    'theme': 'dark',
    'language': 'tr',
    'maxHistory': 100,
    'autoSave': true,
    'notifications': true,
    'hapticFeedback': true,
  };
}
