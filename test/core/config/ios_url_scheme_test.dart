import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Without this URL scheme "Continue with Google" crashes the iOS app, and
/// nothing in Dart can catch it. It has to follow GoogleService-Info.plist.
void main() {
  test(
    'Info.plist registers the Google reversed client ID as a URL scheme',
    () {
      final google = File(
        'ios/Runner/GoogleService-Info.plist',
      ).readAsStringSync();
      final reversed = RegExp(
        r'<key>REVERSED_CLIENT_ID</key>\s*<string>([^<]+)</string>',
      ).firstMatch(google)!.group(1)!;

      final info = File('ios/Runner/Info.plist').readAsStringSync();
      final schemes = RegExp(
        r'<key>CFBundleURLSchemes</key>\s*<array>([\s\S]*?)</array>',
      ).allMatches(info).map((m) => m.group(1)!).join();

      expect(schemes, contains('<string>$reversed</string>'));
    },
  );
}
