import 'package:clone/l10n/l10n.dart';
import 'package:clone/main.dart';
import 'package:clone/widgets/about_open_source_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() async {
    SharedPreferences.setMockInitialValues({
      'has_seen_first_run_tour_v1': true,
    });
    await L10n.forceLocale('en');
  });

  tearDown(() async {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(SystemChannels.platform, null);
    await L10n.forceLocale('en');
  });

  testWidgets(
    'About / Open Source entry in Settings opens GPL-3.0 notice, copyable URL, and voice licenses',
    (WidgetTester tester) async {
      String? copiedText;
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(SystemChannels.platform, (call) async {
        if (call.method == 'Clipboard.setData') {
          copiedText = (call.arguments as Map<dynamic, dynamic>)['text'] as String?;
        }
        return null;
      });

      await tester.pumpWidget(const CloneApp());
      await tester.pumpAndSettle();

      // Navigate to Settings tab.
      await tester.tap(find.text('Settings'));
      await tester.pumpAndSettle();

      // Tap About / Open Source entry.
      final aboutEntry = find.text('About / Open Source');
      await tester.ensureVisible(aboutEntry);
      expect(aboutEntry, findsOneWidget);
      await tester.tap(aboutEntry);
      await tester.pumpAndSettle();

      // Verify About / Open Source screen content.
      expect(find.byType(AboutOpenSourceScreen), findsOneWidget);
      expect(find.text('Voice Studio AI'), findsOneWidget);
      expect(find.textContaining('GPL-3.0-or-later'), findsWidgets);
      expect(find.textContaining('espeak-ng'), findsOneWidget);
      expect(
        find.text(AboutOpenSourceScreen.sourceRepositoryUrl),
        findsOneWidget,
      );

      // Verify bundled voice models and licences are listed.
      expect(find.text('Fahrettin'), findsOneWidget);
      expect(find.text('LJSpeech'), findsOneWidget);
      expect(find.text('Alba'), findsOneWidget);
      expect(find.text('Thorsten'), findsOneWidget);
      expect(find.textContaining('CC0'), findsWidgets);
      expect(find.textContaining('CC BY 4.0'), findsWidgets);

      // Tap source URL to copy to clipboard.
      await tester.tap(find.byKey(const Key('source_url_tile')));
      await tester.pumpAndSettle();

      expect(copiedText, equals(AboutOpenSourceScreen.sourceRepositoryUrl));
      expect(find.text('Source URL copied to clipboard'), findsOneWidget);
    },
  );

  testWidgets('About / Open Source screen localizes into Turkish', (WidgetTester tester) async {
    await L10n.forceLocale('tr');

    await tester.pumpWidget(
      const MaterialApp(
        home: AboutOpenSourceScreen(appName: 'Voice Studio AI'),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Hakkında / Açık Kaynak'), findsOneWidget);
    expect(find.text('Açık Kaynak Lisansı (GPL-3.0-or-later)'), findsOneWidget);
    expect(find.textContaining('espeak-ng'), findsOneWidget);
    expect(
      find.text(AboutOpenSourceScreen.sourceRepositoryUrl),
      findsOneWidget,
    );
  });
}
