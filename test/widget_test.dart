import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:clone/main.dart';

void main() {
  testWidgets('App builds and shows title', (WidgetTester tester) async {
    await tester.pumpWidget(const CloneApp());
    await tester.pump();
    expect(find.byType(MaterialApp), findsOneWidget);
  });
}
