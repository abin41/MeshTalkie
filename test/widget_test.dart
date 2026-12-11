import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mesh/main.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('MeshTalkie redesigned setup screen shows', (tester) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(const MeshTalkieApp());
    await tester.pump(const Duration(milliseconds: 600));
    expect(find.text('MeshTalkie'), findsOneWidget);
    expect(find.text('Enter Public Mesh'), findsOneWidget);
    expect(find.text('Public'), findsOneWidget);
    expect(find.text('Host'), findsOneWidget);
    expect(find.text('Join'), findsOneWidget);
  });

  testWidgets('Theme picker opens and applies a preset instantly',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(const MeshTalkieApp());
    await tester.pump(const Duration(milliseconds: 600));

    await tester.tap(find.byIcon(Icons.palette_rounded));
    await tester.pump(const Duration(milliseconds: 600));
    expect(find.text('Customize theme'), findsOneWidget);
    expect(find.text('Ocean Blue'), findsOneWidget);
    expect(find.text('Custom colour'), findsOneWidget);

    await tester.tap(find.text('Ocean Blue'));
    await tester.pump(const Duration(seconds: 2));
    // Sheet stays open, check mark moved to the selected theme, no crash.
    expect(find.byIcon(Icons.check_rounded), findsOneWidget);
  });
}
