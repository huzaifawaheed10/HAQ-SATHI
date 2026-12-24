import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/rendering.dart';
import 'package:haqsathi/app/haqsathi_app.dart';
import 'package:haqsathi/app/router/app_router.dart';
import 'package:haqsathi/features/account/data/supabase_account_status_repository.dart';
import 'package:haqsathi/features/account/domain/account_status.dart';
import 'package:haqsathi/features/auth/data/oauth_attempt_store.dart';
import 'package:haqsathi/features/auth/data/supabase_authentication_repository.dart';
import 'package:haqsathi/features/lawyer_application/data/supabase_lawyer_application_repository.dart';
import 'package:haqsathi/features/lawyer_application/domain/lawyer_application.dart';
import 'package:material_ui/material_ui.dart';

import '../../support/fake_oauth_attempt_store.dart';
import '../../support/profile_fakes.dart';
import 'lawyer_application_test.dart' show FakeApplications;
import '../../support/account_home.dart';

void main() {
  late FakeCitizenSession auth;
  late FakeApplications apps;
  setUp(() {
    auth = FakeCitizenSession();
    apps = FakeApplications()..name = 'Synthetic Applicant';
  });
  tearDown(() => auth.events.close());
  Future<void> start(WidgetTester tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authenticationRepositoryProvider.overrideWithValue(auth),
          accountStatusRepositoryProvider.overrideWithValue(auth),
          ...landingOverrides(),
          oauthAttemptStoreProvider.overrideWithValue(FakeOAuthAttemptStore()),
          lawyerApplicationRepositoryProvider.overrideWithValue(apps),
        ],
        child: const HaqSathiApp(),
      ),
    );
    await tester.pumpAndSettle();
    await openAccountHome(tester);
    await tester.tap(find.text('Lawyer application'));
    await tester.pumpAndSettle();
  }

  testWidgets('validates input and blocks duplicates during submission', (
    tester,
  ) async {
    await start(tester);
    await tester.tap(find.text('Submit application'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Enter a value'), findsNWidgets(2));
    expect(apps.submissions, 0);
    await tester.enterText(find.byType(TextFormField).at(1), 'TEST-123');
    await tester.enterText(find.byType(TextFormField).at(2), 'Test Council');
    apps.fail = true;
    await tester.tap(find.text('Submit application'));
    await tester.pumpAndSettle();
    expect(apps.submissions, 1);
    expect(find.textContaining('could not confirm submission'), findsOneWidget);
    expect(find.textContaining('private'), findsNothing);
    expect(find.text('Submit application'), findsNothing);
    expect(find.text('Sign out'), findsOneWidget);
  });

  testWidgets('the name comes from the profile and is sent with the rest', (
    tester,
  ) async {
    await start(tester);
    const note = 'You cannot change this name during review or after approval.';
    final name = find.widgetWithText(TextFormField, 'Synthetic Applicant');
    expect(name, findsOneWidget);
    expect(
      find.descendant(of: name, matching: find.text('Full name')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: name, matching: find.text(note)),
      findsOneWidget,
    );
    await tester.enterText(name, 'Synthetic Corrected');
    await tester.enterText(find.byType(TextFormField).at(1), 'TEST-123');
    await tester.enterText(find.byType(TextFormField).at(2), 'Test Council');
    await tester.ensureVisible(find.text('Submit application'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Submit application'));
    await tester.pumpAndSettle();
    expect(apps.sent, (
      fullName: 'Synthetic Corrected',
      license: 'TEST-123',
      barCouncil: 'Test Council',
    ));
  });

  testWidgets('without a name nothing is sent, and the field says why', (
    tester,
  ) async {
    apps.name = null;
    await start(tester);
    await tester.enterText(find.byType(TextFormField).at(1), 'TEST-123');
    await tester.enterText(find.byType(TextFormField).at(2), 'Test Council');
    await tester.ensureVisible(find.text('Submit application'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Submit application'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Enter your full name'), findsOneWidget);
    expect(apps.submissions, 0);
    // An unconfirmed submission keeps the typed name.
    await tester.enterText(find.byType(TextFormField).at(0), 'Typed Name');
    apps.fail = true;
    await tester.ensureVisible(find.text('Submit application'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Submit application'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();
    expect(find.widgetWithText(TextFormField, 'Typed Name'), findsOneWidget);
  });

  testWidgets(
    'validation wraps, responds to edits and follows locale changes',
    (tester) async {
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1;
      tester.platformDispatcher.textScaleFactorTestValue = 1.4;
      addTearDown(() {
        tester.view.reset();
        tester.platformDispatcher.clearTextScaleFactorTestValue();
      });
      await start(tester);
      await tester.ensureVisible(find.text('Submit application'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Submit application'));
      await tester.pumpAndSettle();
      const english = 'Enter a value on one line within the allowed length.';
      const urdu = 'مقررہ حد میں ایک سطر پر معلومات درج کریں۔';
      expect(find.text(english), findsNWidgets(2));
      for (final field in tester.widgetList<TextField>(
        find.byType(TextField),
      )) {
        expect(field.decoration!.errorMaxLines, 8);
      }
      for (final node in find.text(english).evaluate()) {
        expect(
          (node.renderObject! as RenderParagraph).didExceedMaxLines,
          isFalse,
        );
      }
      await tester.enterText(find.byType(TextFormField).at(1), 'TEST-123');
      await tester.pumpAndSettle();
      expect(find.text(english), findsOneWidget);
      await tester.tap(find.text('اردو'));
      await tester.pumpAndSettle();
      expect(find.text(english), findsNothing);
      expect(find.text(urdu), findsOneWidget);
      expect(
        Directionality.of(tester.element(find.byType(TextFormField).first)),
        TextDirection.rtl,
      );
      expect(
        (tester.renderObject<RenderParagraph>(find.text(urdu)))
            .didExceedMaxLines,
        isFalse,
      );
      await tester.tap(find.text('EN'));
      await tester.pumpAndSettle();
      expect(find.text(urdu), findsNothing);
      expect(find.text(english), findsOneWidget);
      expect(apps.submissions, 0);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('rejected application displays reason and allows correction', (
    tester,
  ) async {
    auth.status = const AccountStatus(
      role: AccountRole.citizen,
      isActive: true,
      lawyerStatus: LawyerApplicationStatus.rejected,
      requiredConsentVersion: 'privacy-safety-v1',
      hasCurrentConsent: true,
    );
    apps.current = const LawyerApplication(
      status: ApplicationStatus.rejected,
      license: 'OLD',
      barCouncil: 'Council',
      rejectionReason: 'Check license',
    );
    await start(tester);
    expect(find.text('Check license'), findsOneWidget);
    expect(
      tester
          .widget<TextFormField>(find.byType(TextFormField).at(1))
          .controller!
          .text,
      'OLD',
    );
    await tester.enterText(find.byType(TextFormField).at(1), 'CORRECTED');
    apps.fail = true;
    await tester.ensureVisible(find.text('Resubmit application'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Resubmit application'));
    await tester.pumpAndSettle();
    expect(apps.submissions, 1);
    expect(find.textContaining('could not confirm submission'), findsOneWidget);
  });

  testWidgets('pending applicant sees status without submit controls', (
    tester,
  ) async {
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
    await start(tester);
    expect(find.textContaining('pending administrator review'), findsOneWidget);
    expect(find.text('Current account: Citizen'), findsOneWidget);
    expect(find.textContaining('Submit your full name'), findsNothing);
    expect(find.byType(TextFormField), findsNothing);
    expect(apps.submissions, 0);
  });

  testWidgets(
    'rejection reason follows its own language in Urdu and English UI',
    (tester) async {
      auth.status = const AccountStatus(
        role: AccountRole.citizen,
        isActive: true,
        lawyerStatus: LawyerApplicationStatus.rejected,
        requiredConsentVersion: 'privacy-safety-v1',
        hasCurrentConsent: true,
      );
      apps.current = const LawyerApplication(
        status: ApplicationStatus.rejected,
        license: 'OLD',
        barCouncil: 'Council',
        rejectionReason: 'Correct your license.',
      );
      await start(tester);
      expect(
        tester.widget<Text>(find.text('Correct your license.')).textDirection,
        TextDirection.ltr,
      );
      await tester.tap(find.text('اردو'));
      await tester.pumpAndSettle();
      expect(
        tester.widget<Text>(find.text('Correct your license.')).textDirection,
        TextDirection.ltr,
      );
      apps.current = const LawyerApplication(
        status: ApplicationStatus.rejected,
        license: 'OLD',
        barCouncil: 'Council',
        rejectionReason: 'اپنا لائسنس درست کریں۔',
      );
      ProviderScope.containerOf(tester.element(find.byType(HaqSathiApp)))
          .read(appRouterProvider)
          .go('/account');
      await tester.pumpAndSettle();
      await tester.tap(find.text('وکیل کی درخواست'));
      await tester.pumpAndSettle();
      expect(
        tester.widget<Text>(find.text('اپنا لائسنس درست کریں۔')).textDirection,
        TextDirection.rtl,
      );
    },
  );

  testWidgets('an unconfirmed submission keeps what was typed', (tester) async {
    await start(tester);
    await tester.enterText(find.byType(TextFormField).at(1), 'TEST-123');
    await tester.enterText(find.byType(TextFormField).at(2), 'Test Council');
    apps.fail = true;
    await tester.tap(find.text('Submit application'));
    await tester.pumpAndSettle();
    expect(find.byType(TextFormField), findsNothing);

    // The server has no application, so it did not arrive.
    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();
    expect(find.widgetWithText(TextFormField, 'TEST-123'), findsOneWidget);
    expect(find.widgetWithText(TextFormField, 'Test Council'), findsOneWidget);
    apps.fail = false;
    await tester.tap(find.text('Submit application'));
    await tester.pumpAndSettle();
    expect(apps.submissions, 2);
  });

  testWidgets('a submission is never shown as sent before the server says so', (
    tester,
  ) async {
    await start(tester);
    await tester.enterText(find.byType(TextFormField).at(1), 'TEST-123');
    await tester.enterText(find.byType(TextFormField).at(2), 'Test Council');
    // The server took it, and then the connection was lost.
    apps.current = const LawyerApplication(
      status: ApplicationStatus.pending,
      license: 'TEST-123',
      barCouncil: 'Test Council',
    );
    auth.statusError = const AccountUnanswered();
    await tester.tap(find.text('Submit application'));
    await tester.pumpAndSettle();
    expect(find.textContaining('pending administrator review'), findsNothing);
    expect(find.text('Submit application'), findsNothing);

    auth
      ..statusError = null
      ..status = const AccountStatus(
        role: AccountRole.citizen,
        isActive: true,
        lawyerStatus: LawyerApplicationStatus.pending,
        requiredConsentVersion: 'privacy-safety-v1',
        hasCurrentConsent: true,
      );
    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();
    expect(find.textContaining('pending administrator review'), findsOneWidget);
    expect(apps.submissions, 1);
  });

  testWidgets('failed read offers retry without exposing details', (
    tester,
  ) async {
    apps.failLoad = true;
    await start(tester);
    expect(
      find.textContaining('could not load your application'),
      findsOneWidget,
    );
    expect(find.textContaining('private'), findsNothing);
    apps.failLoad = false;
    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();
    if (find.text('Lawyer application').evaluate().isNotEmpty &&
        find.byType(TextFormField).evaluate().isEmpty) {
      await openAccountHome(tester);
      await tester.tap(find.text('Lawyer application'));
      await tester.pumpAndSettle();
    }
    expect(find.byType(TextFormField), findsNWidgets(3));
  });

  testWidgets('successful explicit submission refreshes server status', (
    tester,
  ) async {
    await start(tester);
    await tester.enterText(find.byType(TextFormField).at(1), 'TEST-123');
    await tester.enterText(find.byType(TextFormField).at(2), 'Test Council');
    auth.status = const AccountStatus(
      role: AccountRole.citizen,
      isActive: true,
      lawyerStatus: LawyerApplicationStatus.pending,
      requiredConsentVersion: 'privacy-safety-v1',
      hasCurrentConsent: true,
    );
    apps.current = const LawyerApplication(
      status: ApplicationStatus.pending,
      license: 'TEST-123',
      barCouncil: 'Test Council',
    );
    await tester.tap(find.text('Submit application'));
    await tester.pumpAndSettle();
    expect(apps.submissions, 1);
    if (find.text('My Profile').evaluate().isNotEmpty) {
      await openAccountHome(tester);
      await tester.tap(find.text('Lawyer application'));
      await tester.pumpAndSettle();
    }
    expect(find.textContaining('pending administrator review'), findsOneWidget);
    expect(find.byType(TextFormField), findsNothing);
  });

  testWidgets('narrow Urdu dark mode is scrollable and RTL', (tester) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.localesTestValue = const [Locale('ur')];
    tester.platformDispatcher.platformBrightnessTestValue = Brightness.dark;
    tester.platformDispatcher.textScaleFactorTestValue = 1.4;
    addTearDown(() {
      tester.view.reset();
      tester.platformDispatcher.clearLocalesTestValue();
      tester.platformDispatcher.clearPlatformBrightnessTestValue();
      tester.platformDispatcher.clearTextScaleFactorTestValue();
    });
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authenticationRepositoryProvider.overrideWithValue(auth),
          accountStatusRepositoryProvider.overrideWithValue(auth),
          ...landingOverrides(),
          oauthAttemptStoreProvider.overrideWithValue(FakeOAuthAttemptStore()),
          lawyerApplicationRepositoryProvider.overrideWithValue(apps),
        ],
        child: const HaqSathiApp(),
      ),
    );
    await tester.pumpAndSettle();
    await openAccountHome(tester);
    // Below the first screen here, where the list has not built it yet.
    await tester.scrollUntilVisible(
      find.text('وکیل کی درخواست'),
      150,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.text('وکیل کی درخواست'));
    await tester.pumpAndSettle();
    expect(
      Directionality.of(tester.element(find.byType(TextFormField).first)),
      TextDirection.rtl,
    );
    expect(
      Theme.of(tester.element(find.byType(TextFormField).first)).brightness,
      Brightness.dark,
    );
    await tester.scrollUntilVisible(
      find.text('درخواست جمع کریں'),
      150,
      scrollable: find
          .descendant(
            of: find.byType(ListView),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    expect(tester.takeException(), isNull);
  });
}
