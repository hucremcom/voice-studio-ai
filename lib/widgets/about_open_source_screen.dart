import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../l10n/l10n.dart';

class AboutOpenSourceScreen extends StatelessWidget {
  static const String sourceRepositoryUrl = 'https://github.com/hucremcom/voice-studio-ai';

  final String appName;

  const AboutOpenSourceScreen({
    super.key,
    this.appName = 'Voice Studio AI',
  });

  Future<void> _copySourceUrl(BuildContext context) async {
    await Clipboard.setData(const ClipboardData(text: sourceRepositoryUrl));
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(L10n.tr('sourceUrlCopied'))),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0D1117),
      appBar: AppBar(
        backgroundColor: const Color(0xFF161B22),
        elevation: 0,
        title: Text(
          L10n.tr('aboutOpenSource'),
          style: const TextStyle(color: Colors.white),
        ),
        leading: IconButton(
          icon: const Icon(Icons.close, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              appName,
              style: const TextStyle(
                color: Color(0xFF58A6FF),
                fontSize: 22,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 16),
            _card(
              title: L10n.tr('openSourceLicenseTitle'),
              child: Text(
                L10n.tr('openSourceGplNotice'),
                style: const TextStyle(
                  color: Color(0xFFC9D1D9),
                  fontSize: 13,
                  height: 1.5,
                ),
              ),
            ),
            const SizedBox(height: 16),
            _card(
              title: L10n.tr('sourceCodeTitle'),
              child: InkWell(
                key: const Key('source_url_tile'),
                onTap: () => _copySourceUrl(context),
                borderRadius: BorderRadius.circular(10),
                child: Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: const Color(0xFF0D1117),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: const Color(0xFF30363D)),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.code, color: Color(0xFF58A6FF), size: 20),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              sourceRepositoryUrl,
                              style: TextStyle(
                                color: Color(0xFF58A6FF),
                                fontSize: 13,
                                decoration: TextDecoration.underline,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              L10n.tr('sourceCodeTapHint'),
                              style: const TextStyle(
                                color: Color(0xFF8B949E),
                                fontSize: 11,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      const Icon(Icons.copy, color: Color(0xFF8B949E), size: 18),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: 16),
            _card(
              title: L10n.tr('voiceModelsLicensesTitle'),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _licenseItem('Fahrettin', L10n.tr('voiceFahrettinDesc')),
                  _licenseItem('LJSpeech', L10n.tr('voiceLjspeechDesc')),
                  _licenseItem(
                    'Alba',
                    L10n.tr('voiceAlbaDesc'),
                    extraNote: L10n.tr('voiceAlbaAttribution'),
                  ),
                  _licenseItem('Thorsten', L10n.tr('voiceThorstenDesc')),
                  const Divider(color: Color(0xFF30363D), height: 20),
                  _licenseItem('eSpeak NG', L10n.tr('espeakNgDesc')),
                  _licenseItem('sherpa-onnx', L10n.tr('sherpaOnnxDesc')),
                ],
              ),
            ),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }

  Widget _card({required String title, required Widget child}) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF161B22),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFF30363D)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 15,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 10),
          child,
        ],
      ),
    );
  }

  Widget _licenseItem(String name, String details, {String? extraNote}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            name,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 13,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            details,
            style: const TextStyle(
              color: Color(0xFFC9D1D9),
              fontSize: 12,
              height: 1.4,
            ),
          ),
          if (extraNote != null) ...[
            const SizedBox(height: 2),
            Text(
              extraNote,
              style: const TextStyle(
                color: Color(0xFF8B949E),
                fontSize: 11,
                height: 1.35,
              ),
            ),
          ],
        ],
      ),
    );
  }
}
