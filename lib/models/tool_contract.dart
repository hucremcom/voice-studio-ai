import 'dart:convert';

class ToolVariant {
  final String id;
  final String label;
  final String description;
  final Map<String, dynamic> defaultParams;
  final bool isPremium;

  const ToolVariant({
    required this.id,
    required this.label,
    this.description = '',
    this.defaultParams = const {},
    this.isPremium = false,
  });

  Map<String, dynamic> toJson() => {
    'id': id, 'label': label, 'description': description,
    'defaultParams': defaultParams, 'isPremium': isPremium,
  };

  factory ToolVariant.fromJson(Map<String, dynamic> json) => ToolVariant(
    id: json['id'], label: json['label'],
    description: json['description'] ?? '',
    defaultParams: Map<String, dynamic>.from(json['defaultParams'] ?? {}),
    isPremium: json['isPremium'] ?? false,
  );
}

class ToolCategory {
  final String id;
  final String label;
  final String icon;
  final List<ToolContract> tools;

  const ToolCategory({
    required this.id, required this.label,
    this.icon = 'apps', this.tools = const [],
  });
}

class ToolContract {
  final String id;
  final String label;
  final String description;
  final String icon;
  final String category;
  final List<ToolVariant> variants;
  final bool acceptsFile;
  final bool acceptsUrl;
  final bool acceptsText;
  final bool producesFile;
  final bool producesText;
  final String? crossLink; // e.g. 'transcribe://' to open in other app
  final Map<String, String> crossLinks;

  const ToolContract({
    required this.id, required this.label,
    this.description = '', this.icon = 'auto_awesome',
    required this.category, this.variants = const [],
    this.acceptsFile = false, this.acceptsUrl = false, this.acceptsText = false,
    this.producesFile = true, this.producesText = false,
    this.crossLink,
    this.crossLinks = const {},
  });

  ToolVariant get defaultVariant => variants.isNotEmpty ? variants.first : ToolVariant(id: 'default', label: label);

  Map<String, dynamic> toJson() => {
    'id': id, 'label': label, 'description': description, 'icon': icon,
    'category': category, 'variants': variants.map((v) => v.toJson()).toList(),
    'acceptsFile': acceptsFile, 'acceptsUrl': acceptsUrl, 'acceptsText': acceptsText,
    'producesFile': producesFile, 'producesText': producesText, 'crossLink': crossLink, 'crossLinks': crossLinks,
  };
}

class HistoryEntry {
  final String id;
  final String toolId;
  final String variantId;
  final String inputLabel;
  final String outputLabel;
  final Map<String, dynamic> params;
  final DateTime createdAt;
  final String? filePath;
  final int? fileSize;

  HistoryEntry({
    required this.id, required this.toolId, required this.variantId,
    required this.inputLabel, this.outputLabel = '',
    this.params = const {}, DateTime? createdAt,
    this.filePath, this.fileSize,
  }) : createdAt = createdAt ?? DateTime.now();

  Map<String, dynamic> toJson() => {
    'id': id, 'toolId': toolId, 'variantId': variantId,
    'inputLabel': inputLabel, 'outputLabel': outputLabel,
    'params': params, 'createdAt': createdAt.toIso8601String(),
    'filePath': filePath, 'fileSize': fileSize,
  };

  factory HistoryEntry.fromJson(Map<String, dynamic> json) => HistoryEntry(
    id: json['id'], toolId: json['toolId'], variantId: json['variantId'],
    inputLabel: json['inputLabel'], outputLabel: json['outputLabel'] ?? '',
    params: Map<String, dynamic>.from(json['params'] ?? {}),
    createdAt: DateTime.parse(json['createdAt']),
    filePath: json['filePath'], fileSize: json['fileSize'],
  );
}

class ToolProfile {
  final String id;
  final String name;
  final String toolId;
  final String variantId;
  final Map<String, dynamic> params;
  final DateTime createdAt;

  ToolProfile({
    required this.id, required this.name, required this.toolId,
    required this.variantId, this.params = const {}, DateTime? createdAt,
  }) : createdAt = createdAt ?? DateTime.now();

  Map<String, dynamic> toJson() => {
    'id': id, 'name': name, 'toolId': toolId, 'variantId': variantId,
    'params': params, 'createdAt': createdAt.toIso8601String(),
  };

  factory ToolProfile.fromJson(Map<String, dynamic> json) => ToolProfile(
    id: json['id'], name: json['name'], toolId: json['toolId'],
    variantId: json['variantId'], params: Map<String, dynamic>.from(json['params'] ?? {}),
    createdAt: DateTime.parse(json['createdAt']),
  );
}

class UserSettings {
  final Map<String, dynamic> values;

  const UserSettings({this.values = const {}});

  String? getString(String key) => values[key]?.toString();
  int getInt(String key, [int d = 0]) => values[key] is int ? values[key] as int : int.tryParse('${values[key]}') ?? d;
  double getDouble(String key, [double d = 0]) => values[key] is double ? values[key] as double : double.tryParse('${values[key]}') ?? d;
  bool getBool(String key, [bool d = false]) => values[key] is bool ? values[key] as bool : values[key]?.toString() == 'true' || d;

  Map<String, dynamic> toJson() => values;
  factory UserSettings.fromJson(Map<String, dynamic> json) => UserSettings(values: Map.from(json));

  String exportJson() => const JsonEncoder.withIndent('  ').convert(values);
  static UserSettings importJson(String json) => UserSettings.fromJson(jsonDecode(json) as Map<String, dynamic>);
}
