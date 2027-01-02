import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:haqsathi/app/haqsathi_app.dart';
import 'package:haqsathi/app/locale/app_locale_controller.dart';
import 'package:haqsathi/app/router/app_router.dart';
import 'package:haqsathi/app/router/route_access.dart';
import 'package:haqsathi/app/widgets/haq_parts.dart';
import 'package:haqsathi/core/text/bidi_isolate.dart';
import 'package:haqsathi/features/auth/presentation/authentication_screen.dart';
import 'package:haqsathi/features/account/domain/account_status.dart';
import 'package:haqsathi/features/account/presentation/account_resolution_controller.dart';
import 'package:haqsathi/features/auth/domain/authentication_repository.dart';
import 'package:haqsathi/features/profile/domain/citizen_profile.dart';
import 'package:haqsathi/features/profile/presentation/citizen_profile_screen.dart';
import 'package:haqsathi/features/rights/data/question_repository.dart';
import 'package:haqsathi/features/rights/domain/asked_question.dart';
import 'package:material_ui/material_ui.dart';

import '../../support/account_home.dart';
import '../../support/app_actions.dart';
import '../../support/fake_questions.dart';
import '../../support/profile_fakes.dart';

const _name = 'Name';
const _phone = 'Phone (shared with a lawyer only after they accept)';
const _city = 'My city';
const _emergency = 'Emergency contact (used by Family Alert)';

void main() {
  late FakeCitizenSession auth;
  late FakeProfiles profiles;
  late FakeQuestions questions;
  late ProviderContainer container;

  setUp(() {
    auth = FakeCitizenSession();
    profiles = FakeProfiles();
    questions = FakeQuestions();
    container = auth.container(profiles, [
      questionRepositoryProvider.overrideWithValue(questions),
    ]);
  });
  tearDown(() => auth.events.close());

  Future<void> start(WidgetTester tester) async {
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const HaqSathiApp(),
      ),
    );
    await tester.pumpAndSettle();
    await openAccountHome(tester);
    // The directory landing loads the profile for its home-city pill. These
    // tests count only the loads that the holding page and its buttons cause.
    profiles.loads.clear();
  }

  Future<void> tap(
    WidgetTester tester,
    String label, {
    bool settle = true,
  }) async {
    final target = find.text(label);
    if (target.evaluate().isEmpty) {
      await tester.scrollUntilVisible(
        target,
        200,
        scrollable: find.byType(Scrollable).first,
      );
    }
    await tester.ensureVisible(target);
    await tester.pump();
    await tester.tap(target);
    await tester.pump();
    if (settle) await tester.pumpAndSettle();
  }

  /// The head of the page scrolls away with it.
  Future<void> toTop(WidgetTester tester) async {
    await tester.drag(find.byType(Scrollable).first, const Offset(0, 5000));
    await tester.pumpAndSettle();
  }

  Finder field(String label) => find.descendant(
    of: find.widgetWithText(LabeledField, label),
    matching: find.byType(TextFormField),
  );
  String value(WidgetTester tester, String label) =>
      tester.widget<TextFormField>(field(label)).controller!.text;

  Future<void> edit(WidgetTester tester, String label, String text) async {
    if (label == _name && field(_name).evaluate().isEmpty) {
      await tester.tap(find.byTooltip('Change my name'));
      await tester.pumpAndSettle();
    }
    await tester.ensureVisible(field(label));
    await tester.enterText(field(label), text);
    await tester.pumpAndSettle();
  }

  Future<void> signOut(WidgetTester tester) async {
    await tap(tester, 'More settings');
    await tap(tester, 'Sign out');
  }

  testWidgets(
    'opens only on demand, shows the owner, supports back and sign-out',
    (tester) async {
      await start(tester);
      expect(profiles.loads, isEmpty);
      await tap(tester, 'My Profile');
      expect(profiles.loads, ['first']);
      expect(find.text('Signed in with Google'), findsOneWidget);
      expect(find.text(isolated('Test Citizen')), findsOneWidget);
      expect(field(_name), findsNothing);
      expect(value(tester, _phone), '000-111');
      expect(value(tester, _city), 'City One');
      expect(value(tester, _emergency), '000-222');
      await phoneBack(tester);
      expect(find.byType(CitizenProfileScreen), findsNothing);
      expect(find.text('Ask Rights'), findsOneWidget);
      expect(find.text('000-111'), findsNothing);
      await tap(tester, 'My Profile');
      expect(profiles.loads, ['first', 'first']);
      await signOut(tester);
      expect(auth.signOuts, 1);
      expect(find.byType(AuthenticationScreen), findsOneWidget);
      expect(find.byType(TextFormField), findsNothing);
      expect(find.text('000-222', skipOffstage: false), findsNothing);
    },
  );

  testWidgets(
    'shows loading, safe errors, explicit retry and a genuinely empty profile',
    (tester) async {
      // Only this load hangs: the landing page waits for the profile's city.
      await start(tester);
      profiles.pendingLoad = Completer<CitizenProfile>();
      await tap(tester, 'My Profile', settle: false);
      await tester.pump();
      expect(find.text('Loading your profile…'), findsOneWidget);
      expect(find.byType(TextFormField), findsNothing);
      profiles.pendingLoad!.completeError(Exception('private contact detail'));
      await tester.pumpAndSettle();
      expect(find.textContaining('private contact detail'), findsNothing);
      expect(find.textContaining('couldn’t load your profile'), findsOneWidget);
      profiles.pendingLoad = null;
      profiles.loadError = ProfileFailure.offline;
      await tap(tester, 'Try again');
      expect(find.textContaining('Connection unavailable'), findsOneWidget);
      profiles.loadError = null;
      profiles.first = const CitizenProfile();
      await tap(tester, 'Try again');
      expect(profiles.loads, hasLength(3));
      expect(find.text('Signed in with Google'), findsNothing);
      // Without a name its field is open. A city is chosen from a list.
      for (final label in [_name, _phone, _emergency]) {
        expect(value(tester, label), isEmpty);
      }
      expect(find.text('No city'), findsOneWidget);
      expect(profiles.contacts, isEmpty);
    },
  );

  testWidgets(
    'validates the fields, trims edits and explicitly clears a number',
    (tester) async {
      await start(tester);
      await tap(tester, 'My Profile');
      await edit(tester, _name, 'n' * 121);
      await edit(tester, _phone, 'invalid');
      await edit(tester, _city, 'c' * 121);
      // The city field takes no more than it can store.
      expect(value(tester, _city), 'c' * 120);
      await edit(tester, _emergency, '12');
      await tap(tester, 'Save Profile');
      expect(find.textContaining('up to 120 characters'), findsOneWidget);
      expect(find.textContaining('at least 3 digits'), findsNWidgets(2));
      expect(profiles.details, isEmpty);
      expect(profiles.contacts, isEmpty);
      await edit(tester, _name, '  Updated Name ');
      await edit(tester, _phone, '+92 000 333');
      await edit(tester, _city, 'City Two');
      await edit(tester, _emergency, '');
      profiles.pendingContacts = Completer<void>();
      await tap(tester, 'Save Profile', settle: false);
      await tester.pump();
      expect(find.text('Saving profile…'), findsOneWidget);
      expect(find.text('Profile saved.'), findsNothing);
      expect(
        tester
            .widget<FilledButton>(
              find.widgetWithText(FilledButton, 'Saving profile…'),
            )
            .onPressed,
        isNull,
      );
      expect(profiles.details.single, (
        id: 'first',
        name: 'Updated Name',
        city: 'City Two',
      ));
      expect(profiles.contacts.single, (
        id: 'first',
        phone: '+92 000 333',
        emergency: null,
      ));
      profiles.pendingContacts!.complete();
      await tester.pumpAndSettle();
      expect(find.text('Profile saved.'), findsOneWidget);
      expect(value(tester, _name), 'Updated Name');
      await toTop(tester);
      expect(find.text(isolated('Updated Name')), findsOneWidget);
      await edit(tester, _emergency, '000-444');
      expect(find.text('Profile saved.'), findsNothing);
      await tap(tester, 'Save Profile');
      expect(profiles.details, hasLength(1));
      expect(profiles.contacts.last.emergency, '000-444');
    },
  );

  testWidgets(
    'access denial after a details save reports partial progress and hides contacts',
    (tester) async {
      await start(tester);
      await tap(tester, 'My Profile');
      await edit(tester, _city, 'Edited city');
      await edit(tester, _emergency, '000-333');
      profiles.contactsError = ProfileFailure.denied;
      await tap(tester, 'Save Profile');
      expect(find.textContaining('Name and city saved.'), findsOneWidget);
      expect(find.textContaining('confirm access'), findsOneWidget);
      expect(find.byType(TextFormField), findsNothing);
      expect(find.text('000-333', skipOffstage: false), findsNothing);
      expect(find.text('Profile saved.'), findsNothing);
      await signOut(tester);
      expect(auth.signOuts, 1);
    },
  );

  testWidgets('sign-out while saving prevents the pending contact step', (
    tester,
  ) async {
    await start(tester);
    await tap(tester, 'My Profile');
    await edit(tester, _name, 'Edited');
    await edit(tester, _phone, '000-333');
    profiles.pendingDetails = Completer<void>();
    await tap(tester, 'Save Profile', settle: false);
    await tester.pump();
    expect(find.text('Saving profile…'), findsOneWidget);
    await signOut(tester);
    profiles.pendingDetails!.complete();
    await tester.pumpAndSettle();
    expect(profiles.contacts, isEmpty);
    expect(find.byType(AuthenticationScreen), findsOneWidget);
    expect(find.byType(TextFormField, skipOffstage: false), findsNothing);
  });

  testWidgets('partial save keeps edited contacts and retries only that step', (
    tester,
  ) async {
    await start(tester);
    await tap(tester, 'My Profile');
    await edit(tester, _name, 'Edited');
    await edit(tester, _emergency, '000-333');
    profiles.contactsError = Exception('private server message');
    await tap(tester, 'Save Profile');
    expect(find.textContaining('Name and city saved.'), findsOneWidget);
    expect(find.textContaining('private server message'), findsNothing);
    expect(find.text('Profile saved.'), findsNothing);
    expect(value(tester, _emergency), '000-333');
    profiles.contactsError = null;
    await tap(tester, 'Try again');
    expect(profiles.details, hasLength(1));
    expect(profiles.contacts, hasLength(2));
    expect(find.text('Profile saved.'), findsOneWidget);
  });

  testWidgets(
    'an account switch removes both private values and unsaved edits',
    (tester) async {
      await start(tester);
      await tap(tester, 'My Profile');
      await edit(tester, _phone, '000-777');
      auth.switchTo('second');
      await tester.pumpAndSettle();
      for (final detail in ['000-777', '000-222', 'Test Citizen', 'City One']) {
        expect(find.text(detail, skipOffstage: false), findsNothing);
      }
      if (find.byType(CitizenProfileScreen).evaluate().isEmpty) {
        await tap(tester, 'My Profile');
      }
      expect(value(tester, _phone), isEmpty);
      await toTop(tester);
      expect(find.text(isolated('Second')), findsOneWidget);
      expect(profiles.contacts, isEmpty);
    },
  );

  testWidgets(
    'consent revocation removes private fields and blocks direct navigation',
    (tester) async {
      await start(tester);
      await tap(tester, 'My Profile');
      auth.status = const AccountStatus(
        role: AccountRole.citizen,
        isActive: true,
        lawyerStatus: null,
        requiredConsentVersion: 'new-version',
        hasCurrentConsent: false,
      );
      container.read(accountResolutionProvider.notifier).retry();
      await tester.pumpAndSettle();
      expect(find.text('Privacy & Safety'), findsOneWidget);
      expect(find.text('000-111', skipOffstage: false), findsNothing);
      container.read(appRouterProvider).go(citizenProfilePath);
      await tester.pumpAndSettle();
      expect(find.text('Privacy & Safety'), findsOneWidget);
      expect(profiles.loads, hasLength(1));
    },
  );

  for (final role in AccountRole.values) {
    testWidgets(
      'direct profile access is denied for ${role == AccountRole.citizen ? "inactive citizen" : role.name}',
      (tester) async {
        auth.status = AccountStatus(
          role: role,
          isActive: role != AccountRole.citizen,
          lawyerStatus: role == AccountRole.lawyer
              ? LawyerApplicationStatus.verified
              : null,
          requiredConsentVersion: reviewedDevelopmentConsentVersion,
          hasCurrentConsent: true,
        );
        await start(tester);
        expect(
          find.text('My Profile'),
          role == AccountRole.lawyer ? findsOneWidget : findsNothing,
        );
        container.read(appRouterProvider).go(citizenProfilePath);
        await tester.pumpAndSettle();
        expect(find.byType(CitizenProfileScreen), findsNothing);
        // Admins and lawyers are sent to their own home screen, an inactive
        // account to the account page.
        expect(
          container
              .read(appRouterProvider)
              .routerDelegate
              .currentConfiguration
              .uri
              .path,
          switch (role) {
            AccountRole.admin => adminOverviewPath,
            AccountRole.lawyer => lawyerRequestsPath,
            AccountRole.citizen => '/account',
          },
        );
        expect(profiles.loads, isEmpty);
        // The bell stops looking for news.
        await tester.pumpWidget(const SizedBox());
        container.dispose();
      },
    );
  }

  testWidgets(
    'narrow Urdu dark form supports large text, keyboard, and LTR phone numbers',
    (tester) async {
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1;
      tester.platformDispatcher.localesTestValue = const [Locale('ur')];
      tester.platformDispatcher.platformBrightnessTestValue = Brightness.dark;
      tester.platformDispatcher.textScaleFactorTestValue = 1.6;
      addTearDown(() {
        tester.view.reset();
        tester.platformDispatcher.clearLocalesTestValue();
        tester.platformDispatcher.clearPlatformBrightnessTestValue();
        tester.platformDispatcher.clearTextScaleFactorTestValue();
      });
      await start(tester);
      // Below the first screen here, where the list has not built it yet.
      await tester.scrollUntilVisible(
        find.text('میرا پروفائل'),
        150,
        scrollable: find.byType(Scrollable).first,
      );
      await tap(tester, 'میرا پروفائل');
      final context = tester.element(find.byType(CitizenProfileScreen));
      expect(Directionality.of(context), TextDirection.rtl);
      expect(Theme.of(context).brightness, Brightness.dark);
      // Below the first screen too.
      await tester.scrollUntilVisible(
        find.text('فون (وکیل کے ساتھ صرف ان کے قبول کرنے کے بعد شیئر ہوتا ہے)'),
        100,
        scrollable: find
            .descendant(
              of: find.byType(CitizenProfileScreen),
              matching: find.byType(Scrollable),
            )
            .first,
      );
      expect(
        tester.widget<TextField>(find.byType(TextField).first).textDirection,
        TextDirection.ltr,
      );
      tester.view.viewInsets = const FakeViewPadding(bottom: 260);
      await edit(tester, 'میرا شہر', 'پشاور');
      await edit(tester, 'ہنگامی رابطہ (فیملی الرٹ کے لیے)', '۱۲۳۴۵');
      await tap(tester, 'پروفائل محفوظ کریں');
      expect(find.text('پروفائل محفوظ ہو گیا۔'), findsOneWidget);
      // Typed in Urdu, and stored so that it matches "Peshawar".
      expect(profiles.details.single.city, 'Peshawar');
      expect(profiles.contacts.single.emergency, '۱۲۳۴۵');
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('has the parts of the design, in their order', (tester) async {
    tester.view.physicalSize = const Size(400, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await start(tester);
    await tap(tester, 'My Profile');
    final parts = [
      find.text('My Profile'),
      find.text(isolated('Test Citizen')),
      find.text('Signed in with Google'),
      field(_phone),
      field(_city),
      field(_emergency),
      find.text('Settings'),
      find.text('Language'),
      find.text('Text size'),
      find.text('Dark mode'),
      find.text(
        'Stored: your questions and lawyer requests. Not stored: your location.',
      ),
      find.text('Save Profile'),
      find.text('Delete my history'),
    ];
    var above = -1.0;
    for (final part in parts) {
      final top = tester.getTopLeft(part).dy;
      expect(top, greaterThan(above), reason: '$part');
      above = top;
    }
    expect(find.widgetWithText(HaqChip, 'Citizen'), findsOneWidget);
    // It belongs to no tab.
    final bar = find.byType(NavigationBar);
    expect(
      NavigationBarTheme.of(tester.element(bar)).indicatorColor,
      Colors.transparent,
    );
  });

  testWidgets('Save Profile without a change says that it is saved', (
    tester,
  ) async {
    await start(tester);
    await tap(tester, 'My Profile');
    await tap(tester, 'Save Profile');
    expect(find.text('Profile saved.'), findsOneWidget);
    expect(profiles.details, isEmpty);
    expect(profiles.contacts, isEmpty);
    await edit(tester, _city, 'City Two');
    expect(find.text('Profile saved.'), findsNothing);
  });

  group('Delete my history', () {
    setUp(() {
      questions.questions.add(
        AskedQuestion(
          id: 'q1',
          text: 'Synthetic question',
          articles: const ['10'],
          askedAt: DateTime(2026, 12),
          waits: false,
        ),
      );
    });

    testWidgets('asks first, then deletes the questions', (tester) async {
      await start(tester);
      await tap(tester, 'My Profile');
      await tap(tester, 'Delete my history');
      expect(
        find.textContaining('Your requests and cases stay.'),
        findsOneWidget,
      );
      await tap(tester, 'Cancel');
      expect(questions.questions, hasLength(1));

      await tap(tester, 'Delete my history');
      await tap(tester, 'Delete');
      expect(questions.questions, isEmpty);
      expect(find.text('Your questions were deleted.'), findsOneWidget);
    });

    testWidgets('says when they are still there', (tester) async {
      questions.offline = true;
      await start(tester);
      await tap(tester, 'My Profile');
      await tap(tester, 'Delete my history');
      await tap(tester, 'Delete');
      expect(questions.questions, hasLength(1));
      expect(find.textContaining('could not be deleted'), findsOneWidget);
    });
  });

  testWidgets(
    'the Urdu account header leaves room for its letters; English keeps its heights',
    (tester) async {
      await start(tester);
      await tap(tester, 'My Profile');
      final styles = Theme.of(tester.element(find.byType(CitizenProfileScreen)))
          .textTheme;
      final title = styles.titleLarge!;
      // Half a point more than a small text.
      final small = styles.bodySmall!;
      final subtitle = small.fontSize! + .5;
      final person = find.text(isolated('Test Citizen'));
      expect(
        tester.getSize(person).height,
        moreOrLessEquals(title.fontSize! * title.height!, epsilon: 0.5),
      );
      expect(
        tester.getSize(find.text('Signed in with Google')).height,
        moreOrLessEquals(subtitle * small.height!, epsilon: 0.5),
      );

      container.read(appLocaleProvider.notifier).select('ur');
      await tester.pumpAndSettle();
      // The lines are lower than the font's letters can reach. What reaches
      // furthest down from the name still ends above the sign-in line.
      final (ascent, descent) = _urduReach();
      final urdu = Theme.of(tester.element(find.byType(CitizenProfileScreen)))
          .textTheme
          .titleLarge!;
      final name = tester.getRect(person);
      final share = urdu.height! / (ascent + descent);
      expect(share, inInclusiveRange(.75, 1));
      expect(
        name.height,
        moreOrLessEquals(urdu.fontSize! * urdu.height!, epsilon: .5),
      );
      expect(
        tester.getRect(find.text('گوگل کے ذریعے سائن ان')).top,
        greaterThanOrEqualTo(
          name.bottom + urdu.fontSize! * descent * (1 - share),
        ),
      );
    },
  );

  /// The page on top. Profile is pushed over the page that opened it, so the
  /// router's base location would not show it.
  String location() => container
      .read(appRouterProvider)
      .routerDelegate
      .currentConfiguration
      .last
      .matchedLocation;

  /// Pumps frame by frame, so a passing redirect to the start screen is seen.
  Future<void> expectProfileStaysOpen(WidgetTester tester) async {
    for (var frame = 0; frame < 20; frame++) {
      await tester.pump(const Duration(milliseconds: 50));
      expect(location(), citizenProfilePath);
      expect(find.byType(AppStartScreen), findsNothing);
    }
    await tester.pumpAndSettle();
    expect(location(), citizenProfilePath);
    expect(find.byType(CitizenProfileScreen), findsOneWidget);
  }

  testWidgets('switching the theme keeps My Profile open', (tester) async {
    await start(tester);
    await tap(tester, 'My Profile');
    expect(location(), citizenProfilePath);
    final darkMode = find.text('Dark mode');
    for (final brightness in [Brightness.dark, Brightness.light]) {
      await tester.ensureVisible(darkMode);
      await tester.pump();
      await tester.tap(darkMode);
      await expectProfileStaysOpen(tester);
      expect(
        Theme.of(tester.element(find.byType(CitizenProfileScreen))).brightness,
        brightness,
      );
    }
  });

  testWidgets(
    'a session refresh rechecks the account but keeps My Profile open',
    (tester) async {
      await start(tester);
      await tap(tester, 'My Profile');
      final reads = auth.statusReads;
      // The recheck crosses the network, so a passing loading state would
      // last for frames, as it did on the phone.
      auth.statusDelay = const Duration(milliseconds: 300);
      // What the app sees when Supabase refreshes the access token.
      auth.events.add(
        const AuthenticationEvent.authenticated(
          AuthenticationIdentity('first'),
          isSignIn: false,
        ),
      );
      await expectProfileStaysOpen(tester);
      expect(auth.statusReads, reads + 1);
      expect(find.text('Signed in with Google'), findsOneWidget);
    },
  );
}

/// How far the letters of NotoSansArabic can reach above and below their
/// line, in ems, read from the bundled font.
(double, double) _urduReach() {
  final bytes = File('assets/fonts/NotoSansArabic-Regular.ttf')
      .readAsBytesSync();
  final data = ByteData.sublistView(bytes);
  int table(String tag) {
    for (var i = 0; i < data.getUint16(4); i++) {
      final record = 12 + 16 * i;
      if (String.fromCharCodes(bytes, record, record + 4) == tag) {
        return data.getUint32(record + 8);
      }
    }
    throw StateError('The font has no $tag table');
  }

  final unitsPerEm = data.getUint16(table('head') + 18);
  final hhea = table('hhea');
  return (
    data.getInt16(hhea + 4) / unitsPerEm,
    -data.getInt16(hhea + 6) / unitsPerEm,
  );
}
