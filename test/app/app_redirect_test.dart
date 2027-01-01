import 'package:flutter_test/flutter_test.dart';
import 'package:haqsathi/app/router/app_redirect.dart';
import 'package:haqsathi/features/auth/domain/session.dart';

import '../support/fakes.dart';

void main() {
  String? go(
    String path,
    Session? session, {
    bool guest = false,
    bool registerAsLawyer = false,
  }) => redirectFor(
    path,
    loaded: true,
    session: session,
    guest: guest,
    registerAsLawyer: registerAsLawyer,
  );

  test('waits for the first session check', () {
    expect(redirectFor('/', loaded: false, session: null), isNull);
  });

  test('guests see public pages only', () {
    expect(go('/', null), '/auth');
    expect(go('/', null, guest: true), '/rights');
    for (final path in ['/rights', '/emergency', '/lawyers', '/article/10']) {
      expect(go(path, null), isNull, reason: path);
    }
    for (final path in ['/lawyer/cases', '/admin', '/notifications']) {
      expect(go(path, null), '/auth', reason: path);
    }
  });

  test('a citizen cannot open lawyer or admin pages', () {
    final citizen = session();
    expect(go('/auth', citizen), '/rights');
    expect(go('/history', citizen), isNull);
    expect(go('/lawyers/abc/request', citizen), isNull);
    expect(go('/lawyer/cases', citizen), '/rights');
    expect(go('/admin/lawyers/x', citizen), '/rights');
  });

  test('a lawyer and an admin stay in their own areas', () {
    final lawyerSession = session(
      role: AccountRole.lawyer,
      lawyerStatus: LawyerStatus.verified,
    );
    expect(go('/', lawyerSession), '/lawyer/requests');
    expect(go('/lawyer/cases/1/edit', lawyerSession), isNull);
    expect(go('/admin', lawyerSession), '/lawyer/requests');
    final admin = session(role: AccountRole.admin);
    expect(go('/', admin), '/admin');
    expect(go('/admin/content', admin), isNull);
    expect(go('/lawyer/cases', admin), '/admin');
  });

  test('consent comes before every private page', () {
    final noConsent = session(consent: false);
    for (final path in ['/', '/history', '/rights', '/lawyers/a/request']) {
      expect(go(path, noConsent), '/consent', reason: path);
    }
    expect(go('/privacy', noConsent), isNull);
    expect(go('/delete-account', noConsent), isNull);
    expect(go('/sharing', noConsent), isNull);
  });

  test('suspended and deactivated people keep only safe actions', () {
    final suspended = session(
      role: AccountRole.lawyer,
      lawyerStatus: LawyerStatus.suspended,
    );
    expect(go('/lawyer/cases', suspended), '/suspended');
    expect(go('/delete-account', suspended), isNull);
    final inactive = session(active: false);
    expect(go('/rights', inactive), '/deactivated');
    expect(go('/delete-account', inactive), isNull);
  });

  test('an applicant uses the citizen side until approved', () {
    final pending = session(lawyerStatus: LawyerStatus.pending);
    expect(go('/', pending, registerAsLawyer: true), '/rights');
    expect(go('/lawyer-application', pending), isNull);
    expect(go('/lawyer/requests', pending), '/rights');
    expect(go('/', session(), registerAsLawyer: true), '/lawyer-application');
  });

  test('an unknown account state never grants access', () {
    const unknown = Session(
      user: AuthUser(id: 'x'),
      error: 'offline',
    );
    expect(go('/admin', unknown), '/account-unavailable');
    expect(go('/lawyer/cases', unknown), '/account-unavailable');
    expect(go('/emergency', unknown), isNull);
  });
}
