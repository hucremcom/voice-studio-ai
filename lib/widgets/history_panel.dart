import 'package:flutter/material.dart';
import '../models/tool_contract.dart';
import '../core/history_service.dart';
import '../l10n/l10n.dart';

class HistoryPanel extends StatefulWidget {
  final HistoryService history;
  final String? toolFilter;
  final void Function(HistoryEntry entry) onTap;
  final void Function(HistoryEntry entry)? onRetry;
  final VoidCallback? onExploreTools;

  const HistoryPanel({
    super.key,
    required this.history,
    this.toolFilter,
    required this.onTap,
    this.onRetry,
    this.onExploreTools,
  });

  @override
  State<HistoryPanel> createState() => _HistoryPanelState();
}

class _HistoryPanelState extends State<HistoryPanel> {
  List<HistoryEntry> _entries = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didUpdateWidget(covariant HistoryPanel old) {
    super.didUpdateWidget(old);
    if (widget.toolFilter != old.toolFilter) _load();
  }

  Future<void> _load() async {
    final entries = widget.toolFilter != null
        ? await widget.history.getEntriesForTool(widget.toolFilter!)
        : await widget.history.getEntries();
    if (mounted) setState(() => _entries = entries);
  }

  @override
  Widget build(BuildContext context) {
    if (_entries.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 32),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 72,
                height: 72,
                decoration: BoxDecoration(
                  color: const Color(0xFF1F2937),
                  shape: BoxShape.circle,
                  border: Border.all(color: const Color(0xFF58A6FF).withValues(alpha: 0.3)),
                ),
                child: const Icon(Icons.history_rounded, size: 36, color: Color(0xFF58A6FF)),
              ),
              const SizedBox(height: 16),
              Text(
                L10n.tr('noHistory'),
                style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              Text(
                L10n.currentLocale == 'tr'
                    ? 'Kullandığınız araçların sonuçları daha sonra tekrar bakabilmeniz için burada listelenir.'
                    : 'Tools you use will save their outputs here for quick reference.',
                textAlign: TextAlign.center,
                style: const TextStyle(color: Color(0xFFC9D1D9), fontSize: 14, height: 1.4),
              ),
              const SizedBox(height: 24),
              SizedBox(
                height: 48,
                child: ElevatedButton.icon(
                  onPressed: widget.onExploreTools,
                  icon: const Icon(Icons.auto_awesome, size: 18),
                  label: Text(
                    L10n.currentLocale == 'tr' ? 'Bir Araç Dene' : 'Try a tool',
                    style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF58A6FF),
                    foregroundColor: Colors.black,
                    minimumSize: const Size(160, 48),
                    padding: const EdgeInsets.symmetric(horizontal: 24),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _load,
      color: const Color(0xFF58A6FF),
      backgroundColor: const Color(0xFF0D1117),
      child: ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: _entries.length + 1,
        itemBuilder: (ctx, i) {
          if (i == 0) {
            return Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    '${L10n.tr("history")} (${_entries.length})',
                    style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w600),
                  ),
                  TextButton.icon(
                    onPressed: () async {
                      await widget.history.clear();
                      if (mounted) setState(() => _entries.clear());
                    },
                    icon: const Icon(Icons.delete_sweep, size: 18),
                    label: Text(L10n.tr('clear'), style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500)),
                    style: TextButton.styleFrom(
                      foregroundColor: const Color(0xFFDA3633),
                      minimumSize: const Size(48, 48),
                    ),
                  ),
                ],
              ),
            );
          }
          final entry = _entries[i - 1];
          return _buildEntry(entry);
        },
      ),
    );
  }

  Widget _buildEntry(HistoryEntry entry) {
    final age = DateTime.now().difference(entry.createdAt);
    final ageStr = age.inMinutes < 1
        ? L10n.tr('justNow')
        : age.inMinutes < 60
            ? L10n.tr('minutesAgo', {'m': '${age.inMinutes}'})
            : age.inHours < 24
                ? L10n.tr('hoursAgo', {'h': '${age.inHours}'})
                : L10n.tr('daysAgo', {'d': '${age.inDays}'});

    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: InkWell(
        onTap: () => widget.onTap(entry),
        borderRadius: BorderRadius.circular(12),
        child: Container(
          constraints: const BoxConstraints(minHeight: 64),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: const Color(0xFF161B22),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: const Color(0xFF30363D)),
          ),
          child: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(color: const Color(0xFF1F2937), borderRadius: BorderRadius.circular(10)),
                child: Icon(
                  Icons.check_circle,
                  color: entry.filePath != null ? const Color(0xFF238636) : const Color(0xFF58A6FF),
                  size: 20,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      entry.inputLabel,
                      style: const TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.w500),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        Text(
                          entry.toolId,
                          style: const TextStyle(color: Color(0xFF58A6FF), fontSize: 12, fontWeight: FontWeight.w500),
                        ),
                        if (entry.variantId != 'default') ...[
                          const Text(' / ', style: TextStyle(color: Color(0xFF8B949E), fontSize: 12)),
                          Text(entry.variantId, style: const TextStyle(color: Color(0xFFC9D1D9), fontSize: 12)),
                        ],
                        const Spacer(),
                        Text(ageStr, style: const TextStyle(color: Color(0xFFC9D1D9), fontSize: 12)),
                      ],
                    ),
                  ],
                ),
              ),
              if (widget.onRetry != null)
                IconButton(
                  icon: const Icon(Icons.replay, color: Color(0xFF58A6FF), size: 20),
                  constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
                  tooltip: L10n.tr('retry'),
                  onPressed: () => widget.onRetry!(entry),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
