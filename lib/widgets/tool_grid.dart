import '../l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../models/tool_contract.dart';

class ToolGrid extends StatelessWidget {
  final List<ToolCategory> categories;
  final String Function(String) localize;
  final void Function(ToolContract tool, ToolVariant variant) onToolTap;
  final String? activeToolId;

  const ToolGrid({
    super.key,
    required this.categories,
    required this.localize,
    required this.onToolTap,
    this.activeToolId,
  });

  @override
  Widget build(BuildContext context) {
    return ListView.builder(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      itemCount: categories.length,
      itemBuilder: (ctx, i) {
        final cat = categories[i];
        final prevCat = i > 0 ? categories[i - 1] : null;
        final showHeader = prevCat == null || localize(cat.label) != localize(prevCat.label);
        return _buildCategory(context, cat, showHeader: showHeader);
      },
    );
  }

  Widget _buildCategory(BuildContext context, ToolCategory cat, {bool showHeader = true}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (showHeader)
          Padding(
            padding: const EdgeInsets.only(bottom: 12, top: 8),
            child: Row(
              children: [
                Icon(_iconFor(cat.icon), color: const Color(0xFF58A6FF), size: 22),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    localize(cat.label),
                    style: const TextStyle(color: Colors.white, fontSize: 17, fontWeight: FontWeight.bold),
                  ),
                ),
              ],
            ),
          ),
        ...cat.tools.map((t) => _buildToolCard(context, t)),
        const SizedBox(height: 12),
      ],
    );
  }

  Widget _buildToolCard(BuildContext context, ToolContract tool) {
    final active = tool.id == activeToolId;
    final hasCrossLinks = tool.crossLinks.isNotEmpty;
    final req = _requirementFor(tool);

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: InkWell(
        onTap: () => onToolTap(tool, tool.defaultVariant),
        borderRadius: BorderRadius.circular(14),
        child: Container(
          constraints: const BoxConstraints(minHeight: 76),
          decoration: BoxDecoration(
            color: active ? const Color(0xFF1F2937) : const Color(0xFF161B22),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: active ? const Color(0xFF58A6FF) : const Color(0xFF30363D), width: 1.2),
          ),
          padding: const EdgeInsets.all(14),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: const Color(0xFF1F2937),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: const Color(0xFF30363D)),
                ),
                child: Icon(_iconFor(tool.icon), color: const Color(0xFF58A6FF), size: 24),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            localize(tool.label),
                            style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w600),
                          ),
                        ),
                      ],
                    ),
                    if (hasCrossLinks) ...[
                      const SizedBox(height: 4),
                      GestureDetector(
                        onTap: () => _showCrossLinks(context, tool),
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                          decoration: BoxDecoration(
                            color: const Color(0xFF1F2937),
                            borderRadius: BorderRadius.circular(6),
                            border: Border.all(color: const Color(0xFF30363D)),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Text('🔗', style: TextStyle(fontSize: 11)),
                              const SizedBox(width: 4),
                              Text(
                                '${tool.crossLinks.length}',
                                style: const TextStyle(color: Color(0xFF58A6FF), fontSize: 11, fontWeight: FontWeight.bold),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                    if (tool.description.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(
                        localize(tool.description),
                        style: const TextStyle(color: Color(0xFFC9D1D9), fontSize: 13, height: 1.3),
                        maxLines: 3,
                        softWrap: true,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                    const SizedBox(height: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: const Color(0xFF1F2937),
                        borderRadius: BorderRadius.circular(6),
                        border: Border.all(color: const Color(0xFF30363D)),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(req.icon, size: 13, color: const Color(0xFF58A6FF)),
                          const SizedBox(width: 5),
                          Flexible(
                            child: Text(
                              req.text,
                              style: const TextStyle(color: Color(0xFFC9D1D9), fontSize: 11, fontWeight: FontWeight.w500),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              if (tool.variants.length > 1)
                PopupMenuButton<ToolVariant>(
                  icon: const Icon(Icons.expand_more, color: Color(0xFFC9D1D9), size: 24),
                  constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
                  tooltip: 'Options',
                  onSelected: (v) => onToolTap(tool, v),
                  color: const Color(0xFF1F2937),
                  itemBuilder: (_) => tool.variants.map((v) => PopupMenuItem(
                    value: v,
                    child: Row(
                      children: [
                        if (v.isPremium) ...[
                          const Icon(Icons.star, color: Color(0xFFE6B91E), size: 16),
                          const SizedBox(width: 6),
                        ],
                        Text(localize(v.label), style: const TextStyle(color: Colors.white, fontSize: 14)),
                      ],
                    ),
                  )).toList(),
                ),
              const Padding(
                padding: EdgeInsets.only(left: 4),
                child: Icon(Icons.chevron_right, color: Color(0xFF58A6FF), size: 22),
              ),
            ],
          ),
        ),
      ),
    );
  }

  _InputRequirement _requirementFor(ToolContract tool) {
    final isTr = L10n.currentLocale == 'tr';
    if (tool.acceptsFile) {
      return _InputRequirement(
        Icons.attach_file,
        isTr ? 'Dosya seçin' : 'Pick a file',
      );
    }
    if (tool.acceptsUrl) {
      return _InputRequirement(
        Icons.link,
        isTr ? 'Bağlantı girin' : 'Paste link',
      );
    }
    if (tool.acceptsText) {
      return _InputRequirement(
        Icons.edit_note,
        isTr ? 'Metin girin' : 'Enter text',
      );
    }
    return _InputRequirement(
      Icons.touch_app,
      isTr ? 'Hızlı çalıştır' : 'Quick run',
    );
  }

  void _showCrossLinks(BuildContext context, ToolContract tool) {
    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF1F2937),
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.link, color: Color(0xFF58A6FF), size: 22),
                const SizedBox(width: 10),
                Text(
                  L10n.tr('crossLinks'),
                  style: const TextStyle(color: Colors.white, fontSize: 17, fontWeight: FontWeight.bold),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              L10n.tr('crossLinksHint'),
              style: const TextStyle(color: Color(0xFFC9D1D9), fontSize: 13),
            ),
            const SizedBox(height: 16),
            ...tool.crossLinks.entries.map((e) => Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: InkWell(
                onTap: () {
                  Clipboard.setData(ClipboardData(text: 'com.hucrem.${e.key}://${tool.id}'));
                  Navigator.pop(ctx);
                  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(L10n.tr('appNameCopied'))));
                },
                borderRadius: BorderRadius.circular(12),
                child: Container(
                  constraints: const BoxConstraints(minHeight: 48),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: const Color(0xFF0D1117),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: const Color(0xFF30363D)),
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 36,
                        height: 36,
                        decoration: BoxDecoration(color: const Color(0xFF161B22), borderRadius: BorderRadius.circular(8)),
                        child: const Icon(Icons.open_in_new, color: Color(0xFF58A6FF), size: 18),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(_appTitleFor(e.key), style: const TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.w600)),
                            Text(L10n.tr(e.value), style: const TextStyle(color: Color(0xFFC9D1D9), fontSize: 12)),
                          ],
                        ),
                      ),
                      const Icon(Icons.copy, color: Color(0xFF58A6FF), size: 18),
                    ],
                  ),
                ),
              ),
            )),
          ],
        ),
      ),
    );
  }

  IconData _iconFor(String name) {
    switch (name) {
      case 'mic': return Icons.mic;
      case 'translate': return Icons.translate;
      case 'image': return Icons.image;
      case 'video': return Icons.videocam;
      case 'audio': return Icons.audiotrack;
      case 'edit': return Icons.edit_note;
      case 'content_cut': return Icons.content_cut;
      case 'smart_toy': return Icons.smart_toy;
      case 'visibility': return Icons.visibility;
      case 'description': return Icons.description;
      case 'slideshow': return Icons.slideshow;
      case 'record_voice_over': return Icons.record_voice_over;
      case 'download': return Icons.download;
      case 'cleaning_services': return Icons.cleaning_services;
      case 'account_tree': return Icons.account_tree;
      default: return Icons.auto_awesome;
    }
  }
}

class _InputRequirement {
  final IconData icon;
  final String text;
  const _InputRequirement(this.icon, this.text);
}

String _appTitleFor(String key) {
  const map = {
    'agent': 'Agent AI', 'clean': 'Clean Audio AI', 'clone': 'Voice Studio AI',
    'course': 'Learna AI', 'document': 'Document AI', 'downloader': 'Video AI',
    'dub': 'Voiceover AI', 'goverment': 'Gov Letter AI', 'image': 'Image Maker AI',
    'llm': 'Writer AI', 'media': 'Media Tools AI', 'ocr': 'OCR AI',
    'pdf': 'PDF Toolkit AI', 'pipeline': 'Pipeline AI', 'receipt': 'Receipt AI',
    'resume': 'Resume AI', 'shorts': 'Shorts Maker AI', 'slideshow': 'Slideshow AI',
    'transcribe': 'Transcribe AI', 'tts': 'VoiceCast AI', 'vision': 'Vision AI',
  };
  return map[key] ?? key;
}
