import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:workchop/core/theme/system_ui.dart';

void main() {
  testWidgets('screens without an AppBar get dark icons on a clear bar', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(builder: AppSystemUi.wrap, home: Scaffold()),
    );
    await tester.pump();

    final style = SystemChrome.latestStyle!;
    expect(style.statusBarColor, Colors.transparent);
    expect(style.statusBarIconBrightness, Brightness.dark); // Android
    expect(style.statusBarBrightness, Brightness.light); // iOS
  });

  testWidgets('a dark screen can override with light icons', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        builder: AppSystemUi.wrap,
        home: AnnotatedRegion<SystemUiOverlayStyle>(
          value: AppSystemUi.onDark,
          child: Scaffold(),
        ),
      ),
    );
    await tester.pump();

    final style = SystemChrome.latestStyle!;
    expect(style.statusBarColor, Colors.transparent);
    expect(style.statusBarIconBrightness, Brightness.light);
    expect(style.statusBarBrightness, Brightness.dark);
  });
}
