import 'package:flutter_test/flutter_test.dart';
import 'package:clone/l10n/l10n.dart';

void main() {
  group('Template App [clone] Locale Resolution Tests', () {
    test('device en -> en', () {
      expect(L10n.resolveLocale(deviceLocale: 'en'), equals('en'));
      expect(L10n.resolveLocale(deviceLocale: 'en-US'), equals('en'));
    });

    test('device tr -> tr', () {
      expect(L10n.resolveLocale(deviceLocale: 'tr'), equals('tr'));
      expect(L10n.resolveLocale(deviceLocale: 'tr-TR'), equals('tr'));
    });

    test('device xx unsupported -> en', () {
      expect(L10n.resolveLocale(deviceLocale: 'xx'), equals('en'));
      expect(L10n.resolveLocale(deviceLocale: 'ja'), equals('en'));
      expect(L10n.resolveLocale(deviceLocale: 'ko'), equals('en'));
    });

    test('saved pref wins over device locale', () {
      expect(L10n.resolveLocale(savedPref: 'tr', deviceLocale: 'en-US'), equals('tr'));
      expect(L10n.resolveLocale(savedPref: 'en', deviceLocale: 'tr-TR'), equals('en'));
      expect(L10n.resolveLocale(savedPref: 'de', deviceLocale: 'tr-TR'), equals('de'));
      expect(L10n.resolveLocale(savedPref: 'fr', deviceLocale: 'en-US'), equals('fr'));
    });
  });
}
