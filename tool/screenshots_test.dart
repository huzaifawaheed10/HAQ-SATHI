import 'package:flutter_test/flutter_test.dart';
import 'package:haqsathi/features/auth/domain/session.dart';
import 'package:material_ui/material_ui.dart';

import '../test/support/app_harness.dart';
import '../test/support/fakes.dart';

/// Renders phone pictures of the real screens with sample data:
/// `flutter test --update-goldens tool/screenshots_test.dart`
void main() {
  setUpAll(loadAppFonts);

  final citizen = session();
  final advocate = session(
    role: AccountRole.lawyer,
    lawyerStatus: LawyerStatus.verified,
  );
  for (final (name, who, path, locale, theme) in [
    ('01-sign-in', null, '/auth', 'en', 'light'),
    ('02-rights', citizen, '/rights', 'en', 'light'),
    ('03-emergency', citizen, '/emergency', 'en', 'light'),
    ('04-lawyers', citizen, '/lawyers', 'en', 'light'),
    ('05-lawyer-profile', citizen, '/lawyers/lawyer-1', 'en', 'light'),
    ('06-history', citizen, '/history', 'en', 'light'),
    ('07-requests', advocate, '/lawyer/requests', 'en', 'light'),
    ('08-cases', advocate, '/lawyer/cases', 'en', 'light'),
    ('09-earnings', advocate, '/lawyer/earnings', 'en', 'light'),
    ('10-rights-urdu', citizen, '/rights', 'ur', 'light'),
    ('11-lawyers-urdu-dark', citizen, '/lawyers', 'ur', 'dark'),
    ('12-send-request', citizen, '/lawyers/lawyer-1/request', 'en', 'light'),
    ('13-filter', citizen, '/lawyers/filter', 'en', 'light'),
    ('14-article-urdu', citizen, '/article/10', 'ur', 'light'),
    ('15-admin', session(role: AccountRole.admin), '/admin', 'en', 'light'),
    ('21-history-guest', null, '/history', 'en', 'light'),
    ('22-history-guest-urdu', null, '/history', 'ur', 'light'),
    ('23-emergency-urdu', null, '/emergency', 'ur', 'light'),
    ('17-sign-in-urdu', null, '/auth', 'ur', 'light'),
    ('18-sign-in-dark', null, '/auth', 'en', 'dark'),
    ('19-new-password', citizen, '/new-password', 'en', 'light'),
    ('00-consent', session(consent: false), '/consent', 'en', 'light'),
    ('16-case', advocate, '/lawyer/cases/case-1', 'en', 'dark'),
  ]) {
    testWidgets(name, (tester) async {
      final router = await tester.startApp(
        TestWorld(session: who, settings: {'locale': locale, 'theme': theme}),
        size: const Size(400, 800),
      );
      tester.view
        ..physicalSize = const Size(1080, 2160)
        ..devicePixelRatio = 2.7;
      router.go(path);
      await tester.settle();
      await tester.loadImages();
      await expectLater(
        find.byType(MaterialApp),
        matchesGoldenFile('../build/screenshots/$name.png'),
      );
    });
  }

  testWidgets('20-create-account', (tester) async {
    await tester.startApp(
      TestWorld(settings: const {'locale': 'en', 'theme': 'light'}),
      size: const Size(400, 800),
    );
    tester.view
      ..physicalSize = const Size(1080, 2160)
      ..devicePixelRatio = 2.7;
    await tester.settle();
    await tester.tapText('Create account');
    await tester.loadImages();
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('../build/screenshots/20-create-account.png'),
    );
  });
}
