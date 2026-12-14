import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:workchop/features/support/data/mock_support_data.dart';
import 'package:workchop/features/support/domain/models/faq.dart';
import 'package:workchop/features/support/presentation/pages/support_page.dart';

const _tabs = {
  FAQCategory.bookings: 'Bookings',
  FAQCategory.payments: 'Payments',
  FAQCategory.appGuide: 'App Guide',
  FAQCategory.safety: 'Safety',
};

Future<List<Uri>> _pump(WidgetTester tester, {bool opens = true}) async {
  GoogleFonts.config.allowRuntimeFetching = false;
  final opened = <Uri>[];
  tester.view.physicalSize = const Size(1125, 2436);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    ScreenUtilInit(
      designSize: const Size(375, 812),
      builder: (_, _) => MaterialApp(
        home: SupportPage(
          openLink: (uri) async {
            opened.add(uri);
            return opens;
          },
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
  return opened;
}

Future<void> _tapText(WidgetTester tester, String text) async {
  await tester.ensureVisible(find.text(text));
  await tester.pumpAndSettle();
  await tester.tap(find.text(text));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('tapping a question shows its answer in the app', (tester) async {
    final opened = await _pump(tester);
    final faq = MockSupportData.getFAQsByCategory(FAQCategory.bookings).first;
    expect(find.text(faq.answer), findsNothing);

    await _tapText(tester, faq.question);
    expect(find.text(faq.answer), findsOneWidget);
    expect(opened, isEmpty);

    await _tapText(tester, faq.question);
    expect(find.text(faq.answer), findsNothing);
  });

  testWidgets('every question and answer can be reached', (tester) async {
    await _pump(tester);

    for (final entry in _tabs.entries) {
      await _tapText(tester, entry.value);
      for (final faq in MockSupportData.getFAQsByCategory(entry.key)) {
        await _tapText(tester, faq.question);
        expect(find.text(faq.answer), findsOneWidget, reason: faq.question);
      }
    }
  });

  testWidgets('Talk to Support opens WhatsApp', (tester) async {
    final opened = await _pump(tester);

    await _tapText(tester, 'Chat on WhatsApp');

    expect(opened.single.host, 'wa.me');
    expect(opened.single.path, '/2347042685209');
  });

  testWidgets('Talk to Support offers email', (tester) async {
    final opened = await _pump(tester);

    await _tapText(tester, 'Email us');

    expect(opened.single.scheme, 'mailto');
    expect(opened.single.path, 'support@workchop.app');
  });

  testWidgets('with no email app, the address is shown and can be copied', (
    tester,
  ) async {
    String? copied;
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'Clipboard.setData') {
          copied = (call.arguments as Map)['text'] as String?;
        }
        return null;
      },
    );
    addTearDown(
      () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        null,
      ),
    );
    await _pump(tester, opens: false);

    await _tapText(tester, 'Email us');
    expect(
      find.text("We couldn't open an email app. Write to support@workchop.app"),
      findsOneWidget,
    );

    await tester.tap(find.text('Copy'));
    await tester.pumpAndSettle();
    expect(copied, 'support@workchop.app');
  });

  testWidgets('when neither WhatsApp nor the dialer opens, it says so', (
    tester,
  ) async {
    final opened = await _pump(tester, opens: false);

    await _tapText(tester, 'Chat on WhatsApp');

    expect(opened.map((uri) => uri.scheme), ['https', 'tel']);
    expect(
      find.text("We couldn't open WhatsApp. Call us on 0704 268 5209"),
      findsOneWidget,
    );
  });

  test('Android can see email apps', () {
    final manifest = File(
      'android/app/src/main/AndroidManifest.xml',
    ).readAsStringSync();
    final queries = manifest.substring(
      manifest.indexOf('<queries>'),
      manifest.indexOf('</queries>'),
    );
    expect(
      queries,
      matches(
        RegExp(
          r'android\.intent\.action\.SENDTO"\s*/>\s*'
          r'<data android:scheme="mailto"',
        ),
      ),
    );
  });
}
