import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:haqsathi/app/haqsathi_app.dart';
import 'package:haqsathi/app/router/app_router.dart';
import 'package:haqsathi/app/router/route_access.dart';
import 'package:haqsathi/features/account/data/supabase_account_status_repository.dart';
import 'package:haqsathi/features/account/data/supabase_consent_repository.dart';
import 'package:haqsathi/features/account/domain/account_status.dart';
import 'package:haqsathi/features/account/domain/consent_repository.dart';
import 'package:haqsathi/features/auth/data/supabase_authentication_repository.dart';
import 'package:haqsathi/features/auth/domain/authentication_failure.dart';
import 'package:haqsathi/features/auth/domain/authentication_repository.dart';
import 'package:haqsathi/features/auth/data/oauth_attempt_store.dart';
import 'package:haqsathi/features/auth/presentation/authentication_controller.dart';
import 'package:haqsathi/features/auth/presentation/authentication_state.dart';
import 'package:haqsathi/features/auth/domain/oauth_attempt.dart';
import 'package:haqsathi/features/lawyer_application/data/supabase_lawyer_application_repository.dart';
import 'package:haqsathi/features/lawyer_application/domain/lawyer_application.dart';

import '../support/fake_oauth_attempt_store.dart';
import '../support/account_home.dart';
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

  Future<void> start(WidgetTester tester, {DateTime Function()? clock}) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authenticationRepositoryProvider.overrideWithValue(auth),
          oauthAttemptStoreProvider.overrideWithValue(FakeOAuthAttemptStore()),
          if (clock != null) oauthClockProvider.overrideWithValue(clock),
          accountStatusRepositoryProvider.overrideWithValue(accounts),
          ...landingOverrides(),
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
  });
  tearDown(() async {
    await auth.events.close();
  });

  testWidgets(
    'account creation notice is visible in both entry modes and languages',
    (tester) async {
      await start(tester);
      await tester.tap(find.text('Get started'));
      await tester.pumpAndSettle();
      const englishNotice =
          'If you do not have an account, a Citizen account may be created.';
      const urduNotice =
          'اگر آپ کا اکاؤنٹ نہیں ہے تو شہری اکاؤنٹ بنایا جا سکتا ہے۔';
      expect(find.textContaining(englishNotice), findsOneWidget);
      expect(auth.launches, isEmpty);
      await tester.tap(find.text('Create account'));
      await tester.pumpAndSettle();
      expect(find.textContaining(englishNotice), findsOneWidget);
      expect(auth.launches, isEmpty);
      await tester.tap(find.text('اردو'));
      await tester.pumpAndSettle();
      expect(find.textContaining(urduNotice), findsOneWidget);
      expect(auth.launches, isEmpty);
      await tester.tap(find.text('EN'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Sign in'));
      await tester.pumpAndSettle();
      expect(find.textContaining(englishNotice), findsOneWidget);
      expect(auth.launches, isEmpty);
    },
  );

  testWidgets('sign-in lists only what the app does (design frame S01)', (
    tester,
  ) async {
    await start(tester);
    await tester.tap(find.text('Get started'));
    await tester.pumpAndSettle();
    final scrollable = find.byType(Scrollable).first;
    await tester.scrollUntilVisible(
      find.text(
        'Verified lawyers by city, including lawyers who accept free cases',
      ),
      200,
      scrollable: scrollable,
    );
    expect(find.text('Why HaqSathi'), findsOneWidget);
    expect(
      find.text('Read constitutional rights articles in Urdu and English'),
      findsOneWidget,
    );
    expect(find.textContaining('SMS alert'), findsOneWidget);
    // The design's sample claims that the app does not support.
    expect(find.textContaining('near you'), findsNothing);
    expect(find.textContaining('one tap'), findsNothing);
    expect(auth.launches, isEmpty);
  });

  testWidgets(
    'OAuth launch waits for session, supports cancellation guidance and safe error',
    (tester) async {
      await start(tester);
      await tester.tap(find.text('Get started'));
      await tester.pumpAndSettle();
      auth.launch = Completer<void>();
      await tester.tap(find.text('Continue with Google'));
      await tester.pump();
      expect(find.text('Opening sign-in…'), findsOneWidget);
      auth.launch!.complete();
      await tester.pumpAndSettle();
      expect(
        find.textContaining('Complete sign-in in your browser'),
        findsOneWidget,
      );
      expect(
        find.text('You are signed in. Your workspace is not available yet.'),
        findsNothing,
      );
      await tester.tap(find.text('Return to sign in'));
      await tester.pumpAndSettle();
      expect(find.textContaining('browser may still be open'), findsOneWidget);
      expect(find.text('Continue with Facebook'), findsNothing);
      expect(auth.launches, [AuthenticationProvider.google]);
    },
  );

  testWidgets('provider launch error is presented safely', (tester) async {
    await start(tester);
    await tester.tap(find.text('Get started'));
    await tester.pumpAndSettle();
    auth.failure = const AuthenticationFailure(
      AuthenticationFailureKind.network,
    );
    await tester.tap(find.text('Continue with Facebook'));
    await tester.pumpAndSettle();
    expect(
      find.text('Connection unavailable. Check your connection and try again.'),
      findsOneWidget,
    );
    expect(auth.launches, [AuthenticationProvider.facebook]);
  });

  testWidgets('account loading, error, retry and inactive sign-out', (
    tester,
  ) async {
    await start(tester);
    await tester.tap(find.text('Get started'));
    await tester.pumpAndSettle();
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
    expect(find.text('Continue with Google'), findsOneWidget);
  });

  testWidgets('a fresh sign-in opens Find a lawyer, not the Account page', (
    tester,
  ) async {
    accounts.current = account();
    await start(tester);
    await tester.tap(find.text('Get started'));
    await tester.pumpAndSettle();
    await signInEvent(tester);
    await tester.pumpAndSettle();
    expect(location(tester), lawyerDirectoryPath);
    expect(find.text('Find a lawyer'), findsWidgets);
    expect(
      find.text('You are signed in. Your workspace is not available yet.'),
      findsNothing,
    );
  });

  testWidgets('a confirmed citizen choice opens Find a lawyer', (tester) async {
    accounts.current = account();
    await start(tester);
    await tester.tap(find.text('Get started'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Create account'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Citizen'));
    await tester.pump();
    await tester.ensureVisible(find.text('Continue with Google'));
    await tester.tap(find.text('Continue with Google'));
    await tester.pumpAndSettle();
    await signInEvent(tester);
    await tester.pumpAndSettle();
    expect(find.text('Confirm your choice'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('Confirm and continue'), 100);
    await tester.tap(find.text('Confirm and continue'));
    await tester.pumpAndSettle();
    expect(find.text('Confirm your choice'), findsNothing);
    expect(location(tester), lawyerDirectoryPath);
  });

  testWidgets(
    'consent is explicit, decline reversible and acceptance refreshes status',
    (tester) async {
      await start(tester);
      await signInEvent(tester);
      await tester.pumpAndSettle();
      expect(find.text('Privacy & Safety'), findsOneWidget);
      expect(consent.versions, isEmpty);
      await tester.scrollUntilVisible(find.text('Decline'), 300);
      await tester.tap(find.text('Decline'));
      await tester.pumpAndSettle();
      expect(
        find.textContaining('Consent-gated features are unavailable'),
        findsOneWidget,
      );
      expect(consent.versions, isEmpty);
      await tester.tap(find.text('Review consent'));
      await tester.pumpAndSettle();
      consent.request = Completer<void>();
      await tester.scrollUntilVisible(find.text('Accept and continue'), 300);
      await tester.tap(find.text('Accept and continue'));
      await tester.pump();
      expect(find.text('Recording your choice…'), findsOneWidget);
      expect(consent.versions, ['privacy-safety-v1']);
      expect(
        tester
            .widget<FilledButton>(
              find.widgetWithText(FilledButton, 'Accept and continue'),
            )
            .onPressed,
        isNull,
      );
      accounts.current = account();
      consent.request!.complete();
      await tester.pumpAndSettle();
      await openAccountHome(tester);
      expect(
        find.text('You are signed in. Your workspace is not available yet.'),
        findsOneWidget,
      );
    },
  );

  testWidgets('unknown consent version cannot be accepted', (tester) async {
    accounts.current = account(consent: false, version: 'unreviewed-v2');
    await start(tester);
    await signInEvent(tester);
    await tester.pumpAndSettle();
    expect(
      find.textContaining('required consent version is not available'),
      findsOneWidget,
    );
    expect(find.text('Accept and continue'), findsNothing);
    expect(consent.versions, isEmpty);
  });

  testWidgets('consent failure is safe and can be retried explicitly', (
    tester,
  ) async {
    await start(tester);
    await signInEvent(tester);
    await tester.pumpAndSettle();
    consent.fails = true;
    await tester.scrollUntilVisible(find.text('Accept and continue'), 300);
    await tester.tap(find.text('Accept and continue'));
    await tester.pumpAndSettle();
    expect(
      find.text('We could not record your consent. Please try again.'),
      findsOneWidget,
    );
    expect(find.textContaining('private backend'), findsNothing);
    consent.fails = false;
    accounts.current = account();
    await tester.tap(find.text('Accept and continue'));
    await tester.pumpAndSettle();
    await openAccountHome(tester);
    expect(consent.versions, ['privacy-safety-v1', 'privacy-safety-v1']);
    expect(
      find.text('You are signed in. Your workspace is not available yet.'),
      findsOneWidget,
    );
  });

  testWidgets('late consent completion cannot restore a signed-out account', (
    tester,
  ) async {
    await start(tester);
    await signInEvent(tester);
    await tester.pumpAndSettle();
    consent.request = Completer<void>();
    await tester.scrollUntilVisible(find.text('Accept and continue'), 300);
    await tester.tap(find.text('Accept and continue'));
    await tester.pump();
    await tester.scrollUntilVisible(find.text('Sign out'), 100);
    await tester.tap(find.text('Sign out'));
    await tester.pumpAndSettle();
    final callsBeforeCompletion = accounts.calls;
    consent.request!.complete();
    await tester.pumpAndSettle();
    expect(find.text('Continue with Google'), findsOneWidget);
    expect(accounts.calls, callsBeforeCompletion);
  });

  testWidgets(
    'narrow Urdu consent screen presents the English copy and review notice',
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
    expect(find.text('Continue with Facebook'), findsOneWidget);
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
    await tester.scrollUntilVisible(find.text('Accept and continue'), 300);
    consent.request = Completer<void>();
    await tester.tap(find.text('Accept and continue'));
    await tester.pump();
    expect(consent.versions, ['privacy-safety-v1']);
    accounts.current = account(
      role: AccountRole.lawyer,
      lawyerStatus: LawyerApplicationStatus.suspended,
    );
    consent.request!.complete();
    await tester.pumpAndSettle();
    expect(find.textContaining('lawyer account is suspended'), findsOneWidget);
    expect(
      find.text('You are signed in. Your workspace is not available yet.'),
      findsNothing,
    );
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
    await tester.tap(find.text('Get started'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('اردو'));
    await tester.pumpAndSettle();
    expect(find.text('حق ساتھی میں خوش آمدید'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.tap(find.text('EN'));
    await tester.pumpAndSettle();
    expect(find.text('Welcome to HaqSathi'), findsOneWidget);
    await signInEvent(tester);
    await tester.pumpAndSettle();
    await tester.tap(find.text('اردو'));
    await tester.pumpAndSettle();
    expect(find.textContaining('اردو متن کا جائزہ باقی ہے'), findsOneWidget);
    expect(
      find.textContaining('HaqSathi provides general legal information'),
      findsOneWidget,
    );
    expect(consent.versions, isEmpty);
  });

  testWidgets(
    'lawyer choice waits for current consent and does not submit an application',
    (tester) async {
      accounts.current = account(
        consent: false,
        lawyerStatus: LawyerApplicationStatus.pending,
      );
      await start(tester);
      await tester.tap(find.text('Get started'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Create account'));
      await tester.pumpAndSettle();
      expect(
        tester
            .widget<OutlinedButton>(
              find.widgetWithText(OutlinedButton, 'Continue with Google'),
            )
            .onPressed,
        isNull,
      );
      await tester.tap(find.text('Lawyer'));
      await tester.pump();
      await tester.scrollUntilVisible(find.text('Continue with Google'), 100);
      await tester.tap(find.text('Continue with Google'));
      await tester.pumpAndSettle();
      expect(find.text('Confirm your choice'), findsNothing);
      await signInEvent(tester);
      await tester.pumpAndSettle();
      expect(find.text('Privacy & Safety'), findsOneWidget);
      expect(find.text('Confirm your choice'), findsNothing);
      final container = ProviderScope.containerOf(
        tester.element(find.byType(HaqSathiApp)),
      );
      expect(
        (container.read(
          authenticationControllerProvider,
        ) as AuthenticationAuthenticated).attempt?.intent,
        RegistrationIntent.lawyer,
      );
      accounts.current = account(lawyerStatus: LawyerApplicationStatus.pending);
      await tester.scrollUntilVisible(find.text('Accept and continue'), 300);
      await tester.tap(find.text('Accept and continue'));
      await tester.pumpAndSettle();
      expect(find.text('Confirm your choice'), findsOneWidget);
      expect(find.text('Current account: Citizen'), findsOneWidget);
      expect(find.text('Lawyer application: Pending review'), findsOneWidget);
      expect(find.textContaining('nothing is submitted here'), findsOneWidget);
      applications.current = const LawyerApplication(
        status: ApplicationStatus.pending,
        license: 'SYNTHETIC',
        barCouncil: 'Synthetic Council',
      );
      await tester.scrollUntilVisible(find.text('Confirm and continue'), 100);
      await tester.tap(find.text('Confirm and continue'));
      await tester.pumpAndSettle();
      expect(find.text('Confirm your choice'), findsNothing);
      // A confirmed lawyer interest continues to the application, which shows
      // the pending review instead of the holding page.
      expect(location(tester), lawyerApplicationPath);
      expect(
        find.textContaining('pending administrator review'),
        findsOneWidget,
      );
      expect(applications.submissions, 0);
      expect(consent.versions, ['privacy-safety-v1']);
    },
  );

  testWidgets(
    'ambiguous late return requires a new choice for the resolved account',
    (tester) async {
      accounts.current = account(
        lawyerStatus: LawyerApplicationStatus.rejected,
      );
      await start(tester);
      await tester.tap(find.text('Get started'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Create account'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Lawyer'));
      await tester.pump();
      await tester.scrollUntilVisible(find.text('Continue with Google'), 100);
      await tester.tap(find.text('Continue with Google'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Return to sign in'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('I have closed the browser'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Create account'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Citizen'));
      await tester.pump();
      await tester.scrollUntilVisible(find.text('Continue with Facebook'), 100);
      await tester.tap(find.text('Continue with Facebook'));
      await tester.pumpAndSettle();
      await signInEvent(tester);
      await tester.pumpAndSettle();
      expect(
        find.textContaining('could not be matched safely'),
        findsOneWidget,
      );
      expect(find.text('Current account: Citizen'), findsOneWidget);
      expect(
        find.textContaining('Lawyer application: Rejected'),
        findsOneWidget,
      );
      expect(
        tester
            .widget<FilledButton>(
              find.widgetWithText(FilledButton, 'Confirm and continue'),
            )
            .onPressed,
        isNull,
      );
      await tester.tap(find.text('Lawyer'));
      await tester.pump();
      await tester.ensureVisible(find.text('Confirm and continue'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Confirm and continue'));
      await tester.pumpAndSettle();
      expect(find.textContaining('could not be matched safely'), findsNothing);
      expect(location(tester), lawyerApplicationPath);
    },
  );

  testWidgets('cancellation clears the visible role before retry', (
    tester,
  ) async {
    await start(tester);
    await tester.tap(find.text('Get started'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Create account'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Lawyer'));
    await tester.pump();
    await tester.ensureVisible(find.text('Continue with Google'));
    await tester.tap(find.text('Continue with Google'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Return to sign in'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('I have closed the browser'));
    await tester.pumpAndSettle();
    expect(
      tester
          .widget<OutlinedButton>(
            find.widgetWithText(OutlinedButton, 'Continue with Google'),
          )
          .onPressed,
      isNull,
    );
    expect(
      find.text('Express interest in applying as a lawyer.'),
      findsNothing,
    );
    expect(auth.launches, [AuthenticationProvider.google]);
  });

  testWidgets('expired role while waiting requires a fresh selection', (
    tester,
  ) async {
    var now = DateTime.now().toUtc();
    await start(tester, clock: () => now);
    await tester.tap(find.text('Get started'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Create account'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Citizen'));
    await tester.pump();
    await tester.ensureVisible(find.text('Continue with Google'));
    await tester.tap(find.text('Continue with Google'));
    await tester.pumpAndSettle();
    now = now.add(const Duration(minutes: 30));
    await tester.pump(const Duration(minutes: 30));
    await tester.pumpAndSettle();
    expect(find.textContaining('browser may still be open'), findsOneWidget);
    await tester.tap(find.text('I have closed the browser'));
    await tester.pumpAndSettle();
    expect(
      tester
          .widget<OutlinedButton>(
            find.widgetWithText(OutlinedButton, 'Continue with Google'),
          )
          .onPressed,
      isNull,
    );
  });

  testWidgets(
    'expired intent can be chosen again after consent without sign-out',
    (tester) async {
      var now = DateTime.now().toUtc();
      accounts.current = account(consent: false);
      await start(tester, clock: () => now);
      await tester.tap(find.text('Get started'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Create account'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Lawyer'));
      await tester.pump();
      await tester.ensureVisible(find.text('Continue with Google'));
      await tester.tap(find.text('Continue with Google'));
      await tester.pumpAndSettle();
      await signInEvent(tester);
      await tester.pumpAndSettle();
      expect(find.text('Privacy & Safety'), findsOneWidget);
      now = now.add(const Duration(minutes: 30));
      await tester.pump(const Duration(minutes: 30));
      await tester.pumpAndSettle();
      accounts.current = account();
      await tester.scrollUntilVisible(find.text('Accept and continue'), 300);
      await tester.tap(find.text('Accept and continue'));
      // Consent first reaches the landing; the holding page is then opened
      // directly to choose again.
      await tester.pumpAndSettle();
      await openAccountHome(tester);
      await tester.tap(find.text('Choose registration interest'));
      await tester.pumpAndSettle();
      expect(find.text('Confirm your choice'), findsOneWidget);
      expect(
        tester
            .widget<FilledButton>(
              find.widgetWithText(FilledButton, 'Confirm and continue'),
            )
            .onPressed,
        isNull,
      );
      await tester.tap(find.text('Citizen'));
      await tester.pump();
      await tester.ensureVisible(find.text('Confirm and continue'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Confirm and continue'));
      await tester.pumpAndSettle();
      expect(auth.signOuts, 0);
      expect(consent.versions, ['privacy-safety-v1']);
      expect(find.text('Confirm your choice'), findsNothing);
    },
  );
}
