import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:workchop/core/widgets/inputs/otp_code_field.dart';

Future<(TextEditingController, List<String>)> _pump(WidgetTester tester) async {
  GoogleFonts.config.allowRuntimeFetching = false;
  final controller = TextEditingController();
  final changes = <String>[];
  addTearDown(controller.dispose);
  await tester.pumpWidget(
    ScreenUtilInit(
      designSize: const Size(375, 812),
      builder: (_, _) => MaterialApp(
        home: Scaffold(
          body: OtpCodeField(controller: controller, onChanged: changes.add),
        ),
      ),
    ),
  );
  await tester.pump();
  return (controller, changes);
}

Finder _box(int index) => find.byKey(Key('otp_box_$index'));

String _digit(WidgetTester tester, int index) => tester
    .widget<Text>(find.descendant(of: _box(index), matching: find.byType(Text)))
    .data!;

void main() {
  testWidgets('a whole code at once (paste, autofill, fast typing) fills all', (
    tester,
  ) async {
    final (controller, changes) = await _pump(tester);

    await tester.enterText(find.byType(TextField), '123456');
    await tester.pump();

    expect(controller.text, '123456');
    expect(changes.last, '123456');
    expect([for (var i = 0; i < 6; i++) _digit(tester, i)].join(), '123456');
  });

  testWidgets('keeps digits only, at most six, and follows deletions', (
    tester,
  ) async {
    final (controller, _) = await _pump(tester);

    await tester.enterText(find.byType(TextField), '12 34-5678');
    await tester.pump();
    expect(controller.text, '123456');

    await tester.enterText(find.byType(TextField), '123');
    await tester.pump();
    expect(_digit(tester, 2), '3');
    expect(_digit(tester, 3), '');
  });
}
