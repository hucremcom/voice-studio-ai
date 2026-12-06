import 'package:flutter/material.dart';
import '../l10n/l10n.dart';

class LanguageSelector extends StatelessWidget {
  const LanguageSelector({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0D1117),
      appBar: AppBar(
        backgroundColor: const Color(0xFF161B22),
        elevation: 0,
        title: Text(L10n.tr('language'), style: const TextStyle(color: Colors.white)),
        leading: IconButton(
          icon: const Icon(Icons.close, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: L10n.supportedLocales.map((code) {
          final active = code == L10n.currentLocale;
          return Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: InkWell(
              onTap: () async {
                await L10n.setLocale(code);
                if (context.mounted) Navigator.pop(context, code);
              },
              borderRadius: BorderRadius.circular(12),
              child: Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: active ? const Color(0xFF1F2937) : const Color(0xFF161B22),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: active ? const Color(0xFF58A6FF) : const Color(0xFF30363D)),
                ),
                child: Row(children: [
                  Text(_flagFor(code), style: const TextStyle(fontSize: 24)),
                  const SizedBox(width: 14),
                  Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(L10n.localeNames[code] ?? code, style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w500)),
                    Text(code.toUpperCase(), style: const TextStyle(color: Color(0xFF8B949E), fontSize: 12)),
                  ])),
                  if (active) const Icon(Icons.check_circle, color: Color(0xFF238636), size: 22),
                ]),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  String _flagFor(String code) {
    switch (code) {
      case 'tr': return '🇹🇷';
      case 'en': return '🇬🇧';
      case 'ar': return '🇸🇦';
      case 'de': return '🇩🇪';
      case 'fr': return '🇫🇷';
      case 'ru': return '🇷🇺';
      default: return '🌐';
    }
  }
}
