import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/tool_contract.dart';

class HistoryService {
  static const _key = 'hucrem_history';
  static const _maxEntries = 200;
  List<HistoryEntry> _entries = [];
  bool _loaded = false;

  Future<List<HistoryEntry>> getEntries() async {
    if (!_loaded) await _load();
    return List.unmodifiable(_entries);
  }

  Future<List<HistoryEntry>> getEntriesForTool(String toolId) async {
    if (!_loaded) await _load();
    return _entries.where((e) => e.toolId == toolId).toList();
  }

  Future<void> addEntry(HistoryEntry entry) async {
    if (!_loaded) await _load();
    _entries.insert(0, entry);
    if (_entries.length > _maxEntries) _entries = _entries.sublist(0, _maxEntries);
    await _save();
  }

  Future<void> removeEntry(String id) async {
    _entries.removeWhere((e) => e.id == id);
    await _save();
  }

  Future<void> clear() async {
    _entries.clear();
    await _save();
  }

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_key);
    if (raw != null) {
      _entries = (jsonDecode(raw) as List).map((e) => HistoryEntry.fromJson(e as Map<String, dynamic>)).toList();
    }
    _loaded = true;
  }

  Future<void> _save() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_key, jsonEncode(_entries.map((e) => e.toJson()).toList()));
  }
}
