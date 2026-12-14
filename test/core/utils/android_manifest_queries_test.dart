import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Android 11+ hides other apps unless the manifest declares what it wants to
/// open. Without these entries `canLaunchUrl` returns false, so the call and
/// WhatsApp buttons silently do nothing.
void main() {
  final manifest = File(
    'android/app/src/main/AndroidManifest.xml',
  ).readAsStringSync();
  final queries = RegExp(
    r'<queries>(.*?)</queries>',
    dotAll: true,
  ).firstMatch(manifest)!.group(1)!;

  bool declares(String action, String scheme) =>
      RegExp(r'<intent>(.*?)</intent>', dotAll: true).allMatches(queries).any((
        match,
      ) {
        final intent = match.group(1)!;
        return intent.contains('android.intent.action.$action"') &&
            intent.contains('android:scheme="$scheme"');
      });

  test('the phone dialer is visible to the app', () {
    expect(declares('DIAL', 'tel'), isTrue);
  });

  test('https links (WhatsApp) are visible to the app', () {
    expect(declares('VIEW', 'https'), isTrue);
  });
}
