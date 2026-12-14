import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/providers/location_provider.dart';

/// Explains why nothing was sent and offers to turn location on.
void showLocationNeeded(BuildContext context, WidgetRef ref) {
  final notifier = ref.read(locationProvider.notifier);
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(
      // An action makes a snackbar stay put by default, hiding the button.
      persist: false,
      duration: const Duration(seconds: 8),
      content: const Text(
        "We couldn't find your location, so your request wasn't sent. "
        'Turn on location and try again.',
      ),
      action: SnackBarAction(
        label: 'Turn on',
        onPressed: () async {
          final granted = await notifier.requestPermission(scope: 'client');
          if (!granted) await notifier.openAppSettings();
        },
      ),
    ),
  );
}
