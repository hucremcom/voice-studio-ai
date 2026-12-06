import 'package:flutter/material.dart';
import '../l10n/l10n.dart';

class PrivacyScreen extends StatelessWidget {
  final String appName;
  const PrivacyScreen({super.key, this.appName = 'Hucrem'});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0D1117),
      appBar: AppBar(
        backgroundColor: const Color(0xFF161B22),
        elevation: 0,
        title: Text(L10n.tr('privacyPolicy'), style: const TextStyle(color: Colors.white)),
        leading: IconButton(
          icon: const Icon(Icons.close, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('$appName ${L10n.tr("privacyPolicy")}',
              style: const TextStyle(color: Color(0xFF58A6FF), fontSize: 22, fontWeight: FontWeight.bold)),
          const SizedBox(height: 20),
          _section(L10n.tr('privacySection1Title'), [
            L10n.tr('privacySection1Item1'),
            L10n.tr('privacySection1Item2'),
            L10n.tr('privacySection1Item3'),
          ]),
          _section(L10n.tr('privacySection2Title'), [
            L10n.tr('privacySection2Item1'),
            L10n.tr('privacySection2Item2'),
            L10n.tr('privacySection2Item3'),
          ]),
          _section(L10n.tr('privacySection3Title'), [
            L10n.tr('privacySection3Item1'),
            L10n.tr('privacySection3Item2'),
            L10n.tr('privacySection3Item3'),
          ]),
          _section(L10n.tr('privacySection4Title'), [
            L10n.tr('privacySection4Item1'),
            L10n.tr('privacySection4Item2'),
          ]),
          _section(L10n.tr('privacySection5Title'), [
            L10n.tr('privacySection5Item1'),
            L10n.tr('privacySection5Item2'),
            L10n.tr('privacySection5Item3'),
          ]),
          _section(L10n.tr('privacySection6Title'), [
            L10n.tr('privacySection6Item1'),
            L10n.tr('privacySection6Item2'),
            L10n.tr('privacySection6Item3'),
          ]),
          const SizedBox(height: 20),
          Center(
            child: Text(L10n.tr('privacyContact'), style: TextStyle(color: Colors.grey[600], fontSize: 12)),
          ),
          const SizedBox(height: 30),
        ]),
      ),
    );
  }

  Widget _section(String title, List<String> items) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 20),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(title, style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w600)),
        const SizedBox(height: 8),
        ...items.map((item) => Padding(
          padding: const EdgeInsets.only(bottom: 6, left: 12),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text('• ', style: TextStyle(color: Color(0xFF58A6FF), fontSize: 14)),
            Expanded(child: Text(item, style: const TextStyle(color: Color(0xFFC9D1D9), fontSize: 13, height: 1.4))),
          ]),
        )),
      ]),
    );
  }
}
