import 'package:flutter_test/flutter_test.dart';
import 'package:haqsathi/app/router/route_access.dart';
import 'package:haqsathi/app/router/visited_screens.dart';
import 'package:haqsathi/features/account/data/suspension_reason_repository.dart';
import 'package:haqsathi/app/widgets/haq_parts.dart';
import 'package:haqsathi/features/account/domain/account_status.dart';
import 'package:haqsathi/features/account/presentation/account_screen.dart';
import 'package:haqsathi/features/admin/presentation/suspend_confirmation.dart';
import 'package:haqsathi/features/cases/data/phone_hearing_reminders.dart';
import 'package:haqsathi/features/discovery/data/supabase_lawyer_directory_repository.dart';
import 'package:haqsathi/features/discovery/presentation/lawyer_portfolio_screen.dart';
import 'package:haqsathi/features/emergency/data/emergency_contact_store.dart';
import 'package:haqsathi/features/lawyer_profile/data/lawyer_work_repository.dart';
import 'package:haqsathi/features/lawyer_profile/data/supabase_lawyer_profile_repository.dart';
import 'package:haqsathi/features/lawyer_profile/domain/lawyer_profile.dart';
import 'package:haqsathi/features/lawyer_profile/presentation/lawyer_work_screen.dart';
import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../support/app_harness.dart';
import '../support/design_frames.dart' show verifiedLawyer;
import '../support/fake_emergency_contact_store.dart';
import '../support/fake_hearing_reminders.dart';
import '../support/feature_test_harness.dart';
import '../support/profile_fakes.dart';
import 'discovery/request_sent_navigation_test.dart' show FakePortfolio;

class _Work implements LawyerWorkRepository {
  @override
  SupabaseClient get client => throw UnimplementedError();

  @override
  Future<void> decide(String owner, String requestId, bool accept) async {}

  @override
  Future<List<LawyerWorkItem>> load(
    String owner, {
    required bool cases,
  }) async => [
    if (!cases) const LawyerWorkItem(id: 'r1', title: 'x', status: 'sent'),
  ];
}

class _Profile implements LawyerProfileRepository {
  _Profile({this.city = 'Peshawar', this.areas = const [1], this.fee = 250000});
  String? city;
  List<int> areas;
  int fee;
  bool available = false;
  bool proBono = false;
  int updates = 0;

  @override
  Future<LawyerProfile> load(String owner) async => LawyerProfile(
    displayName: 'Synthetic Advocate',
    verifiedLicense: 'S-1',
    barCouncil: 'Synthetic Council',
    available: available,
    acceptsProBono: proBono,
    experienceYears: 3,
    consultationFeePaisa: fee,
    city: city,
    bio: null,
    officeAddress: null,
    officeHours: null,
    phone: null,
    emergencyPhone: null,
    officePinSharedAt: null,
    languages: const [],
    courts: const [],
    practiceAreaIds: areas,
    practiceAreas: const [LawyerPracticeArea(1, 'Criminal law', 'فوجداری')],
    education: null,
    caseHighlights: null,
  );

  @override
  Future<void> updateProfile(
    String owner, {
    required String? city,
    required String? bio,
    required String? officeAddress,
    required String? officeHours,
    required int experienceYears,
    required int consultationFeePaisa,
    required bool available,
    required bool acceptsProBono,
    required String? education,
    required String? caseHighlights,
  }) async {
    updates++;
    this.available = available;
    proBono = acceptsProBono;
    fee = consultationFeePaisa;
    this.city = city;
  }

  @override
  Never noSuchMethod(Invocation invocation) => throw UnimplementedError();
}

class _Reason implements SuspensionReasonRepository {
  @override
  Future<String?> reason(String owner) async => 'Synthetic reason';
}

const _suspended = AccountStatus(
  role: AccountRole.lawyer,
  isActive: true,
  lawyerStatus: LawyerApplicationStatus.suspended,
  requiredConsentVersion: 'privacy-safety-v1',
  hasCurrentConsent: true,
);

void main() {
  late FakeCitizenSession auth;
  setUp(() => auth = FakeCitizenSession()..status = verifiedLawyer);
  tearDown(() => auth.events.close());

  Future<void> requests(WidgetTester tester, _Profile profile) => pumpFeature(
    tester,
    screen: const LawyerWorkScreen(cases: false),
    overrides: [
      ...signedInOverrides(auth),
      lawyerWorkRepositoryProvider.overrideWithValue(_Work()),
      lawyerProfileRepositoryProvider.overrideWithValue(profile),
      hearingRemindersProvider.overrideWithValue(FakeHearingReminders()),
    ],
  );

  Finder available() =>
      find.widgetWithText(HaqSwitchRow, 'Available for new requests');

  group('Requests', () {
    testWidgets('says what keeps a new lawyer hidden', (tester) async {
      final profile = _Profile(city: null, areas: const [], fee: 0);
      await requests(tester, profile);

      expect(find.text('Citizens cannot see you yet.'), findsOneWidget);
      expect(
        find.text('Missing: city, practice area, consultation fee'),
        findsOneWidget,
      );
      await tester.tap(available());
      await settle(tester);
      expect(profile.updates, 0);
      expect(tester.widget<HaqSwitchRow>(available()).value, isFalse);
    });

    testWidgets('has the Available and free cases switches', (tester) async {
      final profile = _Profile();
      await requests(tester, profile);

      await tester.tap(available());
      await settle(tester);
      expect(profile.available, isTrue);
      expect(find.text('Citizens cannot see you yet.'), findsNothing);

      await tapText(tester, 'Take free cases (pro bono)');
      expect(profile.proBono, isTrue);
    });

    testWidgets('asks before a fee of 0 goes online', (tester) async {
      final profile = _Profile(fee: 0);
      await requests(tester, profile);

      await tester.tap(available());
      await settle(tester);
      expect(find.text('Offer free consultations?'), findsOneWidget);
      await tapText(tester, 'Go back');
      expect(profile.updates, 0);

      await tester.tap(available());
      await settle(tester);
      await tapText(tester, 'Yes, free');
      expect(profile.available, isTrue);
    });
  });

  group('the profile editor', () {
    Future<_Profile> save(
      WidgetTester tester,
      _Profile profile, {
      required Future<void> Function() change,
    }) async {
      final app = await pumpApp(
        tester,
        account: verifiedLawyer,
        overrides: [lawyerProfileRepositoryProvider.overrideWithValue(profile)],
      );
      await app.go(lawyerProfilePath);
      await app.tapText('Edit Profile');
      await change();
      await app.tapText('Save Profile Changes');
      return profile;
    }

    testWidgets('does not put a lawyer online without a city', (tester) async {
      final profile = await save(
        tester,
        _Profile(city: null),
        change: () async {
          await tester.ensureVisible(available());
          await tester.tap(available());
          await settle(tester);
        },
      );
      expect(profile.updates, 0);
      expect(
        find.text('To be Available, add your city and a practice area.'),
        findsOneWidget,
      );
    });

    testWidgets('lets a lawyer who is already online still save', (
      tester,
    ) async {
      final profile = await save(
        tester,
        _Profile(city: null)..available = true,
        change: () async {},
      );
      expect(profile.updates, 1);
    });

    testWidgets('asks before saving a fee of 0', (tester) async {
      final profile = await save(
        tester,
        _Profile(),
        change: () async {
          final fee = find.widgetWithText(
            TextFormField,
            'Consultation fee (PKR)',
          );
          await tester.ensureVisible(fee);
          await tester.enterText(fee, '0');
          await settle(tester);
        },
      );
      expect(find.text('Offer free consultations?'), findsOneWidget);
      expect(profile.updates, 0);
    });
  });

  testWidgets('a fee of 0 reads "Free"', (tester) async {
    auth.status = eligibleCitizen;
    await pumpFeature(
      tester,
      screen: const LawyerPortfolioScreen(lawyerId: 'L1'),
      overrides: [
        ...signedInOverrides(auth),
        lawyerPortfolioRepositoryProvider.overrideWithValue(FakePortfolio()),
      ],
    );
    expect(find.text('Free'), findsOneWidget);
    expect(find.text('Rs. 0'), findsNothing);
  });

  testWidgets('a suspended lawyer sees the reason', (tester) async {
    auth.status = _suspended;
    await pumpFeature(
      tester,
      screen: const AccountScreen(),
      overrides: [
        ...signedInOverrides(auth),
        suspensionReasonRepositoryProvider.overrideWithValue(_Reason()),
      ],
    );
    expect(find.textContaining('Synthetic reason'), findsOneWidget);
  });

  test('the suspend dialog warns not to name the person who reported', () {
    expect(
      suspensionLines('A', false, closesReport: true).join('\n'),
      contains('Do not name the person who reported'),
    );
  });

  test('the suspend dialog says what stays and what the others read', () {
    final lines = suspensionLines('A', false, closesReport: false).join('\n');
    expect(lines, contains('Accepted requests and shared cases stay.'));
    expect(lines, contains('not available, not why'));
  });

  testWidgets('the application form says what approval changes', (
    tester,
  ) async {
    final app = await pumpApp(tester, account: eligibleCitizen);
    await app.go(lawyerApplicationPath);
    expect(
      find.textContaining('this account becomes a lawyer account'),
      findsOneWidget,
    );
    expect(find.textContaining('that have no case will end'), findsOneWidget);
  });

  group('settings', () {
    testWidgets('of a citizen are on My Profile, the rest behind it', (
      tester,
    ) async {
      final app = await pumpApp(tester, account: eligibleCitizen);
      await app.go(citizenProfilePath);
      for (final text in ['Settings', 'Dark mode', 'More settings']) {
        expect(find.text(text), findsOneWidget);
      }
      await app.tapText('More settings');
      expect(app.path, settingsPath);
      expect(find.text('Sign out'), findsOneWidget);
    });

    for (final (who, account, path) in [
      ('a lawyer', verifiedLawyer, lawyerProfilePath),
      ('an administrator', _admin, adminOverviewPath),
    ]) {
      testWidgets('of $who are behind the three dots', (tester) async {
        final app = await pumpApp(tester, account: account);
        await app.go(path);
        expect(find.text('Dark mode'), findsNothing);
        await app.tap(find.byTooltip('Settings'));
        expect(app.path, settingsPath);
        expect(find.text('Dark mode'), findsOneWidget);
        expect(find.text('Sign out'), findsOneWidget);
      });
    }

    for (final (where, account, path) in [
      ('Requests', verifiedLawyer, lawyerRequestsPath),
      ('Cases', verifiedLawyer, lawyerCasesPath),
      ('the licence page', _admin, adminReviewPath),
    ]) {
      testWidgets('$where has no loose Sign out', (tester) async {
        final app = await pumpApp(tester, account: account);
        await app.go(path);
        expect(find.text('Sign out'), findsNothing);
      });
    }
  });

  testWidgets('signing out removes what the phone held for that person', (
    tester,
  ) async {
    final contact = FakeEmergencyContactStore()
      ..value = (owner: 'first', phone: '000-222');
    final reminders = FakeHearingReminders()
      ..set = [(caseId: 'c1', at: DateTime(2099))];
    final app = await pumpApp(
      tester,
      account: eligibleCitizen,
      overrides: [
        emergencyContactStoreProvider.overrideWithValue(contact),
        hearingRemindersProvider.overrideWithValue(reminders),
      ],
    );
    await app.go(citizenHistoryPath);
    await app.go(lawyerDirectoryPath);
    await app.go(settingsPath);
    await app.tapText('Sign out');

    expect(contact.value, isNull);
    expect(reminders.set, isEmpty);
    // Back does not lead the next person through this one's pages.
    expect(app.container.read(visitedScreensProvider).leave(), '/');
  });
}

const _admin = AccountStatus(
  role: AccountRole.admin,
  isActive: true,
  lawyerStatus: null,
  requiredConsentVersion: 'privacy-safety-v1',
  hasCurrentConsent: true,
);
