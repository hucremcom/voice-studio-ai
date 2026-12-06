import 'dart:convert';
import 'dart:io';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

typedef LocaleChangeListener = void Function();

class L10n {
  static const _key = 'hucrem_lang';
  static final Map<String, Map<String, String>> _strings = {};
  static String _currentLocale = 'en';
  static final List<LocaleChangeListener> _listeners = [];

  static const Map<String, String> _fallbackEn = {
    'tools': 'Tools',
    'history': 'History',
    'settings': 'Settings',
    'start': 'Start',
    'cancel': 'Cancel',
    'save': 'Save',
    'clear': 'Clear',
    'retry': 'Retry',
    'copy': 'Copy',
    'result': 'Result',
    'execute': 'Run',
    'processing': 'Processing...',
    'completed': 'Completed',
    'error': 'Error',
    'noHistory': 'No history yet',
    'noAds': 'No Ads',
    'remaining': 'Remaining',
    'premium': 'Premium',
    'premiumActive': 'Premium Active',
    'unlimited': 'Unlimited',
    'tryATool': 'Try a tool',
    'saveProfile': 'Save Profile',
    'profileName': 'Profile Name',
    'crossLinks': 'Linked Tools',
    'crossLinksHint': 'This tool can be used with other apps',
    'appNameCopied': 'Tool link copied to clipboard',
    'appNameCopyHint': 'Tap to copy link for other apps',
    'copiedToClipboard': 'Copied to clipboard',
    'contentPolicy': 'Content Policy',
    'contentPolicyDesc': 'This app provides AI tools. Verify results before relying on them.',
    'ok': 'OK',
    'upgradeToPremium': 'Upgrade to Premium',
    'upgradeNow': 'Upgrade Now',
    'language': 'Language',
    'export': 'Export',
    'settingsExport': 'Export Settings',
    'settingsImport': 'Import Settings',
    'profilesExport': 'Export Profiles',
    'profilesImport': 'Import Profiles',
    'privacyPolicy': 'Privacy Policy',
    'savedProfiles': 'Saved Profiles',
    'unlimitedUsage': 'Unlimited Usage',
    'choosePlan': 'Choose an Option',
    'aboutOpenSource': 'About / Open Source',
    'openSourceLicenseTitle': 'Open Source License (GPL-3.0-or-later)',
    'openSourceGplNotice': 'This application uses offline Piper TTS via sherpa-onnx (Apache-2.0) with statically linked espeak-ng, which is licensed under the GNU General Public License v3.0 (GPL-3.0). Accordingly, this app is released under GPL-3.0-or-later.',
    'sourceCodeTitle': 'Source Code',
    'sourceCodeTapHint': 'Tap to copy repository URL',
    'sourceUrlCopied': 'Source URL copied to clipboard',
    'voiceModelsLicensesTitle': 'Voice Models & Third-Party Licenses',
    'voiceFahrettinDesc': 'Turkish (tr_TR) • Nabu Casa voice-datasets • CC0 (Public Domain)',
    'voiceLjspeechDesc': 'English (en_US) • Keith Ito LJ-Speech Dataset • Public Domain (CC0)',
    'voiceAlbaDesc': 'English (en_GB) • CSTR Alba Dataset (University of Edinburgh) • CC BY 4.0',
    'voiceAlbaAttribution': 'Audio recordings and text copyright (c) The University of Edinburgh and contributors, licensed under CC BY 4.0.',
    'voiceThorstenDesc': 'German (de_DE) • Thorsten-Voice (Thorsten Müller) • CC0 (Public Domain)',
    'espeakNgDesc': 'eSpeak NG phoneme library & data • GPL-3.0+',
    'sherpaOnnxDesc': 'sherpa-onnx offline speech runtime • Apache-2.0',
  };

  static const Map<String, String> _fallbackTr = {
    'tools': 'Araçlar',
    'history': 'Geçmiş',
    'settings': 'Ayarlar',
    'start': 'Başlat',
    'cancel': 'İptal',
    'save': 'Kaydet',
    'clear': 'Temizle',
    'retry': 'Tekrar Dene',
    'copy': 'Kopyala',
    'result': 'Sonuç',
    'execute': 'Çalıştır',
    'processing': 'İşleniyor...',
    'completed': 'Tamamlandı',
    'error': 'Hata',
    'noHistory': 'Henüz geçmiş yok',
    'noAds': 'Reklamsız',
    'remaining': 'Kalan',
    'premium': 'Premium',
    'premiumActive': 'Premium Aktif',
    'unlimited': 'Sınırsız',
    'tryATool': 'Bir Araç Dene',
    'saveProfile': 'Profili Kaydet',
    'profileName': 'Profil Adı',
    'crossLinks': 'Bağlantılı Araçlar',
    'crossLinksHint': 'Bu araç diğer uygulamalarla birlikte kullanılabilir',
    'appNameCopied': 'Araç bağlantısı panoya kopyalandı',
    'appNameCopyHint': 'Diğer uygulamalar için bağlantıyı kopyalayın',
    'copiedToClipboard': 'Panoya kopyalandı',
    'contentPolicy': 'İçerik Politikası',
    'contentPolicyDesc': 'Bu uygulama yapay zeka araçları sunar. Sonuçları doğrulamadan kullanmayınız.',
    'ok': 'Tamam',
    'upgradeToPremium': 'Premium\'a Yükselt',
    'upgradeNow': 'Hemen Yükselt',
    'language': 'Dil',
    'export': 'Dışa / İçe Aktar',
    'settingsExport': 'Ayarları Dışa Aktar',
    'settingsImport': 'Ayarları İçe Aktar',
    'profilesExport': 'Profilleri Dışa Aktar',
    'profilesImport': 'Profilleri İçe Aktar',
    'privacyPolicy': 'Gizlilik Politikası',
    'savedProfiles': 'Kayıtlı Profiller',
    'unlimitedUsage': 'Sınırsız Kullanım',
    'choosePlan': 'Bir Seçenek Seçin',
    'aboutOpenSource': 'Hakkında / Açık Kaynak',
    'openSourceLicenseTitle': 'Açık Kaynak Lisansı (GPL-3.0-or-later)',
    'openSourceGplNotice': 'Bu uygulama, sherpa-onnx (Apache-2.0) aracılığıyla çevrimdışı Piper TTS ve GNU Genel Kamu Lisansı v3.0 (GPL-3.0) ile lisanslı statik bağlı espeak-ng bileşenini kullanır. Buna uygun olarak bu uygulama GPL-3.0-or-later lisansı ile yayımlanmaktadır.',
    'sourceCodeTitle': 'Kaynak Kod',
    'sourceCodeTapHint': 'Depo bağlantısını kopyalamak için dokunun',
    'sourceUrlCopied': 'Kaynak URL panoya kopyalandı',
    'voiceModelsLicensesTitle': 'Ses Modelleri ve Üçüncü Taraf Lisansları',
    'voiceFahrettinDesc': 'Türkçe (tr_TR) • Nabu Casa voice-datasets • CC0 (Kamu Malı)',
    'voiceLjspeechDesc': 'İngilizce (en_US) • Keith Ito LJ-Speech Dataset • Kamu Malı (CC0)',
    'voiceAlbaDesc': 'İngilizce (en_GB) • CSTR Alba Dataset (Edinburgh Üniversitesi) • CC BY 4.0',
    'voiceAlbaAttribution': 'Ses kayıtları ve metin telif hakkı (c) The University of Edinburgh ve katkıda bulunanlara aittir, CC BY 4.0 ile lisanslıdır.',
    'voiceThorstenDesc': 'Almanca (de_DE) • Thorsten-Voice (Thorsten Müller) • CC0 (Kamu Malı)',
    'espeakNgDesc': 'eSpeak NG fonem kütüphanesi ve verisi • GPL-3.0+',
    'sherpaOnnxDesc': 'sherpa-onnx çevrimdışı ses çalışma zamanı • Apache-2.0',
  };

  static void addListener(LocaleChangeListener l) => _listeners.add(l);
  static void removeListener(LocaleChangeListener l) => _listeners.remove(l);

  static void _notify() {
    for (final l in _listeners) {
      l();
    }
  }

  static String resolveLocale({String? savedPref, String? deviceLocale}) {
    if (savedPref != null && supportedLocales.contains(savedPref)) {
      return savedPref;
    }
    if (deviceLocale != null) {
      final code = deviceLocale.toLowerCase().split(RegExp('[-_]'))[0];
      if (supportedLocales.contains(code)) {
        return code;
      }
    }
    return 'en';
  }

  static Future<void> init() async {
    try {
      final dir = await getApplicationCacheDirectory();
      final overrideFile = File('${dir.path}/hucrem_locale.txt');
      if (await overrideFile.exists()) {
        final text = (await overrideFile.readAsString()).trim();
        if (text.isNotEmpty && supportedLocales.contains(text)) {
          _currentLocale = text;
          await loadLocale(_currentLocale);
          await overrideFile.delete();
          return;
        }
      }
    } catch (_) {}
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getString(_key);
    final sysLang = WidgetsBinding.instance.platformDispatcher.locale.languageCode;
    _currentLocale = resolveLocale(savedPref: saved, deviceLocale: sysLang);

    await loadLocale(_currentLocale);
    if (_currentLocale != 'en') {
      await loadLocale('en');
    }
    if (_currentLocale != 'tr') {
      await loadLocale('tr');
    }
  }

  static Future<void> loadLocale(String locale) async {
    try {
      final jsonStr = await rootBundle.loadString('assets/l10n/app_$locale.arb');
      final data = jsonDecode(jsonStr) as Map<String, dynamic>;
      _strings[locale] = data.map((k, v) => MapEntry(k, v.toString()));
    } catch (_) {
      _strings[locale] = {};
    }
  }

  static Future<void> setLocale(String locale) async {
    _currentLocale = locale;
    await loadLocale(locale);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_key, locale);
    _notify();
  }

  static Future<void> applyPlatformLocale(Locale locale, {bool force = false}) async {
    if (!force) {
      final prefs = await SharedPreferences.getInstance();
      final saved = prefs.getString(_key);
      if (saved != null) return;
    }
    final code = locale.languageCode.toLowerCase();
    final target = supportedLocales.contains(code) ? code : 'en';
    if (target != _currentLocale) {
      _currentLocale = target;
      await loadLocale(target);
      _notify();
    }
  }

  static Future<void> forceLocale(String locale) async {
    final target = supportedLocales.contains(locale) ? locale : 'en';
    _currentLocale = target;
    await loadLocale(target);
    _notify();
  }

  static String get currentLocale => _currentLocale;

  static String tr(String key, [Map<String, String>? args]) {
    String? text = _strings[_currentLocale]?[key];
    if (text == null) {
      if (_currentLocale != 'en') {
        text = _strings['en']?[key];
      }
      if (text == null && _currentLocale != 'tr') {
        text = _strings['tr']?[key];
      }
    }
    text ??= (_currentLocale == 'tr' ? _fallbackTr[key] : _fallbackEn[key]) ?? _fallbackEn[key] ?? key;
    if (args != null) {
      args.forEach((k, v) => text = text!.replaceAll('{$k}', v));
    }
    return text!;
  }

  static List<String> get supportedLocales => ['tr', 'en', 'ar', 'de', 'fr', 'ru'];
  static Map<String, String> get localeNames => {
    'tr': 'Türkçe', 'en': 'English', 'ar': 'العربية',
    'de': 'Deutsch', 'fr': 'Français', 'ru': 'Русский',
  };
}
