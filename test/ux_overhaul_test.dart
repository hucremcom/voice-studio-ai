import 'package:clone/widgets/tool_grid.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:clone/main.dart';
import 'package:clone/widgets/first_run_tour.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({'has_seen_first_run_tour_v1': true});
  });

  testWidgets('1. First-run tour displays plain-language steps and can be triggered', (WidgetTester tester) async {
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: FirstRunTour(onFinish: () {}),
      ),
    ));
    await tester.pumpAndSettle();

    expect(find.text('1. Pick a Tool'), findsOneWidget);
    expect(find.text('Browse the tools list and tap any tool to open it.'), findsOneWidget);
    expect(find.text('Next'), findsOneWidget);

    await tester.tap(find.text('Next'));
    await tester.pumpAndSettle();

    expect(find.text('2. Provide Input'), findsOneWidget);
    expect(find.text('Back'), findsOneWidget);

    await tester.tap(find.text('Next'));
    await tester.pumpAndSettle();

    expect(find.text('3. Get Results'), findsOneWidget);
    expect(find.text('Got it'), findsOneWidget);
  });

  testWidgets('2. Dashboard renders without overflow at textScaleFactor 1.3 on 360x640 viewport', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    await tester.pumpWidget(
      MediaQuery(
        data: const MediaQueryData(
          size: Size(360, 640),
          textScaler: TextScaler.linear(1.3),
        ),
        child: const CloneApp(),
      ),
    );
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.text('Voice Studio AI'), findsOneWidget);
  });

  testWidgets('3. Navigation labels use plain user-friendly language', (WidgetTester tester) async {
    await tester.pumpWidget(const CloneApp());
    await tester.pumpAndSettle();

    expect(find.text('Tools'), findsOneWidget);
    expect(find.text('History'), findsOneWidget);
    expect(find.text('Settings'), findsOneWidget);
  });

  testWidgets('4. Primary action and top bar buttons have >= 48dp touch targets', (WidgetTester tester) async {
    await tester.pumpWidget(const CloneApp());
    await tester.pumpAndSettle();

    final helpFinder = find.byTooltip('Quick Guide');
    expect(helpFinder, findsOneWidget);
    final helpSize = tester.getSize(helpFinder);
    expect(helpSize.width, greaterThanOrEqualTo(48.0));
    expect(helpSize.height, greaterThanOrEqualTo(48.0));

    final upgradeStripFinder = find.text('No Ads');
    expect(upgradeStripFinder, findsOneWidget);
  });

  testWidgets('5. History empty state displays friendly explanation and Try a tool button', (WidgetTester tester) async {
    await tester.pumpWidget(const CloneApp());
    await tester.pumpAndSettle();

    await tester.tap(find.text('History'));
    await tester.pumpAndSettle();

    expect(find.text('No history yet'), findsOneWidget);
    expect(find.text('Try a tool'), findsOneWidget);

    await tester.tap(find.text('Try a tool'));
    await tester.pumpAndSettle();

    expect(find.byType(ToolGrid), findsOneWidget);
  });
}
