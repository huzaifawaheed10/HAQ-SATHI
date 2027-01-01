import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:haqsathi/app/widgets/haq_parts.dart';
import 'package:material_ui/material_ui.dart';
import 'package:haqsathi/app/haqsathi_app.dart';
import 'package:haqsathi/app/router/app_router.dart';
import 'package:haqsathi/app/router/route_access.dart';
import 'package:haqsathi/core/text/bidi_isolate.dart';
import 'package:haqsathi/features/account/presentation/account_resolution_controller.dart';
import 'package:haqsathi/features/auth/presentation/authentication_state.dart';
import 'package:haqsathi/features/auth/domain/authentication_repository.dart';
import 'package:haqsathi/features/account/data/supabase_account_status_repository.dart';
import 'package:haqsathi/features/account/domain/account_status.dart';
import 'package:haqsathi/features/auth/data/oauth_attempt_store.dart';
import 'package:haqsathi/features/auth/data/supabase_authentication_repository.dart';
import 'package:haqsathi/features/lawyer_profile/data/supabase_lawyer_profile_repository.dart';
import 'package:haqsathi/features/lawyer_profile/domain/lawyer_profile.dart';
import 'package:haqsathi/features/lawyer_profile/presentation/lawyer_profile_summary.dart';
import 'package:haqsathi/l10n/generated/app_localizations.dart';

import '../../support/fake_oauth_attempt_store.dart';
import '../../support/feature_test_harness.dart';
import '../../support/profile_fakes.dart';
import '../../support/account_home.dart';

class FakeLawyerProfile implements LawyerProfileRepository {
  int pinCalls = 0;
  Completer<LawyerProfile>? pendingLoad;
  String? contactPhone;
  String? contactEmergency;
  @override
  Future<LawyerProfile> load(String owner) async =>
      pendingLoad == null ? fixture : pendingLoad!.future;
  static const fixture = LawyerProfile(
    displayName: 'Synthetic Lawyer',
    verifiedLicense: 'TEST-1',
    barCouncil: 'Synthetic Council',
    available: true,
    acceptsProBono: false,
    experienceYears: 3,
    consultationFeePaisa: 10000,
    city: 'Synthetic City',
    bio: null,
    officeAddress: null,
    officeHours: null,
    phone: '12345',
    emergencyPhone: '67890',
    officePinSharedAt: null,
    languages: ['en'],
    courts: [],
    practiceAreaIds: [],
    practiceAreas: [],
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
  }) async {}
  @override
  Future<void> updateContacts(
    String owner, {
    required String? phone,
    required String? emergencyPhone,
  }) async {
    contactPhone = phone;
    contactEmergency = emergencyPhone;
  }

  @override
  Future<void> updateRelationships(
    String owner, {
    required LawyerProfile original,
    required List<String> languages,
    required List<String> courts,
    required List<int> practiceAreaIds,
  }) async {}
  @override
  Future<void> setOfficePin(
    String owner, {
    required bool share,
    double? latitude,
    double? longitude,
  }) async {
    pinCalls++;
  }
}

class DelayedLawyerSession extends FakeCitizenSession {
  Completer<AccountStatus>? pendingStatus;
  @override
  Future<AccountStatus> getMyAccountStatus() =>
      pendingStatus?.future ?? Future.value(status);
}

class PinnedLawyerProfile extends FakeLawyerProfile {
  @override
  Future<LawyerProfile> load(String owner) async => const LawyerProfile(
    displayName: 'Synthetic Lawyer',
    verifiedLicense: 'TEST-1',
    barCouncil: 'Synthetic Council',
    available: true,
    acceptsProBono: false,
    experienceYears: 3,
    consultationFeePaisa: 10000,
    city: null,
    bio: null,
    officeAddress: null,
    officeHours: null,
    phone: null,
    emergencyPhone: null,
    officePinSharedAt: '2026-12-01T09:00:00Z',
    languages: [],
    courts: [],
    practiceAreaIds: [],
    practiceAreas: [],
    education: null,
    caseHighlights: null,
  );
}

class FailingRelationships extends FakeLawyerProfile {
  @override
  Future<void> updateRelationships(
    String owner, {
    required LawyerProfile original,
    required List<String> languages,
    required List<String> courts,
    required List<int> practiceAreaIds,
  }) async => throw StateError('Synthetic partial failure');
}

class FailingContacts extends FakeLawyerProfile {
  @override
  Future<void> updateContacts(
    String owner, {
    required String? phone,
    required String? emergencyPhone,
  }) async {
    contactPhone = phone;
    contactEmergency = emergencyPhone;
    throw StateError('Synthetic uncertain contact result');
  }
}

class HighlightedLawyerProfile extends FakeLawyerProfile {
  @override
  Future<LawyerProfile> load(String owner) async => const LawyerProfile(
    displayName: 'Synthetic Lawyer',
    verifiedLicense: 'TEST-1',
    barCouncil: 'Synthetic Council',
    available: true,
    acceptsProBono: false,
    experienceYears: 3,
    consultationFeePaisa: 10000,
    city: null,
    bio: null,
    officeAddress: 'Chamber 14',
    officeHours: '09:00–15:00',
    phone: null,
    emergencyPhone: null,
    officePinSharedAt: null,
    languages: ['en'],
    courts: [],
    practiceAreaIds: [],
    practiceAreas: [],
    education: null,
    caseHighlights: 'First case\n\nSecond case',
  );
}

Future<void> pumpLawyerProfile(
  WidgetTester tester, {
  required FakeLawyerProfile repo,
  LawyerApplicationStatus? lawyerStatus = LawyerApplicationStatus.verified,
}) async {
  tester.view.physicalSize = const Size(900, 4000);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  final auth = FakeCitizenSession()
    ..status = AccountStatus(
      role: AccountRole.lawyer,
      isActive: true,
      lawyerStatus: lawyerStatus,
      requiredConsentVersion: 'privacy-safety-v1',
      hasCurrentConsent: true,
    );
  final container = ProviderContainer.test(
    overrides: [
      authenticationRepositoryProvider.overrideWithValue(auth),
      accountStatusRepositoryProvider.overrideWithValue(auth),
      oauthAttemptStoreProvider.overrideWithValue(FakeOAuthAttemptStore()),
      lawyerProfileRepositoryProvider.overrideWithValue(repo),
    ],
  );
  addTearDown(() => auth.events.close());
  await tester.pumpWidget(
    UncontrolledProviderScope(container: container, child: const HaqSathiApp()),
  );
  await tester.pumpAndSettle();
  await openAccountHome(tester);
  await tester.tap(find.text('My Profile'));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets(
    'a contact update that failed keeps the other number and says so',
    (tester) async {
      tester.view.physicalSize = const Size(900, 4000);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final auth = FakeCitizenSession()
        ..status = const AccountStatus(
          role: AccountRole.lawyer,
          isActive: true,
          lawyerStatus: LawyerApplicationStatus.verified,
          requiredConsentVersion: 'privacy-safety-v1',
          hasCurrentConsent: true,
        );
      final repo = FailingContacts();
      final container = ProviderContainer.test(
        overrides: [
          authenticationRepositoryProvider.overrideWithValue(auth),
          accountStatusRepositoryProvider.overrideWithValue(auth),
          oauthAttemptStoreProvider.overrideWithValue(FakeOAuthAttemptStore()),
          lawyerProfileRepositoryProvider.overrideWithValue(repo),
        ],
      );
      addTearDown(() => auth.events.close());
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const HaqSathiApp(),
        ),
      );
      await tester.pumpAndSettle();
      await openAccountHome(tester);
      await tester.tap(find.text('My Profile'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Edit Profile'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Edit Profile'));
      await tester.pumpAndSettle();
      await tester.enterText(fieldNamed('Phone'), '123456');
      tester.testTextInput.hide();
      await tester.ensureVisible(find.text('Save Profile Changes'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Save Profile Changes'));
      await tester.pumpAndSettle();
      expect(repo.contactPhone, '123456');
      expect(repo.contactEmergency, '67890');
      expect(
        find.text('Not everything was saved. Your text is kept. Save again.'),
        findsOneWidget,
      );
    },
  );
  testWidgets('withdrawing a pin requires explicit confirmation', (
    tester,
  ) async {
    final auth = FakeCitizenSession()
      ..status = const AccountStatus(
        role: AccountRole.lawyer,
        isActive: true,
        lawyerStatus: LawyerApplicationStatus.verified,
        requiredConsentVersion: 'privacy-safety-v1',
        hasCurrentConsent: true,
      );
    final repo = PinnedLawyerProfile();
    final container = ProviderContainer.test(
      overrides: [
        authenticationRepositoryProvider.overrideWithValue(auth),
        accountStatusRepositoryProvider.overrideWithValue(auth),
        oauthAttemptStoreProvider.overrideWithValue(FakeOAuthAttemptStore()),
        lawyerProfileRepositoryProvider.overrideWithValue(repo),
      ],
    );
    addTearDown(() => auth.events.close());
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const HaqSathiApp(),
      ),
    );
    await tester.pumpAndSettle();
    await openAccountHome(tester);
    await tester.tap(find.text('My Profile'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Edit Profile'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Edit Profile'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Stop sharing office pin'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Stop sharing office pin'));
    await tester.pumpAndSettle();
    expect(repo.pinCalls, 0);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(repo.pinCalls, 0);
    await tester.ensureVisible(find.text('Stop sharing office pin'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Stop sharing office pin'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Stop sharing'));
    await tester.pumpAndSettle();
    expect(repo.pinCalls, 1);
  });
  testWidgets(
    'denied location permission gives recovery guidance without sharing',
    (tester) async {
      final auth = FakeCitizenSession()
        ..status = const AccountStatus(
          role: AccountRole.lawyer,
          isActive: true,
          lawyerStatus: LawyerApplicationStatus.verified,
          requiredConsentVersion: 'privacy-safety-v1',
          hasCurrentConsent: true,
        );
      final repo = FakeLawyerProfile();
      final container = ProviderContainer.test(
        overrides: [
          authenticationRepositoryProvider.overrideWithValue(auth),
          accountStatusRepositoryProvider.overrideWithValue(auth),
          oauthAttemptStoreProvider.overrideWithValue(FakeOAuthAttemptStore()),
          lawyerProfileRepositoryProvider.overrideWithValue(repo),
        ],
      );
      const channel = MethodChannel('haqsathi/office_location');
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(
            channel,
            (_) async => throw PlatformException(code: 'permission_denied'),
          );
      addTearDown(() {
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(channel, null);
        auth.events.close();
      });
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const HaqSathiApp(),
        ),
      );
      await tester.pumpAndSettle();
      await openAccountHome(tester);
      await tester.tap(find.text('My Profile'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Edit Profile'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Edit Profile'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Share office location'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Share office location'));
      await tester.pumpAndSettle();
      expect(
        find.text(
          'Location unavailable. Check permission and location settings.',
        ),
        findsOneWidget,
      );
      expect(repo.pinCalls, 0);
    },
  );
  testWidgets('a save that failed halfway is not called saved', (tester) async {
    tester.view.physicalSize = const Size(900, 4000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final auth = FakeCitizenSession()
      ..status = const AccountStatus(
        role: AccountRole.lawyer,
        isActive: true,
        lawyerStatus: LawyerApplicationStatus.verified,
        requiredConsentVersion: 'privacy-safety-v1',
        hasCurrentConsent: true,
      );
    final repo = FailingRelationships();
    final container = ProviderContainer.test(
      overrides: [
        authenticationRepositoryProvider.overrideWithValue(auth),
        accountStatusRepositoryProvider.overrideWithValue(auth),
        oauthAttemptStoreProvider.overrideWithValue(FakeOAuthAttemptStore()),
        lawyerProfileRepositoryProvider.overrideWithValue(repo),
      ],
    );
    addTearDown(() => auth.events.close());
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const HaqSathiApp(),
      ),
    );
    await tester.pumpAndSettle();
    await openAccountHome(tester);
    await tester.tap(find.text('My Profile'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Edit Profile'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Edit Profile'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).first, 'Quetta');
    await tester.ensureVisible(find.text('Save Profile Changes'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save Profile Changes'));
    await tester.pumpAndSettle();
    expect(
      find.text('Not everything was saved. Your text is kept. Save again.'),
      findsOneWidget,
    );
    expect(repo.contactPhone, isNull);
  });
  testWidgets('late profile load is discarded after an account switch', (
    tester,
  ) async {
    final auth = FakeCitizenSession()
      ..status = const AccountStatus(
        role: AccountRole.lawyer,
        isActive: true,
        lawyerStatus: LawyerApplicationStatus.verified,
        requiredConsentVersion: 'privacy-safety-v1',
        hasCurrentConsent: true,
      );
    final repo = FakeLawyerProfile()..pendingLoad = Completer<LawyerProfile>();
    final container = ProviderContainer.test(
      overrides: [
        authenticationRepositoryProvider.overrideWithValue(auth),
        accountStatusRepositoryProvider.overrideWithValue(auth),
        oauthAttemptStoreProvider.overrideWithValue(FakeOAuthAttemptStore()),
        lawyerProfileRepositoryProvider.overrideWithValue(repo),
      ],
    );
    addTearDown(() => auth.events.close());
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const HaqSathiApp(),
      ),
    );
    // The lawyer lands on Requests, whose list waits behind a progress bar
    // for the held profile load, so it never settles; pump to the landing.
    String location() => container
        .read(appRouterProvider)
        .routerDelegate
        .currentConfiguration
        .last
        .matchedLocation;
    for (var i = 0; i < 50 && location() != lawyerRequestsPath; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(location(), lawyerRequestsPath);
    await openAccountHome(tester);
    await tester.tap(find.text('My Profile'));
    await tester.pump();
    auth.status = eligibleCitizen;
    auth.switchTo('second');
    await tester.pumpAndSettle();
    repo.pendingLoad!.complete(FakeLawyerProfile.fixture);
    await tester.pumpAndSettle();
    expect(find.text('Synthetic Lawyer'), findsNothing);
    expect(repo.pinCalls, 0);
  });
  testWidgets('location failure keeps the unsaved editor and shows recovery', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(900, 4000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final auth = FakeCitizenSession()
      ..status = const AccountStatus(
        role: AccountRole.lawyer,
        isActive: true,
        lawyerStatus: LawyerApplicationStatus.verified,
        requiredConsentVersion: 'privacy-safety-v1',
        hasCurrentConsent: true,
      );
    final repo = FakeLawyerProfile();
    final container = ProviderContainer.test(
      overrides: [
        authenticationRepositoryProvider.overrideWithValue(auth),
        accountStatusRepositoryProvider.overrideWithValue(auth),
        oauthAttemptStoreProvider.overrideWithValue(FakeOAuthAttemptStore()),
        lawyerProfileRepositoryProvider.overrideWithValue(repo),
      ],
    );
    const channel = MethodChannel('haqsathi/office_location');
    Object? asked;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async {
          asked = call.arguments;
          throw PlatformException(code: 'timeout');
        });
    addTearDown(() {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, null);
      auth.events.close();
    });
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const HaqSathiApp(),
      ),
    );
    await tester.pumpAndSettle();
    await openAccountHome(tester);
    await tester.tap(find.text('My Profile'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Edit Profile'));
    await tester.ensureVisible(find.text('Edit Profile'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Edit Profile'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).first, 'Unsaved city');
    tester.testTextInput.hide();
    await tester.scrollUntilVisible(
      find.text('Share office location'),
      400,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.text('Share office location'));
    await tester.pumpAndSettle();
    // Clients find the way with it.
    expect(asked, containsPair('exact', true));
    expect(find.text('Unsaved city'), findsOneWidget);
    expect(
      find.text(
        'Location unavailable. Check permission and location settings.',
      ),
      findsOneWidget,
    );
    expect(repo.pinCalls, 0);
  });
  testWidgets('office hours retain left-to-right time order in Urdu', (
    tester,
  ) async {
    final profile = await FakeLawyerProfile().load('owner');
    final withHours = LawyerProfile(
      displayName: profile.displayName,
      verifiedLicense: profile.verifiedLicense,
      barCouncil: profile.barCouncil,
      available: profile.available,
      acceptsProBono: profile.acceptsProBono,
      experienceYears: profile.experienceYears,
      consultationFeePaisa: profile.consultationFeePaisa,
      city: profile.city,
      bio: profile.bio,
      officeAddress: profile.officeAddress,
      officeHours: '09:00–15:00',
      phone: profile.phone,
      emergencyPhone: profile.emergencyPhone,
      officePinSharedAt: profile.officePinSharedAt,
      languages: profile.languages,
      courts: profile.courts,
      practiceAreaIds: profile.practiceAreaIds,
      practiceAreas: profile.practiceAreas,
      education: profile.education,
      caseHighlights: profile.caseHighlights,
    );
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('ur'),
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        home: Scaffold(
          body: SingleChildScrollView(
            child: LawyerProfileSummary(profile: withHours),
          ),
        ),
      ),
    );
    expect(
      tester.widget<Text>(find.text('09:00–15:00')).textDirection,
      TextDirection.ltr,
    );
  });
  testWidgets('leaving during location acquisition cancels without sharing', (
    tester,
  ) async {
    final auth = FakeCitizenSession()
      ..status = const AccountStatus(
        role: AccountRole.lawyer,
        isActive: true,
        lawyerStatus: LawyerApplicationStatus.verified,
        requiredConsentVersion: 'privacy-safety-v1',
        hasCurrentConsent: true,
      );
    final repo = FakeLawyerProfile();
    final container = ProviderContainer.test(
      overrides: [
        authenticationRepositoryProvider.overrideWithValue(auth),
        accountStatusRepositoryProvider.overrideWithValue(auth),
        oauthAttemptStoreProvider.overrideWithValue(FakeOAuthAttemptStore()),
        lawyerProfileRepositoryProvider.overrideWithValue(repo),
      ],
    );
    final location = Completer<Map<String, double>>();
    var cancelled = false;
    const channel = MethodChannel('haqsathi/office_location');
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async {
          if (call.method == 'cancelForegroundLocation') {
            cancelled = true;
            location.completeError(PlatformException(code: 'cancelled'));
            return null;
          }
          return location.future;
        });
    addTearDown(() {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, null);
      auth.events.close();
    });
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const HaqSathiApp(),
      ),
    );
    await tester.pumpAndSettle();
    await openAccountHome(tester);
    await tester.tap(find.text('My Profile'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Edit Profile'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Edit Profile'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Share office location'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Share office location'));
    await tester.pump();
    ProviderScope.containerOf(tester.element(find.byType(HaqSathiApp)))
        .read(appRouterProvider)
        .go('/account');
    await tester.pumpAndSettle();
    expect(cancelled, isTrue);
    expect(repo.pinCalls, 0);
  });
  testWidgets('server suspension during location request prevents sharing', (
    tester,
  ) async {
    final auth = FakeCitizenSession()
      ..status = const AccountStatus(
        role: AccountRole.lawyer,
        isActive: true,
        lawyerStatus: LawyerApplicationStatus.verified,
        requiredConsentVersion: 'privacy-safety-v1',
        hasCurrentConsent: true,
      );
    final repo = FakeLawyerProfile();
    final container = ProviderContainer.test(
      overrides: [
        authenticationRepositoryProvider.overrideWithValue(auth),
        accountStatusRepositoryProvider.overrideWithValue(auth),
        oauthAttemptStoreProvider.overrideWithValue(FakeOAuthAttemptStore()),
        lawyerProfileRepositoryProvider.overrideWithValue(repo),
      ],
    );
    final location = Completer<Map<String, double>>();
    const channel = MethodChannel('haqsathi/office_location');
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (_) => location.future);
    addTearDown(() {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, null);
      auth.events.close();
    });
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const HaqSathiApp(),
      ),
    );
    await tester.pumpAndSettle();
    await openAccountHome(tester);
    await tester.tap(find.text('My Profile'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Edit Profile'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Edit Profile'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Share office location'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Share office location'));
    await tester.pump();
    auth.status = const AccountStatus(
      role: AccountRole.lawyer,
      isActive: true,
      lawyerStatus: LawyerApplicationStatus.suspended,
      requiredConsentVersion: 'privacy-safety-v1',
      hasCurrentConsent: true,
    );
    location.complete({'latitude': 33.5, 'longitude': 73.1});
    await tester.pumpAndSettle();
    expect(find.textContaining('33.500000'), findsNothing);
    expect(repo.pinCalls, 0);
  });
  testWidgets(
    'returning from location permission keeps the confirmation flow',
    (tester) async {
      final auth = DelayedLawyerSession()
        ..status = const AccountStatus(
          role: AccountRole.lawyer,
          isActive: true,
          lawyerStatus: LawyerApplicationStatus.verified,
          requiredConsentVersion: 'privacy-safety-v1',
          hasCurrentConsent: true,
        );
      final repo = FakeLawyerProfile();
      final container = ProviderContainer.test(
        overrides: [
          authenticationRepositoryProvider.overrideWithValue(auth),
          accountStatusRepositoryProvider.overrideWithValue(auth),
          oauthAttemptStoreProvider.overrideWithValue(FakeOAuthAttemptStore()),
          lawyerProfileRepositoryProvider.overrideWithValue(repo),
        ],
      );
      final location = Completer<Map<String, double>>();
      const channel = MethodChannel('haqsathi/office_location');
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, (_) => location.future);
      addTearDown(() {
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(channel, null);
        auth.events.close();
      });
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const HaqSathiApp(),
        ),
      );
      await tester.pumpAndSettle();
      await openAccountHome(tester);
      await tester.tap(find.text('My Profile'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Edit Profile'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Edit Profile'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Share office location'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Share office location'));
      await tester.pump();
      auth.pendingStatus = Completer<AccountStatus>();
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pump();
      auth.pendingStatus!.complete(auth.status);
      await tester.pumpAndSettle();
      location.complete({'latitude': 33.5, 'longitude': 73.1});
      await tester.pumpAndSettle();
      expect(find.textContaining('33.500000'), findsOneWidget);
      expect(repo.pinCalls, 0);
    },
  );
  test(
    'profile owner requires matching active verified lawyer and consent',
    () {
      const auth = AuthenticationAuthenticated(AuthenticationIdentity('owner'));
      AccountReady account({
        AccountRole role = AccountRole.lawyer,
        LawyerApplicationStatus? status = LawyerApplicationStatus.verified,
        bool active = true,
        bool consent = true,
        String id = 'owner',
      }) => AccountReady(
        id,
        AccountStatus(
          role: role,
          isActive: active,
          lawyerStatus: status,
          requiredConsentVersion: 'privacy-safety-v1',
          hasCurrentConsent: consent,
        ),
      );
      expect(lawyerProfileOwner(account(), auth), 'owner');
      expect(lawyerProfileOwner(account(id: 'other'), auth), isNull);
      expect(lawyerProfileOwner(account(active: false), auth), isNull);
      expect(lawyerProfileOwner(account(consent: false), auth), isNull);
      expect(
        lawyerProfileOwner(
          account(status: LawyerApplicationStatus.suspended),
          auth,
        ),
        isNull,
      );
      expect(
        lawyerProfileOwner(
          account(role: AccountRole.citizen, status: null),
          auth,
        ),
        isNull,
      );
    },
  );
  testWidgets('verified owner reviews location and must confirm sharing', (
    tester,
  ) async {
    final auth = FakeCitizenSession()
      ..status = const AccountStatus(
        role: AccountRole.lawyer,
        isActive: true,
        lawyerStatus: LawyerApplicationStatus.verified,
        requiredConsentVersion: 'privacy-safety-v1',
        hasCurrentConsent: true,
      );
    final repo = FakeLawyerProfile();
    final container = ProviderContainer.test(
      overrides: [
        authenticationRepositoryProvider.overrideWithValue(auth),
        accountStatusRepositoryProvider.overrideWithValue(auth),
        oauthAttemptStoreProvider.overrideWithValue(FakeOAuthAttemptStore()),
        lawyerProfileRepositoryProvider.overrideWithValue(repo),
      ],
    );
    const channel = MethodChannel('haqsathi/office_location');
    var locationRequests = 0;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async {
          locationRequests++;
          return {'latitude': 33.5, 'longitude': 73.1};
        });
    addTearDown(() {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, null);
      auth.events.close();
    });
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const HaqSathiApp(),
      ),
    );
    await tester.pumpAndSettle();
    await openAccountHome(tester);
    await tester.tap(find.text('My Profile'));
    await tester.pumpAndSettle();
    expect(find.text('TEST-1', findRichText: true), findsNothing);
    expect(find.textContaining('TEST-1'), findsOneWidget);
    expect(find.text('Synthetic Lawyer'), findsOneWidget);
    expect(find.text('3 yrs'), findsOneWidget);
    expect(find.text('Rs.\u00A0100'), findsOneWidget);
    expect(find.text('Edit Profile'), findsOneWidget);
    expect(locationRequests, 0);
    await tester.ensureVisible(find.text('Edit Profile'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Edit Profile'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Share office location'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Share office location'));
    await tester.pumpAndSettle();
    expect(locationRequests, 1);
    expect(repo.pinCalls, 0);
    expect(find.textContaining('33.500000'), findsOneWidget);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(repo.pinCalls, 0);
    await tester.ensureVisible(find.text('Share office location'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Share office location'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Share location'));
    await tester.pumpAndSettle();
    expect(repo.pinCalls, 1);
    final phone = fieldNamed('Phone');
    await tester.ensureVisible(phone);
    await tester.pumpAndSettle();
    await tester.enterText(phone, '123456');
    // A field with the cursor scrolls itself back into view.
    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Save Profile Changes'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save Profile Changes'));
    await tester.pumpAndSettle();
    expect(repo.contactPhone, '123456');
    expect(repo.contactEmergency, '67890');
  });

  testWidgets(
    'read-only profile shows the design fields and no editor controls',
    (tester) async {
      await pumpLawyerProfile(tester, repo: FakeLawyerProfile());
      expect(find.text('License Verified'), findsOneWidget);
      expect(find.text('Edit Profile'), findsOneWidget);
      expect(find.text('Rs.\u00A0100'), findsOneWidget);
      expect(find.text('Chamber & Office Hours'), findsOneWidget);
      expect(find.text('Not set'), findsNWidgets(3));
      expect(find.byType(BackButton), findsNothing);
      expect(find.text('Phone'), findsNothing);
      expect(find.text('Emergency contact'), findsNothing);
      expect(find.text('Share office location'), findsNothing);
      expect(find.text('Save Profile Changes'), findsNothing);
      expect(find.text('Reload profile'), findsNothing);
    },
  );

  testWidgets('case highlights show one bullet per non-empty line', (
    tester,
  ) async {
    await pumpLawyerProfile(tester, repo: HighlightedLawyerProfile());
    expect(find.text(isolated('First case')), findsOneWidget);
    expect(find.text(isolated('Second case')), findsOneWidget);
    expect(tester.widget<HaqBullets>(find.byType(HaqBullets)).items, [
      isolated('First case'),
      isolated('Second case'),
    ]);
    expect(find.text(isolated('Chamber 14')), findsOneWidget);
    // No courts and no practice areas.
    expect(find.text('Not set'), findsOneWidget);
    expect(find.byType(HaqFact), findsNothing);
  });

  testWidgets('office hours with a day in front are listed by day', (
    tester,
  ) async {
    await pumpLawyerProfile(tester, repo: _HoursByDay());
    expect(find.text('Chamber & Office Hours'), findsOneWidget);
    expect(find.text('Pro Bono'), findsOneWidget);
    expect(
      [
        for (final row in tester.widgetList<HaqFact>(find.byType(HaqFact)))
          (row.label, row.value),
      ],
      [
        (isolated('Mon to Sat'), isolated('10 am to 5 pm')),
        (isolated('Sunday'), isolated('Closed')),
      ],
    );
    expect(find.text('41'), findsOneWidget);
  });
}

class _HoursByDay extends FakeLawyerProfile {
  @override
  Future<LawyerProfile> load(String owner) async => const LawyerProfile(
    displayName: 'Synthetic Lawyer',
    verifiedLicense: 'TEST-1',
    barCouncil: 'Synthetic Council',
    available: true,
    acceptsProBono: true,
    experienceYears: 3,
    consultationFeePaisa: 0,
    city: null,
    bio: null,
    officeAddress: null,
    officeHours: 'Mon to Sat: 10 am to 5 pm\nSunday: Closed',
    phone: null,
    emergencyPhone: null,
    officePinSharedAt: null,
    languages: [],
    courts: [],
    practiceAreaIds: [],
    practiceAreas: [],
    education: null,
    caseHighlights: null,
    casesHandled: 41,
  );
}
