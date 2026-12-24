import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:haqsathi/features/account/data/supabase_account_status_repository.dart';
import 'package:haqsathi/features/account/domain/account_status.dart';
import 'package:haqsathi/features/auth/data/oauth_attempt_store.dart';
import 'package:haqsathi/features/auth/data/supabase_authentication_repository.dart';
import 'package:haqsathi/features/lawyer_application/data/supabase_lawyer_application_repository.dart';
import 'package:haqsathi/features/lawyer_application/domain/lawyer_application.dart';
import 'package:haqsathi/features/lawyer_application/presentation/lawyer_application_controller.dart';

import '../../support/fake_oauth_attempt_store.dart';
import '../../support/profile_fakes.dart';

class FakeApplications implements LawyerApplicationRepository {
  LawyerApplication? current;
  Completer<LawyerApplication?>? loading;
  bool failLoad = false;
  Completer<void>? sending;
  bool fail = false;
  int submissions = 0;

  /// The name in the profile.
  String? name;

  /// What the last call carried.
  ({String fullName, String license, String barCouncil})? sent;
  @override
  Future<String?> savedName(String userId) async => name;

  @override
  Future<LawyerApplication?> load(String userId) async {
    if (failLoad) throw Exception('private');
    if (userId == 'second') return null;
    return loading == null ? current : await loading!.future;
  }

  @override
  Future<void> submit(
    String userId, {
    required String fullName,
    required String license,
    required String barCouncil,
  }) async {
    submissions++;
    sent = (fullName: fullName, license: license, barCouncil: barCouncil);
    if (fail) throw Exception('private');
    await sending?.future;
  }
}

void main() {
  late FakeCitizenSession auth;
  late FakeApplications apps;
  late ProviderContainer container;
  final provider = lawyerApplicationControllerProvider;
  Future<void> settle() async {
    await Future<void>.delayed(Duration.zero);
    await container.pump();
    await Future<void>.delayed(Duration.zero);
  }

  ApplicationReady ready() => container.read(provider) as ApplicationReady;

  setUp(() {
    auth = FakeCitizenSession();
    apps = FakeApplications();
    container = ProviderContainer.test(
      overrides: [
        authenticationRepositoryProvider.overrideWithValue(auth),
        accountStatusRepositoryProvider.overrideWithValue(auth),
        oauthAttemptStoreProvider.overrideWithValue(FakeOAuthAttemptStore()),
        lawyerApplicationRepositoryProvider.overrideWithValue(apps),
      ],
    );
    container.listen(provider, (_, _) {});
  });
  tearDown(() => auth.events.close());

  test('validates required single-line values and exact limits', () {
    expect(validApplicationField('  ', 120), isFalse);
    expect(validApplicationField('a\nb', 120), isFalse);
    expect(validApplicationField('ا' * 120, 120), isTrue);
    expect(validApplicationField('ا' * 121, 120), isFalse);
  });

  test('a full name needs a letter, on one line, up to 120 characters', () {
    expect(validFullName('Synthetic Applicant'), isTrue);
    expect(validFullName('عائشہ خان'), isTrue);
    expect(validFullName('ا' * 120), isTrue);
    expect(validFullName('ا' * 121), isFalse);
    expect(validFullName(''), isFalse);
    expect(validFullName('   '), isFalse);
    expect(validFullName('0300 0000000'), isFalse);
    expect(validFullName('\u200b\u200e'), isFalse);
    expect(validFullName('Synthetic\nApplicant'), isFalse);
  });

  test('the name from the profile comes with the application', () async {
    apps.name = 'Synthetic Applicant';
    await settle();
    expect(ready().savedName, 'Synthetic Applicant');
  });

  test('the name goes in the same call as the licence and council', () async {
    await settle();
    await container
        .read(provider.notifier)
        .submit(
          ready(),
          fullName: ' Synthetic Applicant ',
          license: ' ABC ',
          council: ' Council ',
        );
    expect(apps.submissions, 1);
    expect(apps.sent, (
      fullName: 'Synthetic Applicant',
      license: 'ABC',
      barCouncil: 'Council',
    ));
  });

  test('nothing is sent without a name', () async {
    await settle();
    await container
        .read(provider.notifier)
        .submit(ready(), fullName: ' ', license: 'ABC', council: 'Council');
    expect(apps.submissions, 0);
  });

  test('prevents duplicate submission while pending', () async {
    await settle();
    apps.sending = Completer<void>();
    final original = ready();
    final future = container
        .read(provider.notifier)
        .submit(original, fullName: 'Name', license: 'ABC', council: 'Council');
    await container
        .read(provider.notifier)
        .submit(original, fullName: 'Name', license: 'ABC', council: 'Council');
    expect(ready().submitting, isTrue);
    expect(apps.submissions, 1);
    apps.sending!.complete();
    await future;
  });

  test(
    'an uncertain response prevents a second submission until refreshed',
    () async {
      await settle();
      apps.fail = true;
      final original = ready();
      await container
          .read(provider.notifier)
          .submit(
            original,
            fullName: 'Name',
            license: 'ABC',
            council: 'Council',
          );
      expect((container.read(provider) as ApplicationError).uncertain, isTrue);
      await container
          .read(provider.notifier)
          .submit(
            original,
            fullName: 'Name',
            license: 'ABC',
            council: 'Council',
          );
      expect(apps.submissions, 1);
    },
  );

  test(
    'account switch drops a late response and cannot submit for the new user',
    () async {
      apps.loading = Completer<LawyerApplication?>();
      await settle();
      auth.switchTo('second');
      await settle();
      apps.loading!.complete(
        const LawyerApplication(
          status: ApplicationStatus.rejected,
          license: 'PRIVATE',
          barCouncil: 'PRIVATE',
          rejectionReason: 'PRIVATE',
        ),
      );
      await settle();
      expect(
        (container.read(provider) as ApplicationReady).application,
        isNull,
      );
      expect(apps.submissions, 0);
    },
  );

  test('pending application blocks resubmission', () async {
    auth.status = const AccountStatus(
      role: AccountRole.citizen,
      isActive: true,
      lawyerStatus: LawyerApplicationStatus.pending,
      requiredConsentVersion: 'privacy-safety-v1',
      hasCurrentConsent: true,
    );
    apps.current = const LawyerApplication(
      status: ApplicationStatus.pending,
      license: 'X',
      barCouncil: 'Y',
    );
    await settle();
    await container
        .read(provider.notifier)
        .submit(ready(), fullName: 'Name', license: 'ABC', council: 'Council');
    expect(apps.submissions, 0);
  });
}
