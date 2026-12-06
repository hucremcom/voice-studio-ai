import 'package:flutter/material.dart';
import '../l10n/l10n.dart';

class AIComplianceScaffold extends StatelessWidget {
  final AppBar appBar;
  final Widget body;
  final Widget? bottomNavigationBar;

  const AIComplianceScaffold({
    super.key, required this.appBar, required this.body, this.bottomNavigationBar,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0D1117),
      appBar: appBar,
      body: body,
      bottomNavigationBar: bottomNavigationBar,
    );
  }
}

class AICompliance {
  static void showContentPolicy(BuildContext context) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF1F2937),
        title: Text(L10n.tr('contentPolicy'), style: const TextStyle(color: Colors.white)),
        content: Text(
          L10n.tr('contentPolicyDesc'),
          style: const TextStyle(color: Color(0xFF8B949E)),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(L10n.tr('ok'), style: const TextStyle(color: Color(0xFF58A6FF))),
          ),
        ],
      ),
    );
  }

  static Widget reportButton(BuildContext context) {
    return const SizedBox.shrink();
  }
}
