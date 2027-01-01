import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:haqsathi/app/haqsathi_app.dart';
import 'package:haqsathi/app/router/route_access.dart';
import 'package:haqsathi/core/theme/app_theme.dart';
import 'package:haqsathi/features/rights/presentation/rights_book.dart';
import 'package:material_ui/material_ui.dart';

import '../support/app_harness.dart';
import '../support/design_frames.dart';
import '../support/feature_test_harness.dart';
import '../support/phone_fit.dart';
import '../support/profile_fakes.dart';

void main() {
  setUpAll(loadAppFonts);

  testWidgets('no ribbon of Flutter covers the battery of the phone', (
    tester,
  ) async {
    await pumpApp(tester);
    expect(find.byType(Banner), findsNothing);
  });

  for (final (who, account) in [
    ('a citizen', eligibleCitizen),
    ('a lawyer', verifiedLawyer),
    ('an administrator', administrator),
  ]) {
    testWidgets("the pages without a sign-in end above the phone's own buttons "
        'for $who', (tester) async {
      final app = await pumpApp(tester, account: account);
      usePhone(tester);
      await app.go(citizenEmergencyPath);
      await scrollToEnd(tester);
      await settle(tester);
      expect(outOfPlace(tester), isEmpty);

      await app.go(citizenRightsPath);
      await tester.enterText(find.byType(TextField), 'arrest');
      await app.tapText('Find my rights');
      await scrollToEnd(tester);
      await settle(tester);
      expect(
        tester.getRect(find.byType(RightsBook)).bottom,
        lessThanOrEqualTo(phoneSize.height - buttonBar),
      );
    });
  }

  for (final (name, theme, icons, colour) in [
    ('dark', AppTheme.dark, Brightness.light, const Color(0xFF101A15)),
    ('light', AppTheme.light, Brightness.dark, const Color(0xFFFFFFFF)),
  ]) {
    testWidgets("the phone's button bar is $name when the app is", (
      tester,
    ) async {
      late SystemUiOverlayStyle style;
      await tester.pumpWidget(
        MaterialApp(
          theme: theme,
          home: Builder(
            builder: (context) {
              style = phoneButtonBar(context);
              return const SizedBox();
            },
          ),
        ),
      );
      expect(style.systemNavigationBarColor, colour);
      expect(style.systemNavigationBarIconBrightness, icons);
      expect(style.systemNavigationBarContrastEnforced, isFalse);
    });
  }
}
