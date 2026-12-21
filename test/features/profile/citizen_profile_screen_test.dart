import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:haqsathi/app/haqsathi_app.dart';
import 'package:haqsathi/app/router/app_router.dart';
import 'package:haqsathi/app/router/route_access.dart';
import 'package:haqsathi/features/account/domain/account_status.dart';
import 'package:haqsathi/features/account/presentation/account_resolution_controller.dart';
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
      expect(find.text('Choose registration interest'), findsOneWidget);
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
      profiles.pendingLoad = Completer<CitizenProfile>();
      await start(tester);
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
      for (var index = 0; index < 4; index++) {
        expect(value(tester, index), isEmpty);
      }
      expect(profiles.contacts, isEmpty);
    },
  );

  testWidgets(
    'validates all four fields, trims edits and explicitly clears a number',
    (tester) async {
      await start(tester);
      await tap(tester, 'My Profile');
      await edit(tester, 0, 'n' * 121);
      await edit(tester, 1, 'invalid');
      await edit(tester, 2, 'c' * 121);
      await edit(tester, 3, '12');
      await tap(tester, 'Save Profile');
      expect(find.textContaining('up to 120 characters'), findsNWidgets(2));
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
        if (role == AccountRole.admin) {
          // Admins are sent to their own home screen instead.
          expect(
            container
                .read(appRouterProvider)
                .routerDelegate
                .currentConfiguration
                .uri
                .path,
            adminOverviewPath,
          );
        } else {
          expect(find.text('Sign out'), findsOneWidget);
        }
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
      expect(profiles.details.single.city, 'پشاور');
      expect(profiles.contacts.single.emergency, '۱۲۳۴۵');
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'profile uses the branded heading, citizen navigation, and shows Family Alert as not connected',
    (tester) async {
      await start(tester);
      await tap(tester, 'My Profile');
      expect(find.text('Profile & Settings'), findsOneWidget);
      expect(find.byType(NavigationBar), findsOneWidget);
      expect(find.byType(NavigationDestination), findsNWidgets(4));
      expect(find.text('Family Alert'), findsOneWidget);
      expect(find.text('Not connected yet'), findsOneWidget);
      expect(
        find.text(
          'Stored: your questions and lawyer requests. Not stored: your location.',
        ),
        findsOneWidget,
      );
    },
  );

  testWidgets('phone field shows the helper line under it', (tester) async {
    await start(tester);
    await tap(tester, 'My Profile');
    expect(
      find.text('Shared with a lawyer only after they accept.'),
      findsOneWidget,
    );
  });
}
