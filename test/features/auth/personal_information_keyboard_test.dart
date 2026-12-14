import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:workchop/core/widgets/buttons/primary_button.dart';
import 'package:workchop/core/widgets/inputs/app_text_field.dart';
import 'package:workchop/features/auth/presentation/pages/personal_information_page.dart';
import 'package:workchop/features/onboarding/presentation/pages/user_type_selection_page.dart';

void main() {
  testWidgets('with the keyboard up, Continue never covers the phone field', (
    tester,
  ) async {
    GoogleFonts.config.allowRuntimeFetching = false;
    tester.view.physicalSize = const Size(1179, 2556);
    tester.view.devicePixelRatio = 3;
    tester.view.padding = const FakeViewPadding(top: 177);
    tester.view.viewInsets = const FakeViewPadding(bottom: 1008);
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      ProviderScope(
        child: ScreenUtilInit(
          designSize: const Size(393, 852),
          builder: (_, _) => const MaterialApp(
            home: PersonalInformationPage(userType: UserType.client),
          ),
        ),
      ),
    );
    await tester.pump();

    final phone = tester.getRect(find.byType(AppTextField).last);
    final button = tester.getRect(find.byType(PrimaryButton));
    expect(button.top, greaterThanOrEqualTo(phone.bottom));
  });
}
