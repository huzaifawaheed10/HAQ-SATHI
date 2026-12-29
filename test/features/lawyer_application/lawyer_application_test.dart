import 'dart:async';
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:haqsathi/features/account/data/supabase_account_status_repository.dart';
import 'package:haqsathi/features/account/domain/account_status.dart';
import 'package:haqsathi/features/auth/data/oauth_attempt_store.dart';
import 'package:haqsathi/features/auth/data/supabase_authentication_repository.dart';
import 'package:haqsathi/features/lawyer_application/data/supabase_lawyer_application_repository.dart';
import 'package:haqsathi/features/lawyer_application/domain/lawyer_application.dart';
import 'package:haqsathi/features/lawyer_application/presentation/lawyer_application_controller.dart';
import 'package:haqsathi/features/lawyer_profile/domain/lawyer_profile.dart';

import '../../support/fake_oauth_attempt_store.dart';
import '../../support/profile_fakes.dart';

class FakeApplications implements LawyerApplicationRepository {
  LawyerApplication? current;
  Completer<LawyerApplication?>? loading;
  bool failLoad = false;
  Completer<void>? sending;
  bool fail = false;

  /// The photo does not arrive.
  bool failPhoto = false;
  int submissions = 0;

  /// What the profile knows.
  String? name;
  String? city;
  List<LawyerPracticeArea> areas = const [
    LawyerPracticeArea(1, 'Criminal law', 'فوجداری قانون'),
    LawyerPracticeArea(2, 'Family law', 'خاندانی قانون'),
  ];

  /// What the last call carried.
  ApplicationEntries? sent;

  /// The photo that the last call named as the one before.
  String? before;

  @override
  Future<Applicant> applicant(String userId) async =>
      (name: name, city: city, areas: areas);

  @override
  Future<LawyerApplication?> load(String userId) async {
    if (failLoad) throw Exception('private');
    if (userId == 'second') return null;
    return loading == null ? current : await loading!.future;
  }

  @override
  Future<void> submit(
    String userId,
    ApplicationEntries entries, {
    String? before,
  }) async {
    submissions++;
    sent = entries;
    this.before = before;
    if (failPhoto) throw const BarCardNotSent();
    if (fail) throw Exception('private');
    await sending?.future;
  }
}

/// A whole application. Each test changes what it is about.
ApplicationEntries _entries({
  String fullName = 'Name',
  String city = 'Peshawar',
  String license = 'ABC',
  String barCouncil = 'Council',
  int? practiceAreaId = 1,
  String education = 'LLB',
  String? barCardPath,
  Uint8List? photo,
}) => ApplicationEntries(
  fullName: fullName,
  city: city,
  license: license,
  barCouncil: barCouncil,
  practiceAreaId: practiceAreaId,
  education: education,
  barCardPath: barCardPath,
  photo: photo,
);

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

  test('what the profile knows comes with the application', () async {
    apps
      ..name = 'Synthetic Applicant'
      ..city = 'Peshawar';
    await settle();
    final applicant = ready().applicant!;
    expect(applicant.name, 'Synthetic Applicant');
    expect(applicant.city, 'Peshawar');
    expect(applicant.areas.map((area) => area.id), [1, 2]);
  });

  test('everything goes in one call, without the spaces around it', () async {
    await settle();
    await container
        .read(provider.notifier)
        .submit(
          ready(),
          _entries(
            fullName: ' Synthetic Applicant ',
            city: ' Hangu ',
            license: ' ABC ',
            barCouncil: ' Council ',
            practiceAreaId: 2,
            education: ' LLB, Synthetic University ',
          ),
        );
    expect(apps.submissions, 1);
    final sent = apps.sent!;
    expect(sent.fullName, 'Synthetic Applicant');
    expect(sent.city, 'Hangu');
    expect(sent.license, 'ABC');
    expect(sent.barCouncil, 'Council');
    expect(sent.practiceAreaId, 2);
    expect(sent.education, 'LLB, Synthetic University');
    expect(sent.photo, isNull);
    expect(apps.before, isNull);
  });

  test('nothing is sent while something is missing', () async {
    await settle();
    for (final entries in [
      _entries(fullName: ' '),
      _entries(city: ' '),
      _entries(license: ' '),
      _entries(barCouncil: ' '),
      _entries(practiceAreaId: null),
      _entries(education: ' '),
      _entries(education: 'x' * 301),
    ]) {
      await container.read(provider.notifier).submit(ready(), entries);
    }
    expect(apps.submissions, 0);
  });

  test('a photo that does not arrive leaves the form open', () async {
    await settle();
    apps.failPhoto = true;
    final photo = Uint8List.fromList([1, 2, 3]);
    await container
        .read(provider.notifier)
        .submit(ready(), _entries(photo: photo));
    expect(ready().photoFailed, isTrue);
    expect(ready().submitting, isFalse);
    expect(ready().applicant, isNotNull);

    // Nothing had reached the application, so it can be sent again at once.
    apps.failPhoto = false;
    await container
        .read(provider.notifier)
        .submit(ready(), _entries(photo: photo));
    expect(apps.submissions, 2);
  });

  test('the photo of the last application is named with the new one', () async {
    auth.status = const AccountStatus(
      role: AccountRole.citizen,
      isActive: true,
      lawyerStatus: LawyerApplicationStatus.rejected,
      requiredConsentVersion: 'privacy-safety-v1',
      hasCurrentConsent: true,
    );
    apps.current = const LawyerApplication(
      status: ApplicationStatus.rejected,
      license: 'X',
      barCouncil: 'Y',
      rejectionReason: 'Synthetic reason',
      barCardPath: 'synthetic-citizen/old.jpg',
    );
    await settle();
    await container.read(provider.notifier).submit(ready(), _entries());
    expect(apps.before, 'synthetic-citizen/old.jpg');
  });

  test('prevents duplicate submission while pending', () async {
    await settle();
    apps.sending = Completer<void>();
    final original = ready();
    final future = container
        .read(provider.notifier)
        .submit(original, _entries());
    await container.read(provider.notifier).submit(original, _entries());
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
      await container.read(provider.notifier).submit(original, _entries());
      expect((container.read(provider) as ApplicationError).uncertain, isTrue);
      await container.read(provider.notifier).submit(original, _entries());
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
    await container.read(provider.notifier).submit(ready(), _entries());
    expect(apps.submissions, 0);
  });
}
