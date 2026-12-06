import '../l10n/l10n.dart';
import '../models/tool_contract.dart';

class AppTools {
  static List<ToolCategory> get categories => [
    ToolCategory(
      id: 'voice',
      label: L10n.currentLocale == 'tr' ? 'Ses Stüdyosu' : 'Voice Studio',
      icon: 'record_voice_over',
      tools: [
        ToolContract(
          id: 'offline_voice',
          label: L10n.currentLocale == 'tr' ? 'Çevrimdışı Ses Stüdyosu' : 'Offline Voice Studio',
          description: L10n.currentLocale == 'tr'
              ? 'İnternet bağlantısı olmadan cihaz üzerinde yüksek kaliteli ses sentezleyin'
              : 'Synthesize high quality speech directly on your device without internet connection',
          icon: 'record_voice_over',
          category: 'voice',
          variants: [
            ToolVariant(
              id: 'tr_fahrettin',
              label: L10n.currentLocale == 'tr' ? 'Türkçe (Fahrettin)' : 'Turkish (Fahrettin)',
              defaultParams: {'voice': 'tr_TR-fahrettin-medium', 'lang': 'tr'},
            ),
            ToolVariant(
              id: 'en_ljspeech',
              label: L10n.currentLocale == 'tr' ? 'İngilizce ABD (LJSpeech)' : 'English US (LJSpeech)',
              defaultParams: {'voice': 'en_US-ljspeech-medium', 'lang': 'en'},
            ),
            ToolVariant(
              id: 'en_alba',
              label: L10n.currentLocale == 'tr' ? 'İngilizce BK (Alba)' : 'English UK (Alba)',
              defaultParams: {'voice': 'en_GB-alba-medium', 'lang': 'en'},
            ),
            ToolVariant(
              id: 'de_thorsten',
              label: L10n.currentLocale == 'tr' ? 'Almanca (Thorsten)' : 'German (Thorsten)',
              defaultParams: {'voice': 'de_DE-thorsten-low', 'lang': 'de'},
            ),
          ],
          acceptsFile: false,
          acceptsText: true,
          producesFile: true,
          crossLinks: const {},
        ),
      ],
    ),
  ];

  static List<ToolCategory> Function() provider = () => categories;
}
