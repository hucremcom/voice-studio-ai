// ignore_for_file: avoid_print
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:clone/main.dart';
import 'package:clone/l10n/l10n.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  const trOnlyChars = ['ç', 'ğ', 'ı', 'ö', 'ş', 'ü', 'Ç', 'Ğ', 'İ', 'Ö', 'Ş', 'Ü'];

  group('com.hucrem.clone Integration Tests', () {
    testWidgets('Locale pump test en and tr', (tester) async {
      await L10n.init();

      // Test English
      tester.binding.platformDispatcher.localeTestValue = const Locale('en', 'US');
      await L10n.setLocale('en');
      await tester.pumpWidget(const CloneApp());
      await tester.pumpAndSettle();

      expect(find.text('Settings'), findsWidgets, reason: 'English bottom nav must show Settings');
      expect(find.text('Ayarlar'), findsNothing, reason: 'English bottom nav must NOT show Ayarlar');

      for (final widget in tester.allWidgets) {
        if (widget is Text && widget.data != null) {
          for (final char in trOnlyChars) {
            expect(widget.data!.contains(char), isFalse,
                reason: 'English UI contains Turkish char "$char" in text: "${widget.data}"');
          }
        }
      }

      // Test Turkish
      tester.binding.platformDispatcher.localeTestValue = const Locale('tr', 'TR');
      await L10n.setLocale('tr');
      await tester.pumpWidget(const CloneApp());
      await tester.pumpAndSettle();

      expect(find.text('Ayarlar'), findsWidgets, reason: 'Turkish bottom nav must show Ayarlar');
      expect(find.text('Settings'), findsNothing, reason: 'Turkish bottom nav must NOT show Settings');
    });
  });
}
