import 'dart:typed_data';

import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:haqsathi/app/haqsathi_app.dart';
import 'package:haqsathi/app/router/app_router.dart';
import 'package:haqsathi/core/platform/photo_picker.dart';
import 'package:haqsathi/features/account/data/supabase_account_status_repository.dart';
import 'package:haqsathi/features/account/domain/account_status.dart';
import 'package:haqsathi/features/auth/data/oauth_attempt_store.dart';
import 'package:haqsathi/features/auth/data/supabase_authentication_repository.dart';
import 'package:haqsathi/features/lawyer_application/data/supabase_lawyer_application_repository.dart';
import 'package:haqsathi/features/lawyer_application/domain/lawyer_application.dart';
import 'package:haqsathi/features/lawyer_profile/domain/lawyer_profile.dart';
import 'package:material_ui/material_ui.dart';

import '../../support/app_actions.dart';
import '../../support/application_form.dart';
import '../../support/fake_oauth_attempt_store.dart';
import '../../support/profile_fakes.dart';
import 'lawyer_application_test.dart' show FakeApplications;
import '../../support/account_home.dart';

class _Photos implements PhotoPicker {
  Uint8List? photo;
  bool unreadable = false;

  @override
  Future<Uint8List?> choose() async {
    if (unreadable) throw const PhotoUnavailable();
    return photo;
  }
}

const _rejected = AccountStatus(
  role: AccountRole.citizen,
  isActive: true,
  lawyerStatus: LawyerApplicationStatus.rejected,
  requiredConsentVersion: 'privacy-safety-v1',
  hasCurrentConsent: true,
);

String _typedIn(WidgetTester tester, String label) =>
    tester.widget<TextFormField>(applicationField(label)).controller!.text;

Future<void> _press(WidgetTester tester, String label) async {
  // A field with the cursor would scroll itself back into view.
  FocusManager.instance.primaryFocus?.unfocus();
  await tester.pumpAndSettle();
  await tester.ensureVisible(find.text(label));
  await tester.pumpAndSettle();
  await tester.tap(find.text(label));
  await tester.pumpAndSettle();
}

Future<void> _send(WidgetTester tester) => _press(tester, 'Submit application');

void main() {
  late FakeCitizenSession auth;
  late FakeApplications apps;
  late _Photos photos;
  setUp(() {
    auth = FakeCitizenSession();
    apps = FakeApplications()
      ..name = 'Synthetic Applicant'
      ..city = 'Peshawar';
    photos = _Photos();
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
          photoPickerProvider.overrideWithValue(photos),
        ],
        child: const HaqSathiApp(),
      ),
    );
    await tester.pumpAndSettle();
    await openAccountHome(tester);
    await tester.ensureVisible(find.text('Lawyer application'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Lawyer application'));
    await tester.pumpAndSettle();
  }

  testWidgets('validates input and blocks duplicates during submission', (
    tester,
  ) async {
    await start(tester);
    await _send(tester);
    expect(find.textContaining('Enter a value'), findsNWidgets(3));
    expect(find.text('Choose one.'), findsOneWidget);
    expect(apps.submissions, 0);
    await fillInApplication(tester);
    apps.fail = true;
    await _send(tester);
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
    final name = applicationField('Full name');
    expect(_typedIn(tester, 'Full name'), 'Synthetic Applicant');
    expect(
      find.descendant(of: name, matching: find.text(note)),
      findsOneWidget,
    );
    await tester.enterText(name, 'Synthetic Corrected');
    await fillInApplication(tester);
    await _send(tester);
    final sent = apps.sent!;
    expect(sent.fullName, 'Synthetic Corrected');
    expect(sent.city, 'Peshawar');
    expect(sent.license, 'TEST-123');
    expect(sent.barCouncil, 'Test Council');
    expect(sent.practiceAreaId, 1);
    expect(sent.education, 'LLB, Synthetic University');
    expect(sent.photo, isNull);
  });

  testWidgets('without a city in the profile one has to be chosen', (
    tester,
  ) async {
    apps.city = null;
    await start(tester);
    await fillInApplication(tester);
    await _send(tester);
    expect(find.text('Choose one.'), findsOneWidget);
    expect(apps.submissions, 0);

    final list = find.byType(DropdownButtonFormField<String>);
    await tester.ensureVisible(list);
    await tester.pumpAndSettle();
    await tester.tap(list);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Abbottabad').last);
    await tester.pumpAndSettle();
    expect(find.text('Choose one.'), findsNothing);
    await _send(tester);
    expect(apps.sent!.city, 'Abbottabad');
  });

  testWidgets('a photo of the bar card is added, removed and sent', (
    tester,
  ) async {
    await start(tester);
    await fillInApplication(tester);
    // Nothing was chosen.
    await _press(tester, 'Add a photo');
    expect(find.text('Your bar card is added'), findsNothing);

    photos.photo = Uint8List.fromList([1, 2, 3]);
    await _press(tester, 'Add a photo');
    expect(find.text('Your bar card is added'), findsOneWidget);
    await tester.tap(find.byTooltip('Remove the photo'));
    await tester.pumpAndSettle();
    expect(find.text('Your bar card is added'), findsNothing);

    await _press(tester, 'Add a photo');
    photos.photo = Uint8List.fromList([4, 5, 6]);
    await _press(tester, 'Choose another photo');
    await _send(tester);
    expect(apps.sent!.photo, [4, 5, 6]);
  });

  testWidgets('a photo that cannot be opened leaves the one before', (
    tester,
  ) async {
    await start(tester);
    photos.photo = Uint8List.fromList([1, 2, 3]);
    await _press(tester, 'Add a photo');
    photos.unreadable = true;
    await _press(tester, 'Choose another photo');
    const problem = 'This photo cannot be opened. Choose another one.';
    expect(find.text(problem), findsOneWidget);
    expect(find.text('Your bar card is added'), findsOneWidget);
    photos.unreadable = false;
    await _press(tester, 'Choose another photo');
    expect(find.text(problem), findsNothing);
  });

  testWidgets('a photo that does not arrive says that nothing was sent', (
    tester,
  ) async {
    await start(tester);
    await fillInApplication(tester);
    photos.photo = Uint8List.fromList([1, 2, 3]);
    await _press(tester, 'Add a photo');
    apps.failPhoto = true;
    await _send(tester);
    final problem = find.textContaining('so nothing was sent');
    expect(problem, findsOneWidget);
    expect(_typedIn(tester, 'License number'), 'TEST-123');

    // The message is about the photo, so it goes with the photo.
    await tester.ensureVisible(find.byTooltip('Remove the photo'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Remove the photo'));
    await tester.pumpAndSettle();
    expect(problem, findsNothing);
    apps.failPhoto = false;
    await _send(tester);
    expect(apps.submissions, 2);
    expect(apps.sent!.photo, isNull);
  });

  testWidgets('without a name nothing is sent, and the field says why', (
    tester,
  ) async {
    apps.name = null;
    await start(tester);
    await fillInApplication(tester);
    await _send(tester);
    expect(find.textContaining('Enter your full name'), findsOneWidget);
    expect(apps.submissions, 0);
    // An unconfirmed submission keeps the typed name.
    await tester.enterText(applicationField('Full name'), 'Typed Name');
    apps.fail = true;
    await _send(tester);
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
      await _send(tester);
      const english = 'Enter a value on one line within the allowed length.';
      const urdu = 'مقررہ حد میں ایک سطر پر معلومات درج کریں۔';
      expect(find.text(english), findsNWidgets(3));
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
      await tester.enterText(applicationField('License number'), 'TEST-123');
      await tester.enterText(applicationField('Education'), 'LLB');
      await tester.pumpAndSettle();
      expect(find.text(english), findsOneWidget);
      await chooseLanguage(tester, 'ur');
      expect(find.text(english), findsNothing);
      expect(find.text('Choose one.'), findsNothing);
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
      await chooseLanguage(tester, 'en');
      expect(find.text(urdu), findsNothing);
      expect(find.text(english), findsOneWidget);
      expect(apps.submissions, 0);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('rejected application displays reason and allows correction', (
    tester,
  ) async {
    auth.status = _rejected;
    apps.current = const LawyerApplication(
      status: ApplicationStatus.rejected,
      license: 'OLD',
      barCouncil: 'Council',
      education: 'LLB, Synthetic University',
      practiceAreaId: 2,
      barCardPath: 'synthetic/old.jpg',
      rejectionReason: 'Check license',
    );
    await start(tester);
    expect(find.text('Check license'), findsOneWidget);
    // It starts with what was sent.
    expect(_typedIn(tester, 'License number'), 'OLD');
    expect(_typedIn(tester, 'Education'), 'LLB, Synthetic University');
    expect(find.text('Family law'), findsOneWidget);
    expect(
      find.text('The photo from your last application stays'),
      findsOneWidget,
    );
    await tester.enterText(applicationField('License number'), 'CORRECTED');
    apps.fail = true;
    await _press(tester, 'Resubmit application');
    expect(apps.submissions, 1);
    expect(apps.sent!.license, 'CORRECTED');
    expect(apps.sent!.practiceAreaId, 2);
    expect(apps.sent!.barCardPath, 'synthetic/old.jpg');
    expect(find.textContaining('could not confirm submission'), findsOneWidget);
  });

  testWidgets('the photo of the last application can be removed', (
    tester,
  ) async {
    auth.status = _rejected;
    apps.current = const LawyerApplication(
      status: ApplicationStatus.rejected,
      license: 'OLD',
      barCouncil: 'Council',
      education: 'LLB',
      practiceAreaId: 2,
      barCardPath: 'synthetic/old.jpg',
      rejectionReason: 'Check license',
    );
    await start(tester);
    await tester.ensureVisible(find.byTooltip('Remove the photo'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Remove the photo'));
    await tester.pumpAndSettle();
    await _press(tester, 'Resubmit application');
    expect(apps.sent!.barCardPath, isNull);
    expect(apps.sent!.photo, isNull);
    expect(apps.before, 'synthetic/old.jpg');
  });

  testWidgets('an area that is no longer offered has to be chosen again', (
    tester,
  ) async {
    auth.status = _rejected;
    apps.areas = const [LawyerPracticeArea(1, 'Criminal law', 'فوجداری')];
    apps.current = const LawyerApplication(
      status: ApplicationStatus.rejected,
      license: 'OLD',
      barCouncil: 'Council',
      education: 'LLB',
      practiceAreaId: 2,
      rejectionReason: 'Check license',
    );
    await start(tester);
    await _press(tester, 'Resubmit application');
    expect(find.text('Choose one.'), findsOneWidget);
    expect(apps.submissions, 0);
    // The page went up to the area; Back stands at the end of the form. Nothing
    // was typed, so nothing is asked on the way out.
    await tester.scrollUntilVisible(
      find.text('Back'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    await _press(tester, 'Back');
    expect(find.byType(AlertDialog), findsNothing);
    expect(applicationField('License number'), findsNothing);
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
    expect(
      find.textContaining('Give what the administrator needs'),
      findsNothing,
    );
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
      await chooseLanguage(tester, 'ur');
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
    await fillInApplication(tester);
    photos.photo = Uint8List.fromList([1, 2, 3]);
    await _press(tester, 'Add a photo');
    apps.fail = true;
    await _send(tester);
    expect(find.byType(TextFormField), findsNothing);

    // The server has no application, so it did not arrive.
    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();
    expect(_typedIn(tester, 'License number'), 'TEST-123');
    expect(_typedIn(tester, 'Bar council'), 'Test Council');
    expect(_typedIn(tester, 'Education'), 'LLB, Synthetic University');
    expect(find.text('Criminal law'), findsOneWidget);
    expect(find.text('Your bar card is added'), findsOneWidget);
    apps.fail = false;
    await _send(tester);
    expect(apps.submissions, 2);
    expect(apps.sent!.photo, [1, 2, 3]);
  });

  testWidgets('a submission is never shown as sent before the server says so', (
    tester,
  ) async {
    await start(tester);
    await fillInApplication(tester);
    // The server took it, and then the connection was lost.
    apps.current = const LawyerApplication(
      status: ApplicationStatus.pending,
      license: 'TEST-123',
      barCouncil: 'Test Council',
    );
    auth.statusError = const AccountUnanswered();
    await _send(tester);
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
    // Full name, license number, bar council and education.
    expect(find.byType(TextFormField), findsNWidgets(4));
  });

  testWidgets('successful explicit submission refreshes server status', (
    tester,
  ) async {
    await start(tester);
    await fillInApplication(tester);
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
    await _send(tester);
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
          photoPickerProvider.overrideWithValue(photos),
        ],
        child: const HaqSathiApp(),
      ),
    );
    await tester.pumpAndSettle();
    await openAccountHome(tester);
    // Below the first screen here, where the list may not have built it yet.
    await tester.scrollUntilVisible(
      find.text('وکیل کی درخواست'),
      150,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pump();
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
      scrollable: find.byType(Scrollable).first,
    );
    expect(tester.takeException(), isNull);
  });
}
