import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:workchop/features/verification/domain/dojah_widget_launcher.dart';
import 'package:workchop/features/verification/domain/models/artisan_verification.dart';
import 'package:workchop/features/verification/domain/models/dojah_widget_config.dart';
import 'package:workchop/features/verification/domain/models/verification_start.dart';
import 'package:workchop/features/verification/domain/models/verification_status.dart';
import 'package:workchop/features/verification/domain/repositories/verification_repository.dart';
import 'package:workchop/features/verification/domain/verification_poll_policy.dart';
import 'package:workchop/features/verification/presentation/pages/verify_identity_page.dart';
import 'package:workchop/features/verification/presentation/providers/verification_provider.dart';

class _Repo implements VerificationRepository {
  final ArtisanVerification status;
  int startCalls = 0;
  _Repo(this.status);

  @override
  Future<ArtisanVerification> getStatus() async => status;

  @override
  Future<DojahWidgetConfig> getConfig() async => const DojahWidgetConfig(
    configured: true,
    appId: 'a',
    publicKey: 'k',
    widgetId: 'w',
  );

  @override
  Future<VerificationStart> start() async {
    startCalls++;
    return const VerificationStart(
      referenceId: 'WC-NIN-0000000000000000',
      widgetId: 'w',
      attemptsRemaining: 3,
    );
  }

  @override
  Future<ArtisanVerification> confirm(String referenceId) async => status;
}

class _Launcher implements DojahWidgetLauncher {
  int launches = 0;

  @override
  Future<WidgetPermissionResult> ensurePermissions() async =>
      WidgetPermissionResult.granted;

  @override
  Future<DojahOutcome> launch(
    BuildContext context,
    DojahLaunchParams params,
  ) async {
    launches++;
    return DojahOutcome.closed;
  }
}

Future<(_Repo, _Launcher)> _pumpPage(
  WidgetTester tester,
  ArtisanVerification status,
) async {
  GoogleFonts.config.allowRuntimeFetching = false;
  final repo = _Repo(status);
  final launcher = _Launcher();
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        verificationRepositoryProvider.overrideWithValue(repo),
        dojahWidgetLauncherProvider.overrideWithValue(launcher),
      ],
      child: ScreenUtilInit(
        designSize: const Size(375, 812),
        builder: (_, _) => const MaterialApp(home: VerifyIdentityPage()),
      ),
    ),
  );
  await tester.pump();
  await tester.pump();
  return (repo, launcher);
}

void main() {
  testWidgets('unverified: intro, button, attempts left, no provider name', (
    tester,
  ) async {
    final (repo, launcher) = await _pumpPage(
      tester,
      const ArtisanVerification(status: VerificationStatus.unverified),
    );

    expect(find.text('Verify identity'), findsOneWidget);
    expect(find.textContaining('your NIN'), findsOneWidget);
    expect(find.textContaining('BVN'), findsNothing);
    expect(find.textContaining('Dojah'), findsNothing);
    expect(find.textContaining('verification partner'), findsNothing);
    expect(find.textContaining('5 attempts left'), findsOneWidget);
    // Nothing is started just by opening the screen.
    expect(repo.startCalls, 0);

    await tester.ensureVisible(find.text('Verify identity'));
    await tester.pump();
    await tester.tap(find.text('Verify identity'));
    await tester.pump();
    await tester.pump();
    await tester.pump();

    expect(repo.startCalls, 1);
    expect(launcher.launches, 1);
    expect(find.textContaining('has been used'), findsOneWidget);
  });

  testWidgets('failed: reason verbatim, attempts left, Try again', (
    tester,
  ) async {
    const reason =
        'We could not verify this NIN. Check the number and try again.';
    await _pumpPage(
      tester,
      const ArtisanVerification(
        status: VerificationStatus.failed,
        failureReason: reason,
        attemptsUsed: 2,
        attemptsRemaining: 3,
      ),
    );

    expect(find.text(reason), findsOneWidget);
    expect(
      find.textContaining('3 attempts left in the next 24'),
      findsOneWidget,
    );
    expect(find.text('Try again'), findsOneWidget);
    expect(find.text('Verify identity'), findsNothing);
  });

  testWidgets('locked out: no start button', (tester) async {
    await _pumpPage(
      tester,
      ArtisanVerification(
        status: VerificationStatus.failed,
        failureReason: 'No match',
        attemptsUsed: 5,
        attemptsRemaining: 0,
        retryAvailableAt: DateTime.now().add(const Duration(hours: 5)),
      ),
    );

    expect(find.text('No attempts left for now'), findsOneWidget);
    expect(find.text('Try again'), findsNothing);
    expect(find.text('Verify identity'), findsNothing);
  });

  const pending = ArtisanVerification(
    status: VerificationStatus.pending,
    attemptsUsed: 1,
    attemptsRemaining: 4,
  );

  Future<void> tapStartAgain(WidgetTester tester) async {
    await tester.ensureVisible(find.text('Start again'));
    await tester.pump();
    await tester.tap(find.text('Start again'));
    await tester.pump(const Duration(milliseconds: 300));
  }

  testWidgets('pending: Start again asks first, then starts a new attempt', (
    tester,
  ) async {
    final (repo, launcher) = await _pumpPage(tester, pending);

    await tapStartAgain(tester);
    expect(find.textContaining('uses one attempt'), findsOneWidget);
    expect(repo.startCalls, 0);

    await tester.tap(find.widgetWithText(TextButton, 'Yes, start again'));
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pump();

    expect(repo.startCalls, 1);
    expect(launcher.launches, 1);
    // The widget was closed again, and the page says so.
    expect(find.textContaining('has been used'), findsOneWidget);
  });

  testWidgets('pending: keeping the current attempt starts nothing', (
    tester,
  ) async {
    final (repo, _) = await _pumpPage(tester, pending);

    await tapStartAgain(tester);
    await tester.tap(find.widgetWithText(TextButton, 'Keep waiting'));
    await tester.pump(const Duration(milliseconds: 300));

    expect(repo.startCalls, 0);
  });

  testWidgets('pending: no Start again once the attempts are used up', (
    tester,
  ) async {
    await _pumpPage(
      tester,
      const ArtisanVerification(
        status: VerificationStatus.pending,
        attemptsUsed: 5,
        attemptsRemaining: 0,
      ),
    );

    expect(find.text('Start again'), findsNothing);
  });

  testWidgets('pending: after polling stops, nothing claims it is running', (
    tester,
  ) async {
    await _pumpPage(tester, pending);
    for (var i = 0; i <= VerificationPollPolicy.maxPolls; i++) {
      await tester.pump(VerificationPollPolicy.interval);
    }
    await tester.pump();

    expect(find.text('No result yet'), findsOneWidget);
    expect(find.textContaining('keep running'), findsNothing);
    expect(find.text('Check again'), findsOneWidget);
    expect(find.text('Start again'), findsOneWidget);
  });
}
