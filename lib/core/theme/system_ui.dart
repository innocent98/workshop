import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Status bar styles. Without one, screens with no AppBar inherit the platform
/// default, which on Android 14 and older is a translucent grey band.
class AppSystemUi {
  AppSystemUi._();

  /// Dark icons on a clear bar, for the app's light screens.
  static const SystemUiOverlayStyle onLight = SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    statusBarIconBrightness: Brightness.dark,
    statusBarBrightness: Brightness.light,
  );

  /// Light icons on a clear bar, for screens with a dark top.
  static const SystemUiOverlayStyle onDark = SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    statusBarIconBrightness: Brightness.light,
    statusBarBrightness: Brightness.dark,
  );

  /// `MaterialApp.builder` that makes [onLight] the app-wide default. A nearer
  /// AnnotatedRegion (or an AppBar) still wins on its own screen.
  static Widget wrap(BuildContext context, Widget? child) =>
      AnnotatedRegion<SystemUiOverlayStyle>(
        value: onLight,
        child: child ?? const SizedBox.shrink(),
      );
}
