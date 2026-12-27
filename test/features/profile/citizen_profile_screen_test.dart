import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:haqsathi/app/haqsathi_app.dart';
import 'package:haqsathi/app/locale/app_locale_controller.dart';
import 'package:haqsathi/app/router/app_router.dart';
import 'package:haqsathi/app/router/route_access.dart';
import 'package:haqsathi/features/account/domain/account_status.dart';
import 'package:haqsathi/features/account/presentation/account_resolution_controller.dart';
import 'package:haqsathi/features/auth/domain/authentication_repository.dart';
import 'package:haqsathi/features/profile/domain/citizen_profile.dart';
import 'package:haqsathi/features/profile/presentation/citizen_profile_screen.dart';
import 'package:material_ui/material_ui.dart';

import '../../support/account_home.dart';
import '../../support/profile_fakes.dart';

void main() {
  late FakeCitizenSession auth;
  late FakeProfiles profiles;
  late ProviderContainer container;

  setUp(() {
    auth = FakeCitizenSession();
    profiles = FakeProfiles();
    container = auth.container(profiles);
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
    await tester.ensureVisible(target);
    await tester.pump();
    await tester.tap(target);
    await tester.pump();
    if (settle) await tester.pumpAndSettle();
  }

  Finder field(int index) => find.byType(TextFormField).at(index);
  String value(WidgetTester tester, int index) =>
      tester.widget<TextFormField>(field(index)).controller!.text;

  Future<void> edit(WidgetTester tester, int index, String text) async {
    await tester.ensureVisible(field(index));
    await tester.enterText(field(index), text);
    await tester.pumpAndSettle();
  }

  testWidgets(
    'opens only on demand, shows the owner, supports back and sign-out',
    (tester) async {
      await start(tester);
      expect(profiles.loads, isEmpty);
      await tap(tester, 'My Profile');
      expect(profiles.loads, ['first']);
      expect(find.text('TC'), findsOneWidget);
      expect(find.text('Signed in with Google'), findsOneWidget);
      expect(value(tester, 0), 'Test Citizen');
      expect(value(tester, 1), '000-111');
      expect(value(tester, 2), 'City One');
      expect(value(tester, 3), '000-222');
      expect(
        tester
            .widget<FilledButton>(
              find.widgetWithText(FilledButton, 'Save Profile'),
            )
            .onPressed,
        isNull,
      );
      await tester.tap(find.byTooltip('Back'));
      await tester.pumpAndSettle();
      expect(find.text('You are signed in.'), findsOneWidget);
      expect(find.text('000-111'), findsNothing);
      await tap(tester, 'My Profile');
      expect(profiles.loads, ['first', 'first']);
      await tap(tester, 'Sign out');
      expect(auth.signOuts, 1);
      expect(find.text('Continue with Google'), findsOneWidget);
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
      // Without a city there is only the list, so three text fields.
      expect(find.byType(TextFormField), findsNWidgets(3));
      for (var index = 0; index < 3; index++) {
        expect(value(tester, index), isEmpty);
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
      await edit(tester, 0, 'n' * 121);
      await edit(tester, 1, 'invalid');
      await edit(tester, 2, 'c' * 121);
      // The city field takes no more than it can store.
      expect(value(tester, 2), 'c' * 120);
      await edit(tester, 3, '12');
      await tap(tester, 'Save Profile');
      expect(find.textContaining('up to 120 characters'), findsOneWidget);
      expect(find.textContaining('at least 3 digits'), findsNWidgets(2));
      expect(profiles.details, isEmpty);
      expect(profiles.contacts, isEmpty);
      await edit(tester, 0, '  Updated Name ');
      await edit(tester, 1, '+92 000 333');
      await edit(tester, 2, 'City Two');
      await edit(tester, 3, '');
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
      expect(find.text('UN'), findsOneWidget);
      expect(value(tester, 0), 'Updated Name');
      await edit(tester, 3, '000-444');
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
      await edit(tester, 2, 'Edited city');
      await edit(tester, 3, '000-333');
      profiles.contactsError = ProfileFailure.denied;
      await tap(tester, 'Save Profile');
      expect(find.textContaining('Name and city saved.'), findsOneWidget);
      expect(find.textContaining('confirm access'), findsOneWidget);
      expect(find.byType(TextFormField), findsNothing);
      expect(find.text('000-333', skipOffstage: false), findsNothing);
      expect(find.text('Profile saved.'), findsNothing);
      await tap(tester, 'Sign out');
      expect(auth.signOuts, 1);
    },
  );

  testWidgets('sign-out while saving prevents the pending contact step', (
    tester,
  ) async {
    await start(tester);
    await tap(tester, 'My Profile');
    await edit(tester, 0, 'Edited');
    await edit(tester, 1, '000-333');
    profiles.pendingDetails = Completer<void>();
    await tap(tester, 'Save Profile', settle: false);
    await tester.pump();
    expect(find.text('Saving profile…'), findsOneWidget);
    await tap(tester, 'Sign out');
    profiles.pendingDetails!.complete();
    await tester.pumpAndSettle();
    expect(profiles.contacts, isEmpty);
    expect(find.text('Continue with Google'), findsOneWidget);
    expect(find.byType(TextFormField, skipOffstage: false), findsNothing);
  });

  testWidgets('partial save keeps edited contacts and retries only that step', (
    tester,
  ) async {
    await start(tester);
    await tap(tester, 'My Profile');
    await edit(tester, 0, 'Edited');
    await edit(tester, 3, '000-333');
    profiles.contactsError = Exception('private server message');
    await tap(tester, 'Save Profile');
    expect(find.textContaining('Name and city saved.'), findsOneWidget);
    expect(find.textContaining('private server message'), findsNothing);
    expect(find.text('Profile saved.'), findsNothing);
    expect(value(tester, 3), '000-333');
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
      await edit(tester, 1, '000-777');
      auth.switchTo('second');
      await tester.pumpAndSettle();
      for (final detail in ['000-777', '000-222', 'Test Citizen', 'City One']) {
        expect(find.text(detail, skipOffstage: false), findsNothing);
      }
      if (find.byType(CitizenProfileScreen).evaluate().isEmpty) {
        await tap(tester, 'My Profile');
      }
      expect(value(tester, 0), 'Second');
      expect(value(tester, 1), isEmpty);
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
      expect(
        tester.widget<TextField>(find.byType(TextField).at(1)).textDirection,
        TextDirection.ltr,
      );
      tester.view.viewInsets = const FakeViewPadding(bottom: 260);
      await edit(tester, 2, 'پشاور');
      await edit(tester, 3, '۱۲۳۴۵');
      await tap(tester, 'پروفائل محفوظ کریں');
      expect(find.text('پروفائل محفوظ ہو گیا۔'), findsOneWidget);
      // Typed in Urdu, and stored so that it matches "Peshawar".
      expect(profiles.details.single.city, 'Peshawar');
      expect(profiles.contacts.single.emergency, '۱۲۳۴۵');
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'profile uses the branded heading, citizen navigation, and nothing that does not work',
    (tester) async {
      await start(tester);
      await tap(tester, 'My Profile');
      expect(find.text('Profile & Settings'), findsOneWidget);
      expect(find.byType(NavigationBar), findsOneWidget);
      expect(find.byType(NavigationDestination), findsNWidgets(4));
      expect(find.text('Family Alert'), findsNothing);
      expect(find.text('Delete question history'), findsNothing);
      expect(find.text('Not connected yet'), findsNothing);
      expect(
        find.text(
          'Stored: your profile, requests and reports. Not stored: your questions and your location. We count how often an article is opened, without your name or your question.',
        ),
        findsOneWidget,
      );
    },
  );

  testWidgets('phone field shows the helper line under it', (tester) async {
    await start(tester);
    await tap(tester, 'My Profile');
    // Accepting alone shares nothing: the citizen switches sharing on.
    expect(
      find.text(
        'A lawyer can see it only after accepting your request, and only if you share it.',
      ),
      findsOneWidget,
    );
  });

  testWidgets(
    'the Urdu account header leaves room for Nastaliq letters; English keeps its heights',
    (tester) async {
      // No name, so the header shows the role, as on the phone.
      profiles.first = const CitizenProfile(
        linkedProvider: AuthenticationProvider.google,
      );
      await start(tester);
      await tap(tester, 'My Profile');
      final styles = Theme.of(tester.element(find.byType(CitizenProfileScreen)))
          .textTheme;
      final title = styles.titleMedium!;
      final subtitle = styles.bodySmall!;
      expect(
        tester.getSize(find.text('Citizen')).height,
        moreOrLessEquals(title.fontSize! * title.height!, epsilon: 0.5),
      );
      expect(
        tester.getSize(find.text('Signed in with Google')).height,
        moreOrLessEquals(subtitle.fontSize! * subtitle.height!, epsilon: 0.5),
      );

      container.read(appLocaleProvider.notifier).select('ur');
      await tester.pumpAndSettle();
      // Each line is at least as tall as the font's letters can reach, so the
      // name cannot run into the sign-in line under it.
      final extent = _nastaliqExtent();
      final name = tester.getRect(find.text('شہری'));
      final signedIn = tester.getRect(find.text('گوگل کے ذریعے سائن ان'));
      expect(
        name.height,
        greaterThanOrEqualTo(extent * title.fontSize! - 0.01),
      );
      expect(
        signedIn.height,
        greaterThanOrEqualTo(extent * subtitle.fontSize! - 0.01),
      );
      expect(signedIn.top, greaterThanOrEqualTo(name.bottom - 0.01));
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

  testWidgets('switching the theme keeps Profile & Settings open', (
    tester,
  ) async {
    await start(tester);
    await tap(tester, 'My Profile');
    expect(location(), citizenProfilePath);
    final darkMode = find.widgetWithText(SwitchListTile, 'Dark mode');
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
    'a session refresh rechecks the account but keeps Profile & Settings open',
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

/// NotoNastaliqUrdu's ascent plus descent in ems, read from the bundled font:
/// the height its letters can take up on one line.
double _nastaliqExtent() {
  final bytes = File('assets/fonts/NotoNastaliqUrdu.ttf').readAsBytesSync();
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
  return (data.getInt16(hhea + 4) - data.getInt16(hhea + 6)) / unitsPerEm;
}
