import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:haqsathi/core/theme/haq_icons.dart';
import 'package:material_ui/material_ui.dart';

import 'package:haqsathi/app/widgets/haq_controls.dart';
import 'package:haqsathi/app/connectivity/connectivity_status.dart';
import 'package:haqsathi/app/haqsathi_app.dart';
import 'package:haqsathi/app/router/app_router.dart';
import 'package:haqsathi/app/router/route_access.dart';
import 'package:haqsathi/app/settings/preference_store.dart';
import 'package:haqsathi/features/account/data/supabase_account_status_repository.dart';
import 'package:haqsathi/features/account/data/supabase_consent_repository.dart';
import 'package:haqsathi/features/account/domain/account_status.dart';
import 'package:haqsathi/features/account/presentation/development_consent.dart';
import 'package:haqsathi/features/account/domain/consent_repository.dart';
import 'package:haqsathi/features/auth/data/supabase_authentication_repository.dart';
import 'package:haqsathi/features/auth/domain/authentication_failure.dart';
import 'package:haqsathi/features/auth/domain/authentication_repository.dart';
import 'package:haqsathi/features/auth/data/oauth_attempt_store.dart';
import 'package:haqsathi/features/auth/presentation/authentication_controller.dart';
import 'package:haqsathi/features/auth/domain/oauth_attempt.dart';
import 'package:haqsathi/features/emergency/presentation/emergency_guide_screen.dart';
import 'package:haqsathi/features/lawyer_application/data/supabase_lawyer_application_repository.dart';
import 'package:haqsathi/features/legal/presentation/legal_text.dart';
import 'package:haqsathi/features/profile/domain/citizen_profile.dart';
import 'package:haqsathi/features/rights/presentation/ask_rights_screen.dart';

import '../support/fake_oauth_attempt_store.dart';
import '../support/fake_phone_sign_in.dart';
import '../support/account_home.dart';
import '../support/memory_preferences.dart';
import '../support/profile_fakes.dart';
import 'lawyer_application/lawyer_application_test.dart' show FakeApplications;

class FakeAuth implements AuthenticationRepository {
  final events = StreamController<AuthenticationEvent>.broadcast(sync: true);
  final launches = <AuthenticationProvider>[];
  Completer<void>? launch;
  AuthenticationFailure? failure;
  int signOuts = 0;
  @override
  Stream<AuthenticationEvent> get changes => events.stream;
  @override
  Future<AuthenticationIdentity?> restoreSession() async => null;
  @override
  Future<void> startSignIn(AuthenticationProvider provider) async {
    launches.add(provider);
    if (failure case final error?) throw error;
    await launch?.future;
  }

  @override
  Future<void> signOut() async {
    signOuts++;
    events.add(const AuthenticationEvent.signedOut());
  }
}

class _Network implements ConnectivityRepository {
  bool online = true;
  @override
  Future<bool> isOnline() async => online;
  @override
  Stream<bool> onlineChanges() => const Stream.empty();
}

class FakeAccounts implements AccountStatusRepository {
  AccountStatus current = account(consent: false);
  Completer<AccountStatus>? request;
  bool fails = false;
  int calls = 0;
  @override
  Future<AccountStatus> getMyAccountStatus() async {
    calls++;
    if (fails) throw Exception('private backend information');
    return request == null ? current : await request!.future;
  }
}

class FakeConsent implements ConsentRepository {
  final versions = <String>[];
  Completer<void>? request;
  bool fails = false;
  @override
  Future<void> accept(String version) async {
    versions.add(version);
    if (fails) throw Exception('private backend information');
    await request?.future;
  }
}

AccountStatus account({
  bool consent = true,
  bool active = true,
  String version = 'privacy-safety-v1',
  AccountRole role = AccountRole.citizen,
  LawyerApplicationStatus? lawyerStatus,
}) => AccountStatus(
  role: role,
  isActive: active,
  lawyerStatus: lawyerStatus,
  requiredConsentVersion: version,
  hasCurrentConsent: consent,
);

void main() {
  late FakeAuth auth;
  late FakeAccounts accounts;
  late FakeConsent consent;
  late FakeApplications applications;
  late FakeProfiles profiles;
  late FakeOAuthAttemptStore attempts;
  late _Network network;
  late MemoryPreferences preferences;
  late FakePhoneSignIn phone;

  Future<void> start(WidgetTester tester, {DateTime Function()? clock}) async {
    // Tall, so that the whole page is built.
    tester.view.physicalSize = const Size(1080, 3200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authenticationRepositoryProvider.overrideWithValue(auth),
          oauthAttemptStoreProvider.overrideWithValue(attempts),
          connectivityRepositoryProvider.overrideWithValue(network),
          preferenceStoreProvider.overrideWithValue(
            PreferenceStore(preferences),
          ),
          suggestedNameProvider.overrideWithValue('Synthetic Google Name'),
          ...phone.overrides(ways: AuthenticationProvider.values.toSet()),
          if (clock != null) oauthClockProvider.overrideWithValue(clock),
          accountStatusRepositoryProvider.overrideWithValue(accounts),
          ...landingOverrides(profiles: profiles),
          consentRepositoryProvider.overrideWithValue(consent),
          lawyerApplicationRepositoryProvider.overrideWithValue(applications),
        ],
        child: const HaqSathiApp(),
      ),
    );
    await tester.pumpAndSettle();
  }

  String location(WidgetTester tester) =>
      ProviderScope.containerOf(tester.element(find.byType(HaqSathiApp)))
          .read(appRouterProvider)
          .routerDelegate
          .currentConfiguration
          .uri
          .path;

  Future<void> signInEvent(WidgetTester tester) async {
    auth.events.add(
      const AuthenticationEvent.authenticated(
        AuthenticationIdentity('synthetic'),
      ),
    );
    await tester.pump();
    await tester.pump();
  }

  setUp(() {
    auth = FakeAuth();
    accounts = FakeAccounts();
    consent = FakeConsent();
    applications = FakeApplications();
    profiles = FakeProfiles();
    attempts = FakeOAuthAttemptStore();
    network = _Network();
    preferences = MemoryPreferences();
    phone = FakePhoneSignIn();
  });
  tearDown(() async {
    await auth.events.close();
  });

  Future<void> press(WidgetTester tester, String label) async {
    if (find.text(label).evaluate().isEmpty) {
      await tester.scrollUntilVisible(
        find.text(label),
        200,
        scrollable: find.byType(Scrollable).first,
      );
    }
    await tester.ensureVisible(find.text(label));
    await tester.pumpAndSettle();
    await tester.tap(find.text(label));
    await tester.pumpAndSettle();
  }

  /// Signs up with [card] and comes back from the browser.
  Future<void> signUp(WidgetTester tester, String card) async {
    await start(tester);
    await press(tester, card);
    await press(tester, 'Google');
    await signInEvent(tester);
    await tester.pumpAndSettle();
  }

  bool chosen(WidgetTester tester, String card) => tester
      .widget<Semantics>(
        find
            .ancestor(
              of: find.text(card),
              matching: find.byWidgetPredicate(
                (widget) =>
                    widget is Semantics && widget.properties.selected != null,
              ),
            )
            .first,
      )
      .properties
      .selected!;

  group('sign-up', () {
    testWidgets('is the first screen, with the three cards of the design and '
        'Citizen chosen', (tester) async {
      await start(tester);

      expect(location(tester), '/auth');
      expect(chosen(tester, 'Citizen'), isTrue);
      for (final icon in [
        Icons.person_outline,
        Icons.business_center_outlined,
        Icons.verified_user_outlined,
      ]) {
        expect(
          find.descendant(
            of: find.byType(OutlinedButton),
            matching: find.byIcon(icon),
          ),
          findsOneWidget,
        );
      }
      expect(chosen(tester, 'Lawyer'), isFalse);
      expect(chosen(tester, 'Admin'), isFalse);
      expect(find.byType(FilledButton), findsOneWidget);

      await press(tester, 'Admin');
      expect(chosen(tester, 'Admin'), isTrue);
      expect(chosen(tester, 'Citizen'), isFalse);
      expect(auth.launches, isEmpty);
    });

    testWidgets('coming back from Google without signing in costs nothing', (
      tester,
    ) async {
      await start(tester);
      await press(tester, 'Lawyer');
      await press(tester, 'Google');

      expect(chosen(tester, 'Lawyer'), isTrue);
      expect(find.textContaining('browser'), findsNothing);

      await press(tester, 'Google');
      expect(auth.launches, hasLength(2));
      expect(attempts.value?.intent, RegistrationIntent.lawyer);
    });

    testWidgets('the card of a try made before a restart is still chosen', (
      tester,
    ) async {
      attempts.value = OAuthAttempt(
        startedAt: DateTime.now().toUtc(),
        provider: 'google',
        intent: RegistrationIntent.lawyer,
      );
      await start(tester);

      expect(chosen(tester, 'Lawyer'), isTrue);
    });

    testWidgets('the Admin card and "Sign in" only open the sign-in', (
      tester,
    ) async {
      await start(tester);
      await press(tester, 'Admin');
      await press(tester, 'Google');
      expect(auth.launches, [AuthenticationProvider.google]);
      expect(attempts.value?.intent, isNull);

      await tester.tapOnText(find.textRange.ofSubstring('Sign in'));
      await tester.pumpAndSettle();
      await press(tester, 'Google');
      expect(auth.launches, hasLength(2));
      expect(attempts.value?.intent, isNull);
    });

    testWidgets('the Admin card makes nobody an administrator', (tester) async {
      accounts.current = account();
      await signUp(tester, 'Admin');
      expect(location(tester), lawyerDirectoryPath);
    });

    testWidgets('the terms, the policy, the rights and the guide open without '
        'an account', (tester) async {
      await start(tester);
      for (final (words, title) in [
        ('terms', 'Terms of use'),
        ('privacy policy', 'Privacy policy'),
      ]) {
        await tester.tapOnText(find.textRange.ofSubstring(words));
        await tester.pumpAndSettle();
        expect(find.text(title), findsOneWidget);
        await tester.tap(find.byType(BackButton));
        await tester.pumpAndSettle();
      }
      await press(tester, 'Know your rights.\nReach a verified lawyer.');
      expect(find.byType(AskRightsScreen), findsOneWidget);
      await press(tester, 'Emergency');
      expect(find.byType(EmergencyGuideScreen), findsOneWidget);
    });

    testWidgets('without internet it says so and opens no browser', (
      tester,
    ) async {
      network.online = false;
      await start(tester);
      await press(tester, 'Citizen');
      await press(tester, 'Google');

      expect(auth.launches, isEmpty);
      expect(
        find.text(
          'Connection unavailable. Check your connection and try again.',
        ),
        findsOneWidget,
      );
    });
  });

  group('About you', () {
    setUp(() {
      accounts.current = account();
      profiles.first = const CitizenProfile();
    });

    testWidgets('a new citizen saves a name and a city, then finds a lawyer', (
      tester,
    ) async {
      await signUp(tester, 'Citizen');

      expect(location(tester), aboutYouPath);
      expect(find.text('About you'), findsWidgets);
      expect(
        find.widgetWithText(TextField, 'Synthetic Google Name'),
        findsOneWidget,
      );
      await press(tester, 'Save and continue');

      expect(profiles.details.single.name, 'Synthetic Google Name');
      expect(location(tester), lawyerDirectoryPath);
    });

    testWidgets('it can be skipped, and nothing is saved', (tester) async {
      await signUp(tester, 'Citizen');
      await press(tester, 'Skip for now');

      expect(profiles.details, isEmpty);
      expect(location(tester), lawyerDirectoryPath);
    });

    testWidgets('"I am a lawyer" opens the application form', (tester) async {
      await signUp(tester, 'Citizen');
      await press(tester, 'I am a lawyer');

      expect(location(tester), lawyerApplicationPath);
    });

    testWidgets('a name that is saved already is not asked again', (
      tester,
    ) async {
      profiles.first = const CitizenProfile(displayName: 'Synthetic Person');
      await signUp(tester, 'Citizen');

      expect(location(tester), lawyerDirectoryPath);
      expect(find.text('About you'), findsNothing);
    });

    testWidgets('the Lawyer card opens the application form', (tester) async {
      await signUp(tester, 'Lawyer');

      expect(location(tester), lawyerApplicationPath);
      expect(applications.submissions, 0);
    });

    group('by phone', () {
      /// Signs up with a code, as [card].
      Future<void> byPhone(WidgetTester tester, String card) async {
        phone.onSignedIn = () => auth.events.add(
          const AuthenticationEvent.authenticated(
            AuthenticationIdentity('synthetic'),
          ),
        );
        await start(tester);
        await press(tester, card);
        final fields = find.byType(TextField);
        await tester.enterText(fields.at(0), 'Synthetic Phone Name');
        await tester.enterText(fields.at(1), '300 1234567');
        await press(tester, 'Send code');
        await tester.enterText(fields.at(2), '123456');
        await tester.pump();
        await press(tester, 'Continue');
      }

      testWidgets('the typed name goes into the profile, after the consent', (
        tester,
      ) async {
        accounts.current = account(consent: false);
        await byPhone(tester, 'Citizen');
        expect(find.text('Privacy & Safety'), findsOneWidget);
        expect(profiles.details, isEmpty);

        accounts.current = account();
        await press(tester, 'I Understand & Enter');
        expect(profiles.details.single, (
          id: 'synthetic',
          name: 'Synthetic Phone Name',
          city: null,
        ));
        // Nothing is asked again.
        expect(location(tester), lawyerDirectoryPath);
      });

      testWidgets('a lawyer gets to the application', (tester) async {
        await byPhone(tester, 'Lawyer');
        expect(profiles.details.single.name, 'Synthetic Phone Name');
        expect(location(tester), lawyerApplicationPath);
      });

      testWidgets('a name that is saved already stays', (tester) async {
        profiles.first = const CitizenProfile(
          displayName: 'Synthetic Person',
          city: 'Peshawar',
        );
        await byPhone(tester, 'Citizen');
        expect(profiles.details, isEmpty);
        expect(location(tester), lawyerDirectoryPath);
      });

      testWidgets('a name that could not be saved is asked for', (
        tester,
      ) async {
        profiles.detailsError = StateError('no connection');
        await byPhone(tester, 'Citizen');
        expect(location(tester), aboutYouPath);
        expect(
          find.widgetWithText(TextField, 'Synthetic Phone Name'),
          findsOneWidget,
        );
      });
    });

    testWidgets('it comes after the privacy page', (tester) async {
      accounts.current = account(consent: false);
      await signUp(tester, 'Citizen');
      expect(find.text('Privacy & Safety'), findsOneWidget);

      accounts.current = account();
      await press(tester, 'I Understand & Enter');
      expect(location(tester), aboutYouPath);
    });

    for (final (role, status, home) in [
      (
        AccountRole.lawyer,
        LawyerApplicationStatus.verified,
        lawyerRequestsPath,
      ),
      (AccountRole.admin, null, adminOverviewPath),
    ]) {
      for (final card in ['Citizen', 'Lawyer', 'Admin']) {
        testWidgets('an account that is ${role.name} goes to its own home '
            'after the $card card', (tester) async {
          accounts.current = account(role: role, lawyerStatus: status);
          await signUp(tester, card);

          expect(location(tester), home);
        });
      }
    }
  });

  testWidgets('while the browser opens it says so', (tester) async {
    await start(tester);
    auth.launch = Completer<void>();
    await tester.ensureVisible(find.text('Google'));
    await tester.tap(find.text('Google'));
    await tester.pump();
    expect(find.text('Opening sign-in…'), findsOneWidget);
    auth.launch!.complete();
    await tester.pumpAndSettle();
    expect(find.text('Opening sign-in…'), findsNothing);
    expect(auth.launches, [AuthenticationProvider.google]);
  });

  testWidgets('provider launch error is presented safely', (tester) async {
    await start(tester);
    auth.failure = const AuthenticationFailure(
      AuthenticationFailureKind.network,
    );
    await press(tester, 'Citizen');
    await press(tester, 'Google');
    expect(
      find.text('Connection unavailable. Check your connection and try again.'),
      findsOneWidget,
    );
    expect(auth.launches, [AuthenticationProvider.google]);
  });

  testWidgets('account loading, error, retry and inactive sign-out', (
    tester,
  ) async {
    await start(tester);
    accounts.request = Completer<AccountStatus>();
    await signInEvent(tester);
    await tester.pump(const Duration(seconds: 1));
    // The app waits on the start screen while the account is checked; a
    // failure then opens Account with the error and Try again.
    expect(find.byType(AppStartScreen), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    accounts.request!.completeError(Exception('private backend information'));
    await tester.pumpAndSettle();
    expect(
      find.text(
        'We could not check your account. Check your connection and try again.',
      ),
      findsOneWidget,
    );
    expect(find.textContaining('private backend'), findsNothing);
    accounts.request = null;
    accounts.current = account(active: false);
    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();
    expect(
      find.text('This account is inactive. Sign out or try again later.'),
      findsOneWidget,
    );
    await tester.tap(find.text('Sign out'));
    await tester.pumpAndSettle();
    expect(auth.signOuts, 1);
    expect(find.text('Google'), findsOneWidget);
  });

  testWidgets('a fresh sign-in opens Find a lawyer, not the Account page', (
    tester,
  ) async {
    accounts.current = account();
    await start(tester);
    await signInEvent(tester);
    await tester.pumpAndSettle();
    expect(location(tester), lawyerDirectoryPath);
    expect(find.text('Find a Lawyer'), findsWidgets);
    expect(find.text('You are signed in.'), findsNothing);
  });

  testWidgets('the consent page has the three cards of the design and one '
      'button', (tester) async {
    await start(tester);
    await signInEvent(tester);
    await tester.pumpAndSettle();

    expect(find.text('Privacy & Safety'), findsOneWidget);
    expect(find.text('2 / 2'), findsOneWidget);
    expect(find.text('Legal Information Only'), findsOneWidget);
    expect(find.text('Bar-Verified Advocates'), findsOneWidget);
    expect(find.text('Zero-Storage GPS'), findsOneWidget);
    // Not true while the summaries are drafts.
    expect(find.textContaining('Verified Constitution'), findsNothing);
    expect(find.byType(FilledButton), findsOneWidget);
    expect(find.byType(OutlinedButton), findsNothing);
    expect(find.byType(TextButton), findsNothing);
    // The pictures of the design: a book, a shield, a pin, and a check mark.
    for (final icon in [HaqIcons.book, HaqIcons.shield, HaqIcons.pin]) {
      expect(find.byIcon(icon), findsOneWidget);
    }
    expect(
      find.descendant(
        of: find.byType(FilledButton),
        matching: find.byIcon(HaqIcons.check),
      ),
      findsOneWidget,
    );
    expect(consent.versions, isEmpty);
  });

  testWidgets('entering accepts the privacy text and the terms', (
    tester,
  ) async {
    await start(tester);
    await signInEvent(tester);
    await tester.pumpAndSettle();
    consent.request = Completer<void>();
    await tester.tap(find.text('I Understand & Enter'));
    await tester.pump();
    expect(find.text('Saving your answer…'), findsOneWidget);
    expect(consent.versions, ['privacy-safety-v1']);
    expect(
      tester.widget<FilledButton>(find.byType(FilledButton)).onPressed,
      isNull,
    );
    accounts.current = account();
    consent.request!.complete();
    await tester.pumpAndSettle();
    await openAccountHome(tester);
    expect(find.text('You are signed in.'), findsOneWidget);
  });

  testWidgets('the full privacy text and the terms open from links', (
    tester,
  ) async {
    accounts.current = const AccountStatus(
      role: AccountRole.citizen,
      isActive: true,
      lawyerStatus: null,
      requiredConsentVersion: 'privacy-safety-v1',
      hasCurrentConsent: false,
      hasAcceptedTerms: false,
    );
    await start(tester);
    await signInEvent(tester);
    await tester.pumpAndSettle();

    await tester.tapOnText(find.textRange.ofSubstring('privacy text'));
    await tester.pumpAndSettle();
    for (final paragraph in developmentConsentParagraphs) {
      await tester.scrollUntilVisible(
        find.text(paragraph),
        200,
        scrollable: find.byType(Scrollable).last,
      );
    }
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    await tester.tapOnText(find.textRange.ofSubstring('terms of use'));
    await tester.pumpAndSettle();
    expect(find.byType(LegalText), findsOneWidget);
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    expect(find.text('I Understand & Enter'), findsOneWidget);
    expect(consent.versions, isEmpty);
  });

  testWidgets('the location switch is on at first and stays on the phone', (
    tester,
  ) async {
    await start(tester);
    await signInEvent(tester);
    await tester.pumpAndSettle();
    bool on() => tester.widget<HaqSwitch>(find.byType(HaqSwitch)).value;
    expect(on(), isTrue);

    await tester.tap(find.text('Zero-Storage GPS'));
    await tester.pumpAndSettle();
    expect(on(), isFalse);
    expect(preferences.values['ui.use_location'], 'false');
  });

  testWidgets('whoever does not agree finds the way out in the menu', (
    tester,
  ) async {
    await start(tester);
    await signInEvent(tester);
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('More'));
    await tester.pumpAndSettle();
    expect(find.text('Ask Rights'), findsOneWidget);
    expect(find.text('Emergency Guide'), findsOneWidget);
    expect(find.text('Delete my account'), findsOneWidget);

    await tester.tap(find.text('Sign out'));
    await tester.pumpAndSettle();
    expect(auth.signOuts, 1);
    expect(find.text('Google'), findsOneWidget);
    expect(consent.versions, isEmpty);
  });

  testWidgets('unknown consent version cannot be accepted', (tester) async {
    accounts.current = account(consent: false, version: 'unreviewed-v2');
    await start(tester);
    await signInEvent(tester);
    await tester.pumpAndSettle();
    expect(
      find.textContaining('cannot show the current privacy text'),
      findsOneWidget,
    );
    expect(find.text('I Understand & Enter'), findsNothing);
    expect(consent.versions, isEmpty);
  });

  testWidgets('consent failure is safe and can be retried explicitly', (
    tester,
  ) async {
    await start(tester);
    await signInEvent(tester);
    await tester.pumpAndSettle();
    consent.fails = true;
    await tester.scrollUntilVisible(find.text('I Understand & Enter'), 300);
    await tester.tap(find.text('I Understand & Enter'));
    await tester.pumpAndSettle();
    expect(
      find.text('We could not save your answer. Please try again.'),
      findsOneWidget,
    );
    expect(find.textContaining('private backend'), findsNothing);
    consent.fails = false;
    accounts.current = account();
    await tester.tap(find.text('I Understand & Enter'));
    await tester.pumpAndSettle();
    await openAccountHome(tester);
    expect(consent.versions, ['privacy-safety-v1', 'privacy-safety-v1']);
    expect(find.text('You are signed in.'), findsOneWidget);
  });

  testWidgets('late consent completion cannot restore a signed-out account', (
    tester,
  ) async {
    await start(tester);
    await signInEvent(tester);
    await tester.pumpAndSettle();
    consent.request = Completer<void>();
    await tester.scrollUntilVisible(find.text('I Understand & Enter'), 300);
    await tester.tap(find.text('I Understand & Enter'));
    await tester.pump();
    await tester.tap(find.byTooltip('More'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Sign out'));
    await tester.pumpAndSettle();
    final callsBeforeCompletion = accounts.calls;
    consent.request!.complete();
    await tester.pumpAndSettle();
    expect(find.text('Google'), findsOneWidget);
    expect(accounts.calls, callsBeforeCompletion);
  });

  testWidgets(
    'the full text on a narrow Urdu screen is the English one, and says so',
    (tester) async {
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1;
      tester.platformDispatcher.localesTestValue = const [Locale('ur')];
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
        tester.platformDispatcher.clearLocalesTestValue();
      });
      await start(tester);
      await signInEvent(tester);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      await tester.scrollUntilVisible(
        find.textContaining('رازداری کا متن'),
        200,
      );
      await tester.tapOnText(find.textRange.ofSubstring('رازداری کا متن'));
      await tester.pumpAndSettle();
      expect(find.textContaining('اردو متن کا جائزہ باقی ہے'), findsOneWidget);
      expect(
        find.textContaining('HaqSathi provides general legal information'),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('suspended lawyer gets a restricted state and can sign out', (
    tester,
  ) async {
    accounts.current = account(
      role: AccountRole.lawyer,
      lawyerStatus: LawyerApplicationStatus.suspended,
    );
    await start(tester);
    await signInEvent(tester);
    await tester.pumpAndSettle();
    expect(find.textContaining('lawyer account is suspended'), findsOneWidget);
    await tester.tap(find.text('Sign out'));
    await tester.pumpAndSettle();
    expect(find.text('Google'), findsOneWidget);
  });

  testWidgets('active suspended lawyer renews consent and remains restricted', (
    tester,
  ) async {
    accounts.current = account(
      role: AccountRole.lawyer,
      lawyerStatus: LawyerApplicationStatus.suspended,
      consent: false,
    );
    await start(tester);
    await signInEvent(tester);
    await tester.pumpAndSettle();
    expect(find.text('Privacy & Safety'), findsOneWidget);
    expect(find.textContaining('lawyer account is suspended'), findsOneWidget);
    expect(consent.versions, isEmpty);
    await tester.scrollUntilVisible(find.text('I Understand & Enter'), 300);
    consent.request = Completer<void>();
    await tester.tap(find.text('I Understand & Enter'));
    await tester.pump();
    expect(consent.versions, ['privacy-safety-v1']);
    accounts.current = account(
      role: AccountRole.lawyer,
      lawyerStatus: LawyerApplicationStatus.suspended,
    );
    consent.request!.complete();
    await tester.pumpAndSettle();
    expect(find.textContaining('lawyer account is suspended'), findsOneWidget);
    expect(find.text('You are signed in.'), findsNothing);
  });

  testWidgets('entry language switch changes locale and returns to English', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });
    await start(tester);
    await tester.tap(find.text('اردو'));
    await tester.pumpAndSettle();
    expect(find.text('شہری'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.tap(find.text('EN'));
    await tester.pumpAndSettle();
    expect(find.text('Citizen'), findsOneWidget);
    expect(auth.launches, isEmpty);
  });
}
