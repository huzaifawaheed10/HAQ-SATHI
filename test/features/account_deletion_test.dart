import 'package:flutter_test/flutter_test.dart';
import 'package:haqsathi/app/router/route_access.dart';
import 'package:haqsathi/app/widgets/haq_parts.dart';
import 'package:haqsathi/features/account/data/account_deletion_repository.dart';
import 'package:haqsathi/features/account/domain/account_status.dart';
import 'package:haqsathi/features/account/presentation/account_screen.dart';
import 'package:haqsathi/features/account/presentation/consent_screen.dart';
import 'package:haqsathi/features/admin/data/former_suspensions_repository.dart';
import 'package:haqsathi/features/emergency/data/emergency_contact_store.dart';
import 'package:material_ui/material_ui.dart';

import '../support/app_harness.dart';
import '../support/design_frames.dart' show verifiedLawyer;
import '../support/fake_emergency_contact_store.dart';
import '../support/feature_test_harness.dart';
import '../support/profile_fakes.dart';

class _Deletion implements AccountDeletionRepository {
  _Deletion([this.failure]);
  final AccountDeletionFailure? failure;
  final owners = <String>[];

  @override
  Future<void> delete(String owner) async {
    owners.add(owner);
    if (failure case final failure?) throw AccountDeletionError(failure);
  }
}

class _Former implements FormerSuspensionsRepository {
  _Former(this.applicant);
  final String applicant;

  @override
  Future<Map<String, FormerSuspension>> load(String owner) async => {
    applicant: FormerSuspension(
      council: 'Synthetic Council',
      reason: 'Synthetic old reason',
      suspendedAt: DateTime(2026, 5, 1),
    ),
  };
}

const _admin = AccountStatus(
  role: AccountRole.admin,
  isActive: true,
  lawyerStatus: null,
  requiredConsentVersion: 'privacy-safety-v1',
  hasCurrentConsent: true,
);

const _suspended = AccountStatus(
  role: AccountRole.lawyer,
  isActive: true,
  lawyerStatus: LawyerApplicationStatus.suspended,
  requiredConsentVersion: 'privacy-safety-v1',
  hasCurrentConsent: true,
);

void main() {
  Future<RunningApp> profile(
    WidgetTester tester,
    _Deletion deletion, {
    AccountStatus account = eligibleCitizen,
    String path = citizenProfilePath,
    FakeEmergencyContactStore? contact,
  }) async {
    final app = await pumpApp(
      tester,
      account: account,
      overrides: [
        accountDeletionRepositoryProvider.overrideWithValue(deletion),
        if (contact != null)
          emergencyContactStoreProvider.overrideWithValue(contact),
      ],
    );
    await app.go(path);
    await tester.scrollUntilVisible(
      find.text('Delete my account'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    return app;
  }

  testWidgets('a citizen deletes the account after two confirmations', (
    tester,
  ) async {
    final deletion = _Deletion();
    final contact = FakeEmergencyContactStore()
      ..value = (owner: 'first', phone: '000-222');
    final app = await profile(tester, deletion, contact: contact);

    await app.tapText('Delete my account');
    expect(find.textContaining('your requests and notices'), findsOneWidget);
    // What stays, and what the others read.
    expect(
      find.textContaining('a code made from your Google sign-in'),
      findsOneWidget,
    );
    expect(find.textContaining('are told that your account'), findsOneWidget);
    expect(deletion.owners, isEmpty);
    await app.tapText('Continue');
    expect(find.text('This cannot be undone.'), findsOneWidget);
    expect(deletion.owners, isEmpty);
    await app.tapText('Delete for good');

    expect(deletion.owners, hasLength(1));
    expect(app.session.signOuts, 1);
    expect(contact.value, isNull);
    expect(find.text('Your account was deleted.'), findsOneWidget);
  });

  testWidgets('either confirmation can be turned down', (tester) async {
    final deletion = _Deletion();
    final app = await profile(tester, deletion);

    await app.tapText('Delete my account');
    await app.tapText('Cancel');
    await app.tapText('Delete my account');
    await app.tapText('Continue');
    await app.tapText('Keep my account');

    expect(deletion.owners, isEmpty);
    expect(app.session.signOuts, 0);
  });

  testWidgets('a lawyer is told what clients keep', (tester) async {
    final app = await profile(
      tester,
      _Deletion(),
      account: verifiedLawyer,
      path: lawyerProfilePath,
    );
    await app.tapText('Delete my account');
    expect(find.textContaining('Clients keep the updates'), findsOneWidget);
    expect(
      find.textContaining('a code made from your Google sign-in'),
      findsOneWidget,
    );
    expect(find.textContaining('are told that you are not'), findsOneWidget);
  });

  testWidgets('the only admin is told why nothing happens', (tester) async {
    final deletion = _Deletion(AccountDeletionFailure.lastAdmin);
    final app = await pumpApp(
      tester,
      account: _admin,
      overrides: [
        accountDeletionRepositoryProvider.overrideWithValue(deletion),
      ],
    );
    await app.go(adminOverviewPath);
    await app.tapText('Settings');
    await app.tapText('Delete my account');
    await app.tapText('Continue');
    await app.tapText('Delete for good');

    expect(find.textContaining('the only admin'), findsOneWidget);
    expect(app.session.signOuts, 0);
  });

  for (final (name, screen, account) in [
    ('a suspended lawyer', const AccountScreen(), _suspended),
    (
      'someone who has not accepted the privacy text',
      const ConsentScreen(),
      const AccountStatus(
        role: AccountRole.citizen,
        isActive: true,
        lawyerStatus: null,
        requiredConsentVersion: 'privacy-safety-v1',
        hasCurrentConsent: false,
      ),
    ),
  ]) {
    testWidgets('$name can delete the account too', (tester) async {
      final session = FakeCitizenSession()..status = account;
      addTearDown(session.events.close);
      await pumpFeature(
        tester,
        screen: screen as Widget,
        overrides: signedInOverrides(session),
      );
      final menu = find.byType(HaqMenu);
      if (menu.evaluate().isNotEmpty) {
        await tester.tap(menu);
        await tester.pumpAndSettle();
      }
      expect(find.text('Delete my account'), findsOneWidget);
    });
  }

  testWidgets('the admin sees an old suspension of the same licence', (
    tester,
  ) async {
    final app = await pumpApp(
      tester,
      account: _admin,
      overrides: [
        formerSuspensionsRepositoryProvider.overrideWithValue(_Former('a0')),
      ],
    );
    await app.go(adminReviewPath);
    expect(find.textContaining('Synthetic old reason'), findsOneWidget);
  });
}
