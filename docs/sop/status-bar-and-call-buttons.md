# SOP: Status bar style and call/WhatsApp buttons (branch `fix/status-bar-and-call-buttons`)

**What shipped:** one app-wide status bar style, and the Android `<queries>` entries the call and WhatsApp buttons need. PR: see `gh pr view` for this branch. No backend changes.

## Defects and fixes

| Defect | Root cause | Fix |
| --- | --- | --- |
| Status bar looked wrong (reported on the first release APK) | No style was set anywhere. Screens without an `AppBar` got the platform default: on Android 14 and older Flutter paints a translucent grey bar (`0x40000000`); the teal splash had no light icons. | `AppSystemUi` (`lib/core/theme/system_ui.dart`): clear bar with dark icons app-wide via `MaterialApp.builder` and `AppBarTheme.systemOverlayStyle`; light icons on the splash. |
| Call buttons and Support's WhatsApp did nothing on Android 11+ | The manifest declared no `<queries>` for `tel` or `https`, so `canLaunchUrl` returned false. | Added `DIAL`/`tel` and `VIEW`/`https` queries in `AndroidManifest.xml`. |

## Verification
- Tests written first, seen failing: `test/core/theme/system_ui_test.dart`, `test/core/utils/android_manifest_queries_test.dart`.
- `flutter analyze`: no issues.
- **Not verified:** the grey band was traced from the Flutter engine source, not seen (no Android 14 or older image here). The call and WhatsApp buttons have not been tapped on a device.

## Operate / roll back
Ships with the next APK build. Roll back by reverting the PR.
