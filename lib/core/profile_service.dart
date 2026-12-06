import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/tool_contract.dart';

class ProfileService {
  static const _key = 'hucrem_profiles';

  Future<List<ToolProfile>> load() async {
    final prefs = await SharedPreferences.getInstance();
    final list = prefs.getStringList(_key) ?? [];
    return list.map((s) => ToolProfile.fromJson(jsonDecode(s) as Map<String, dynamic>)).toList();
  }

  Future<void> save(ToolProfile profile) async {
    final prefs = await SharedPreferences.getInstance();
    final list = await load();
    final idx = list.indexWhere((p) => p.id == profile.id);
    if (idx >= 0) {
      list[idx] = profile;
    } else {
      list.add(profile);
    }
    await prefs.setStringList(_key, list.map((p) => jsonEncode(p.toJson())).toList());
  }

  Future<void> delete(String id) async {
    final prefs = await SharedPreferences.getInstance();
    final list = await load();
    list.removeWhere((p) => p.id == id);
    await prefs.setStringList(_key, list.map((p) => jsonEncode(p.toJson())).toList());
  }

  Future<String> export() async {
    final list = await load();
    return const JsonEncoder.withIndent('  ').convert(list.map((p) => p.toJson()).toList());
  }

  Future<void> importProfiles(String jsonStr) async {
    final list = (jsonDecode(jsonStr) as List).map((e) => ToolProfile.fromJson(e as Map<String, dynamic>)).toList();
    for (final p in list) {
      await save(p);
    }
  }
}
