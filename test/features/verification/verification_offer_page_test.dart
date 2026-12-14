import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:workchop/core/routes/app_router.dart';
import 'package:workchop/features/verification/presentation/pages/verification_offer_page.dart';

/// The offer page with stand-ins for the two screens it leads to. Returns the
/// arguments each visit to the location gate was given.
Future<List<Object?>> _pump(WidgetTester tester) async {
  GoogleFonts.config.allowRuntimeFetching = false;
  final gateArguments = <Object?>[];
  final router = GoRouter(
    routes: [
      GoRoute(path: '/', builder: (_, _) => const VerificationOfferPage()),
      GoRoute(
        path: AppRoutes.verifyIdentity,
        builder: (context, _) => Scaffold(
          body: TextButton(
            onPressed: () => context.pop(),
            child: const Text('leave verification'),
          ),
        ),
      ),
      GoRoute(
        path: AppRoutes.locationGate,
        builder: (_, state) {
          gateArguments.add(state.extra);
          return const Scaffold(body: Text('location gate'));
        },
      ),
    ],
  );
  tester.view.physicalSize = const Size(1125, 2436);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    ScreenUtilInit(
      designSize: const Size(375, 812),
      builder: (_, _) => MaterialApp.router(routerConfig: router),
    ),
  );
  await tester.pumpAndSettle();
  return gateArguments;
}

const _toArtisanHome = {'scope': 'artisan', 'nextRoute': AppRoutes.artisanHome};

void main() {
  testWidgets('skipping carries on to the app', (tester) async {
    final gateArguments = await _pump(tester);

    await tester.tap(find.text('Skip for now'));
    await tester.pumpAndSettle();

    expect(find.text('location gate'), findsOneWidget);
    expect(gateArguments.last, _toArtisanHome);
  });

  testWidgets('verifying opens the identity screen, then carries on', (
    tester,
  ) async {
    final gateArguments = await _pump(tester);

    await tester.tap(find.text('Verify now'));
    await tester.pumpAndSettle();
    expect(find.text('leave verification'), findsOneWidget);
    expect(gateArguments, isEmpty);

    await tester.tap(find.text('leave verification'));
    await tester.pumpAndSettle();
    expect(find.text('location gate'), findsOneWidget);
    expect(gateArguments.last, _toArtisanHome);
  });
}
