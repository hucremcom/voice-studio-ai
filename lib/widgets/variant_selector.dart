import 'package:flutter/material.dart';
import '../models/tool_contract.dart';
import '../l10n/l10n.dart';

class VariantSelector extends StatelessWidget {
  final ToolContract tool;
  final ToolVariant selectedVariant;
  final Map<String, dynamic> params;
  final ValueChanged<ToolVariant> onVariantChanged;
  final ValueChanged<Map<String, dynamic>> onParamsChanged;

  const VariantSelector({
    super.key,
    required this.tool,
    required this.selectedVariant,
    required this.params,
    required this.onVariantChanged,
    required this.onParamsChanged,
  });

  @override
  Widget build(BuildContext context) {
    if (tool.variants.isEmpty) return const SizedBox.shrink();

    final selected = tool.variants.firstWhere(
      (v) => v.id == selectedVariant.id,
      orElse: () => tool.defaultVariant,
    );

    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      if (tool.variants.length > 1) ...[
        Text(L10n.tr('choosePlan'), style: const TextStyle(color: Color(0xFF8B949E), fontSize: 12, fontWeight: FontWeight.w600)),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: tool.variants.map((v) {
            final isSel = v.id == selected.id;
            return ChoiceChip(
              label: Row(mainAxisSize: MainAxisSize.min, children: [
                if (v.isPremium) const Icon(Icons.star, color: Color(0xFFE6B91E), size: 14),
                if (v.isPremium) const SizedBox(width: 4),
                Text(L10n.tr(v.label), style: TextStyle(color: isSel ? Colors.white : const Color(0xFF8B949E), fontSize: 12)),
              ]),
              selected: isSel,
              selectedColor: const Color(0xFF58A6FF).withValues(alpha: 0.2),
              backgroundColor: const Color(0xFF1F2937),
              side: BorderSide(color: isSel ? const Color(0xFF58A6FF) : const Color(0xFF30363D)),
              onSelected: (_) => onVariantChanged(v),
            );
          }).toList(),
        ),
        const SizedBox(height: 16),
      ],
      if (tool.variants.length <= 1 && selected.description.isNotEmpty) ...[
        Text(selected.description, style: const TextStyle(color: Color(0xFF8B949E), fontSize: 12)),
        const SizedBox(height: 12),
      ],
      ...selected.defaultParams.entries.map((e) => _buildParam(e.key, e.value)),
    ]);
  }

  Widget _buildParam(String key, dynamic value) {
    if (value is bool) {
      return Container(
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
        decoration: BoxDecoration(color: const Color(0xFF1F2937), borderRadius: BorderRadius.circular(10)),
        child: Row(children: [
          Expanded(child: Text(_label(key), style: const TextStyle(color: Colors.white, fontSize: 13))),
          Switch(
            value: params[key] as bool? ?? value,
            activeThumbColor: const Color(0xFF58A6FF),
            activeTrackColor: const Color(0xFF238636),
            onChanged: (v) => onParamsChanged({...params, key: v}),
          ),
        ]),
      );
    }
    if (value is num) {
      final doubleVal = (params[key] as num? ?? value).toDouble();
      return Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('${_label(key)}: ${doubleVal.toStringAsFixed(1)}', style: const TextStyle(color: Color(0xFF8B949E), fontSize: 12)),
          Slider(
            value: doubleVal, min: 0, max: 1, divisions: 20,
            activeColor: const Color(0xFF58A6FF), inactiveColor: const Color(0xFF30363D),
            onChanged: (v) => onParamsChanged({...params, key: v}),
          ),
        ]),
      );
    }
    if (value is String && (value == 'low' || value == 'medium' || value == 'high')) {
      return Container(
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(color: const Color(0xFF1F2937), borderRadius: BorderRadius.circular(10)),
        child: Row(children: [
          Text(_label(key), style: const TextStyle(color: Colors.white, fontSize: 13)),
          const Spacer(),
          ...['low', 'medium', 'high'].map((opt) {
            final cur = params[key] as String? ?? value;
            final isSel = cur == opt;
            return GestureDetector(
              onTap: () => onParamsChanged({...params, key: opt}),
              child: Container(
                margin: const EdgeInsets.only(left: 6),
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: isSel ? const Color(0xFF58A6FF) : const Color(0xFF161B22),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(opt, style: TextStyle(color: isSel ? Colors.black : Colors.white, fontSize: 11, fontWeight: FontWeight.w600)),
              ),
            );
          }),
        ]),
      );
    }
    return const SizedBox.shrink();
  }

  String _label(String key) {
    return L10n.tr(key);
  }
}
