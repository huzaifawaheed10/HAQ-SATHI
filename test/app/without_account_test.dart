import 'package:haqsathi/app/locale/app_locale_controller.dart';

import 'dart:async';

import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:haqsathi/app/connectivity/connectivity_status.dart';
import 'package:haqsathi/app/router/route_access.dart';
import 'package:haqsathi/core/platform/external_app.dart';
import 'package:haqsathi/features/account/domain/account_status.dart';
import 'package:haqsathi/features/emergency/data/emergency_contact_store.dart';
import 'package:haqsathi/features/profile/data/supabase_citizen_profile_repository.dart';
import 'package:haqsathi/features/profile/domain/citizen_profile.dart';
import 'package:haqsathi/features/rights/data/article_opening_repository.dart';
import 'package:haqsathi/features/rights/data/bundled_rights_content_repository.dart';
import 'package:material_ui/material_ui.dart';

import '../support/app_harness.dart';
import '../support/content_files.dart';
import '../support/fake_emergency_contact_store.dart';
import '../support/profile_fakes.dart';

class _Network implements ConnectivityRepository {
  bool online = true;
  final changes = StreamController<bool>.broadcast();

  void turn(bool value) {
    online = value;
    changes.add(value);
  }

  @override
  Future<bool> isOnline() async => online;

  @override
  Stream<bool> onlineChanges() => changes.stream;
}

class _Openings implements ArticleOpeningRepository {
  final counted = <String>[];

  @override
  Future<void> count(String articleNo) async => counted.add(articleNo);
}

void main() {
  late _Network network;
  late _Openings openings;
  late FakeProfiles profiles;
  late FakeEmergencyContactStore contacts;
  late List<Uri> opened;

  setUp(() {
    network = _Network();
    openings = _Openings();
    profiles = FakeProfiles();
    contacts = FakeEmergencyContactStore();
    opened = [];
  });
  tearDown(() => network.changes.close());

  List<Override> data() => [
    connectivityRepositoryProvider.overrideWithValue(network),
    onlineStatusProvider.overrideWith((ref) async* {
      yield network.online;
      yield* network.changes.stream;
    }),
    articleOpeningRepositoryProvider.overrideWithValue(openings),
    rightsContentRepositoryProvider.overrideWithValue(
      BundledRightsContentRepository(bundle: ContentFiles()),
    ),
    citizenProfileRepositoryProvider.overrideWithValue(profiles),
    emergencyContactStoreProvider.overrideWithValue(contacts),
    externalAppProvider.overrideWithValue((uri) async {
      opened.add(uri);
      return true;
    }),
  ];

  Future<RunningApp> start(
    WidgetTester tester, {
    AccountStatus account = eligibleCitizen,
    bool signedIn = true,
  }) =>
      pumpApp(tester, account: account, overrides: data(), signedIn: signedIn);

  group('without an account', () {
    testWidgets('the start page opens Ask Rights and the Emergency Guide', (
      tester,
    ) async {
      final app = await start(tester, signedIn: false);

      expect(find.text('Continue with Google'), findsOneWidget);
      await app.tapText(
        'Know your constitutional rights in simple Urdu and English',
      );
      expect(app.path, citizenRightsPath);
      await app.back();
      expect(app.path, '/auth');
      await app.tapText('Emergency guide and family alert in one tap');
      expect(app.path, citizenEmergencyPath);
      await app.back();
      expect(app.path, '/auth');
      expect(app.closed, 0);
    });

    for (final (tab, page) in [
      ('Lawyers', lawyerDirectoryPath),
      ('History', citizenHistoryPath),
    ]) {
      testWidgets('$tab asks a guest to sign in, then opens', (tester) async {
        final app = await start(tester, signedIn: false);
        await app.go(citizenRightsPath);
        await app.tapText(tab);
        expect(app.path, '/auth');

        app.session.signedIn = true;
        app.session.switchTo('first');
        await app.wait(const Duration(seconds: 1));
        expect(app.path, page);
      });
    }

    testWidgets('signing out through My Profile keeps no page for the next '
        'person', (tester) async {
      final app = await start(tester);
      await app.go(citizenHistoryPath);
      await app.tapText('My Profile');
      await app.tapText('Sign out');
      expect(app.session.signOuts, 1);

      app.session.switchTo('second');
      await app.wait(const Duration(seconds: 1));
      expect(app.path, isNot(citizenHistoryPath));
    });

    testWidgets('an article a guest opens is not counted', (tester) async {
      final app = await start(tester, signedIn: false);
      await app.go(citizenEmergencyPath);
      await app.tap(find.text('Article 10: Arrest and detention'));

      expect(find.text('Keywords'), findsOneWidget);
      expect(openings.counted, isEmpty);
    });

    testWidgets('a guest types a number for one message, and it is not kept', (
      tester,
    ) async {
      final app = await start(tester, signedIn: false);
      await app.go(citizenEmergencyPath);
      await tester.enterText(find.byType(TextField), '0300 1234567');
      await app.wait(Duration.zero);
      await app.tapText('Open Pre-Filled SMS');

      expect(opened.single.scheme, 'sms');
      expect(opened.single.path, contains('1234567'));
      expect(contacts.value, isNull);
      expect(profiles.contacts, isEmpty);
    });

    for (final (language, message) in [
      (
        'en',
        'HaqSathi alert: police have stopped or arrested me. Please check on '
            'me and help me reach a lawyer.',
      ),
      (
        'ur',
        'حق ساتھی الرٹ: پولیس نے مجھے روکا یا گرفتار کیا ہے۔ براہ کرم میری '
            'خبر لیں اور وکیل تک پہنچنے میں میری مدد کریں۔',
      ),
    ]) {
      testWidgets('the family message is written in $language', (tester) async {
        final app = await start(tester, signedIn: false);
        app.container.read(appLocaleProvider.notifier).select(language);
        await app.go(citizenEmergencyPath);
        await tester.enterText(find.byType(TextField), '0300 1234567');
        await app.wait(Duration.zero);
        await app.tapText(
          language == 'ur' ? 'SMS کھولیں' : 'Open Pre-Filled SMS',
        );

        // Decoded as Android does it: a plus sign stays a plus sign.
        final body = opened.single.query.substring('body='.length);
        expect(Uri.decodeComponent(body), message);
      });
    }
  });

  group('for every account', () {
    for (final (name, account) in [
      (
        'a lawyer',
        const AccountStatus(
          role: AccountRole.lawyer,
          isActive: true,
          lawyerStatus: LawyerApplicationStatus.verified,
          requiredConsentVersion: 'privacy-safety-v1',
          hasCurrentConsent: true,
        ),
      ),
      (
        'an admin',
        const AccountStatus(
          role: AccountRole.admin,
          isActive: true,
          lawyerStatus: null,
          requiredConsentVersion: 'privacy-safety-v1',
          hasCurrentConsent: true,
        ),
      ),
      (
        'someone who has not accepted the privacy text',
        const AccountStatus(
          role: AccountRole.citizen,
          isActive: true,
          lawyerStatus: null,
          requiredConsentVersion: 'privacy-safety-v1',
          hasCurrentConsent: false,
        ),
      ),
    ]) {
      testWidgets('$name can open both', (tester) async {
        final app = await start(tester, account: account);
        for (final page in [citizenRightsPath, citizenEmergencyPath]) {
          await app.go(page);
          expect(app.path, page);
        }
      });
    }

    testWidgets('a lawyer gets no citizen tabs there', (tester) async {
      final app = await start(
        tester,
        account: const AccountStatus(
          role: AccountRole.lawyer,
          isActive: true,
          lawyerStatus: LawyerApplicationStatus.verified,
          requiredConsentVersion: 'privacy-safety-v1',
          hasCurrentConsent: true,
        ),
      );
      await app.go(citizenRightsPath);

      expect(find.byType(NavigationBar), findsNothing);
      expect(find.text('Find a lawyer'), findsNothing);
    });

    testWidgets('both stay open without accepting the privacy text', (
      tester,
    ) async {
      final app = await start(
        tester,
        account: const AccountStatus(
          role: AccountRole.citizen,
          isActive: true,
          lawyerStatus: null,
          requiredConsentVersion: 'privacy-safety-v1',
          hasCurrentConsent: false,
        ),
      );
      expect(app.path, '/consent');
      await app.tapMenu('Emergency Guide');
      expect(app.path, citizenEmergencyPath);
      await app.back();
      await app.tapMenu('Ask Rights');
      expect(app.path, citizenRightsPath);
    });
  });

  group('without internet', () {
    testWidgets('a signed-in person reaches both, and the account is checked '
        'again when the internet is back', (tester) async {
      network.online = false;
      final app = await pumpApp(
        tester,
        overrides: data(),
        accountError: const AccountUnanswered(),
      );

      expect(find.textContaining('You are offline'), findsOneWidget);
      await app.tapText('Emergency Guide');
      expect(app.path, citizenEmergencyPath);
      await app.back();

      app.session.statusError = null;
      network.turn(true);
      await app.wait(const Duration(seconds: 1));
      expect(app.path, lawyerDirectoryPath);
    });

    testWidgets('the saved emergency contact still works', (tester) async {
      final app = await start(tester);
      await app.go(citizenEmergencyPath);
      expect(find.text('Emergency contact: 000-222'), findsOneWidget);
      expect(contacts.value?.phone, '000-222');

      profiles.loadError = ProfileFailure.offline;
      network.turn(false);
      await app.go(citizenRightsPath);
      await app.go(citizenEmergencyPath);
      expect(find.text('Emergency contact: 000-222'), findsOneWidget);
    });

    testWidgets('a contact of another account is not shown', (tester) async {
      contacts.value = (owner: 'someone-else', phone: '999-999');
      profiles.first = const CitizenProfile();
      final app = await start(tester);
      await app.go(citizenEmergencyPath);

      expect(find.textContaining('999-999'), findsNothing);
    });
  });
}
