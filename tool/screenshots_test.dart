// Draws the screens of the design into build/screenshots:
//   flutter test --no-pub --update-goldens tool/screenshots_test.dart
import 'package:flutter_test/flutter_test.dart';
import 'package:haqsathi/features/auth/domain/authentication_repository.dart';
import 'package:haqsathi/features/auth/presentation/authentication_screen.dart';
import 'package:material_ui/material_ui.dart';

import '../test/support/design_frames.dart';
import '../test/support/fake_phone_sign_in.dart';

void main() {
  setUpAll(loadAppFonts);
  final frames = [
    DesignFrame(
      'S00 Sign Up by email',
      const AuthenticationScreen(),
      account: null,
      overrides: () =>
          FakePhoneSignIn().overrides(ways: {AuthenticationProvider.email}),
    ),
    ...designFrames,
  ];
  for (final (language, dark) in [('en', false), ('ur', true)]) {
    for (final frame in frames) {
      testWidgets('${frame.name} $language', (tester) async {
        await frame.pump(tester, locale: Locale(language), dark: dark);
        tester.view
          ..devicePixelRatio = 1.5
          ..physicalSize = const Size(390 * 1.5, 844 * 1.5);
        await tester.pump();
        await tester.runAsync(() async {
          for (final it in find.byType(Image).evaluate()) {
            await precacheImage((it.widget as Image).image, it);
          }
        });
        await tester.pump(const Duration(milliseconds: 500));
        tester.takeException();
        final name = frame.name.toLowerCase().replaceAll(' ', '_');
        await expectLater(
          find.byType(MaterialApp),
          matchesGoldenFile('../build/screenshots/${name}_$language.png'),
        );
      });
    }
  }
}
