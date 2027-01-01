import 'package:flutter_test/flutter_test.dart';
import 'package:haqsathi/features/auth/domain/session.dart';
import 'package:haqsathi/features/rights/domain/legal_content.dart';
import 'package:material_ui/material_ui.dart';

import '../support/app_harness.dart';
import '../support/fakes.dart';

/// Opens every screen in the hardest layouts. Any overflow, missing text or
/// exception fails the test.
void main() {
  setUpAll(loadAppFonts);

  const common = ['/privacy', '/article/10', '/delete-account', '/sharing'];
  final people = <String, (Session?, List<String>)>{
    'guest': (
      null,
      ['/auth', '/rights', '/emergency', '/lawyers', '/history', '/profile'],
    ),
    'new person': (session(consent: false), ['/consent', ...common]),
    'citizen': (
      session(),
      [
        '/rights',
        '/emergency',
        '/lawyers',
        '/history',
        '/profile',
        '/notifications',
        '/lawyers/filter',
        '/lawyers/lawyer-1',
        '/lawyers/lawyer-1/request',
        '/lawyers/lawyer-1/report',
        '/lawyers/unknown',
        '/shared-case/case-1',
        '/lawyer-application',
        '/new-password',
        ...common,
      ],
    ),
    'applicant': (
      session(lawyerStatus: LawyerStatus.pending),
      ['/lawyer-application'],
    ),
    'lawyer': (
      session(role: AccountRole.lawyer, lawyerStatus: LawyerStatus.verified),
      [
        '/lawyer/requests',
        '/lawyer/cases',
        '/lawyer/earnings',
        '/lawyer/profile',
        '/lawyer/cases/new',
        '/lawyer/cases/case-1',
        '/lawyer/cases/case-1/edit',
        '/notifications',
        ...common,
      ],
    ),
    'suspended lawyer': (
      session(role: AccountRole.lawyer, lawyerStatus: LawyerStatus.suspended),
      ['/suspended'],
    ),
    'deactivated': (session(active: false), ['/deactivated']),
    'admin': (
      session(role: AccountRole.admin),
      [
        '/admin',
        '/admin/lawyers',
        '/admin/lawyers/lawyer-1',
        '/admin/reports',
        '/admin/content',
        '/admin/articles/10',
        '/admin/guide',
        '/admin/helpline',
        '/admin/audit',
      ],
    ),
  };
  const layouts = <String, (Size, Map<String, Object>)>{
    'small English': (Size(320, 568), {'locale': 'en', 'theme': 'light'}),
    'small Urdu, large text, dark': (
      Size(320, 568),
      {'locale': 'ur', 'theme': 'dark', 'large_text': true},
    ),
    'tablet Urdu': (Size(900, 700), {'locale': 'ur', 'theme': 'light'}),
  };

  for (final MapEntry(key: layout, value: (size, settings))
      in layouts.entries) {
    for (final MapEntry(key: person, value: (who, paths)) in people.entries) {
      testWidgets('$person: $layout', (tester) async {
        final world = TestWorld(session: who, settings: settings);
        final router = await tester.startApp(world, size: size);
        for (final path in paths) {
          router.go(path);
          await tester.settle();
          expect(tester.takeException(), isNull, reason: path);
          expect(router.state.uri.path, path);
          // Walk the whole page so that off-screen parts are laid out too.
          final list = find.byType(ListView).hitTestable();
          if (list.evaluate().isNotEmpty) {
            for (var i = 0; i < 8; i++) {
              await tester.drag(list.first, const Offset(0, -450));
              await tester.pump(const Duration(milliseconds: 50));
              expect(tester.takeException(), isNull, reason: '$path part $i');
            }
          }
        }
      });
    }
  }

  testWidgets('no reviewed content: screens stay honest', (tester) async {
    final world = TestWorld(
      legalContent: LegalContent.empty,
      settings: {'locale': 'en', 'guest': true},
    );
    final router = await tester.startApp(world);
    expect(
      find.text('Articles appear here after a lawyer has reviewed them.'),
      findsOneWidget,
    );
    router.go('/emergency');
    await tester.settle();
    expect(find.textContaining('after a lawyer has reviewed'), findsOneWidget);
  });
}
