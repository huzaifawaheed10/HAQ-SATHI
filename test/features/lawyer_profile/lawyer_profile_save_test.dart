import 'package:flutter_test/flutter_test.dart';
import 'package:haqsathi/app/router/route_access.dart';
import 'package:haqsathi/features/lawyer_profile/data/supabase_lawyer_profile_repository.dart';
import 'package:haqsathi/features/lawyer_profile/domain/lawyer_profile.dart';
import 'package:material_ui/material_ui.dart';

import '../../support/app_harness.dart' show pumpApp;
import '../../support/choose_city.dart';
import '../../support/design_frames.dart' show verifiedLawyer;
import '../../support/feature_test_harness.dart';
import 'lawyer_profile_test.dart' show FakeLawyerProfile, pumpLawyerProfile;

/// Saves in the steps the server does, each on its own, and refuses to add
/// what is already there.
class _Server extends FakeLawyerProfile {
  String? city = 'Synthetic City';
  Set<String> languages = {'en'}, courts = {};
  String? phone = '12345', emergency = '67890';
  String? pin;

  bool offline = false;

  /// The step that has no answer, and whether it arrives all the same.
  String? lost;
  bool arrives = false;
  final steps = <String>[];

  void _step(String name, void Function() change) {
    if (offline) throw StateError('No connection');
    steps.add(name);
    if (name != lost || arrives) change();
    if (name == lost) throw StateError('No answer');
  }

  void _add(String name, Set<String> held, Iterable<String> added) {
    for (final item in added) {
      _step(name, () {
        if (!held.add(item)) throw StateError('Already there');
      });
    }
  }

  @override
  Future<LawyerProfile> load(String owner) async {
    if (offline) throw StateError('No connection');
    return LawyerProfile(
      displayName: 'Synthetic Lawyer',
      verifiedLicense: 'TEST-1',
      barCouncil: 'Synthetic Council',
      available: true,
      acceptsProBono: false,
      experienceYears: 3,
      consultationFeePaisa: 10000,
      city: city,
      bio: null,
      officeAddress: null,
      officeHours: null,
      phone: phone,
      emergencyPhone: emergency,
      officePinSharedAt: pin,
      languages: [...languages],
      courts: [...courts],
      practiceAreaIds: const [],
      practiceAreas: const [],
      education: null,
      caseHighlights: null,
    );
  }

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
  }) async => _step('profile', () => this.city = city);

  @override
  Future<void> updateRelationships(
    String owner, {
    required LawyerProfile original,
    required List<String> languages,
    required List<String> courts,
    required List<int> practiceAreaIds,
  }) async {
    _add(
      'language',
      this.languages,
      languages.toSet().difference(original.languages.toSet()),
    );
    _add(
      'court',
      this.courts,
      courts.toSet().difference(original.courts.toSet()),
    );
  }

  @override
  Future<void> updateContacts(
    String owner, {
    required String? phone,
    required String? emergencyPhone,
  }) async => _step('contacts', () {
    this.phone = phone;
    emergency = emergencyPhone;
  });

  @override
  Future<void> setOfficePin(
    String owner, {
    required bool share,
    double? latitude,
    double? longitude,
  }) async => _step(
    'pin',
    () => pin = share ? '2026-12-23T09:00:0${steps.length}Z' : null,
  );
}

const _saved = 'Changes saved.';
const _notSaved = 'Not everything was saved. Your text is kept. Save again.';
const _unconfirmed =
    'Could not confirm that everything was saved. Check your connection, '
    'then check again.';

void main() {
  late _Server server;

  setUp(() => server = _Server());

  Future<void> start(WidgetTester tester) async {
    await pumpLawyerProfile(tester, repo: server);
    await tapText(tester, 'Edit Profile');
    await chooseCity(tester, 'Quetta');
    await tester.enterText(
      fieldNamed('Language codes, separated by commas'),
      'en, ur',
    );
    await tester.enterText(
      fieldNamed('Courts, one per line'),
      'Synthetic High Court',
    );
    await tester.pump();
  }

  Future<void> save(WidgetTester tester) =>
      tapText(tester, 'Save Profile Changes');

  FilledButton saveButton(WidgetTester tester) =>
      tester.widget(find.widgetWithText(FilledButton, 'Save Profile Changes'));

  void expectTypedTextKept() {
    expect(find.text('Quetta'), findsOneWidget);
    expect(find.text('en, ur'), findsOneWidget);
    expect(find.text('Synthetic High Court'), findsOneWidget);
  }

  void expectAllHeld() {
    expect(server.city, 'Quetta');
    expect(server.languages, {'en', 'ur'});
    expect(server.courts, {'Synthetic High Court'});
  }

  for (final (lost, message) in [(null, _saved), ('profile', _notSaved)]) {
    testWidgets('on a phone "$message" shows without scrolling', (
      tester,
    ) async {
      server.pin = '2026-12-01T09:00:00Z';
      await start(tester);
      tester.view.physicalSize = const Size(360, 640);
      await settle(tester);
      server.lost = lost;
      // The save button is the last thing on the screen before the tap.
      final button = find.text('Save Profile Changes');
      // Twice: a part that is kept while it is out of view still has the place
      // of the large window.
      for (var i = 0; i < 2; i++) {
        await Scrollable.ensureVisible(tester.element(button), alignment: 1);
        await settle(tester);
      }
      await tester.tap(button);
      await tester.pumpAndSettle();

      expect(find.text(message).hitTestable(), findsOneWidget);
      final list = tester.getRect(find.byType(Scrollable).first);
      final shown = tester.getRect(find.text(message));
      expect(shown.top, greaterThanOrEqualTo(list.top));
      expect(shown.bottom, lessThanOrEqualTo(list.bottom));
      // A screen reader says it when it appears.
      expect(
        tester.getSemantics(find.text(message)),
        isSemantics(label: message, isLiveRegion: true),
      );
    });
  }

  testWidgets('"$_saved" is gone when the form is opened again', (
    tester,
  ) async {
    await start(tester);
    await save(tester);
    expect(find.text(_saved), findsOneWidget);

    await tapText(tester, 'Stop editing');
    await tapText(tester, 'Edit Profile');
    expect(find.text(_saved), findsNothing);

    await save(tester);
    expect(find.text(_saved), findsOneWidget);
  });

  testWidgets('a switch on Requests says nothing on the profile', (
    tester,
  ) async {
    final app = await pumpApp(
      tester,
      account: verifiedLawyer,
      overrides: [lawyerProfileRepositoryProvider.overrideWithValue(server)],
    );
    await app.go(lawyerRequestsPath);
    await app.tapText('Take free cases (pro bono)');
    expect(server.steps, ['profile']);
    await app.go(lawyerProfilePath);
    expect(find.text('Edit Profile'), findsOneWidget);
    expect(find.text(_saved), findsNothing);
  });

  testWidgets('a save that did not arrive keeps the text and can be repeated', (
    tester,
  ) async {
    await start(tester);
    server.lost = 'profile';
    await save(tester);

    expect(find.text(_notSaved), findsOneWidget);
    expect(find.text(_saved), findsNothing);
    expectTypedTextKept();

    server.lost = null;
    await save(tester);
    expect(find.text(_saved), findsOneWidget);
    expect(find.text(_notSaved), findsNothing);
    expectAllHeld();
  });

  testWidgets('a save that stopped halfway can be finished', (tester) async {
    await start(tester);
    server.lost = 'court';
    await save(tester);

    expect(find.text(_notSaved), findsOneWidget);
    expect(server.languages, {'en', 'ur'});
    expectTypedTextKept();

    // The language is there by now. Adding it again would be refused.
    server.lost = null;
    await save(tester);
    expect(find.text(_saved), findsOneWidget);
    expectAllHeld();
  });

  testWidgets('a save that arrived without an answer is found and confirmed', (
    tester,
  ) async {
    await start(tester);
    server
      ..lost = 'court'
      ..arrives = true;
    await save(tester);

    expect(find.text(_saved), findsOneWidget);
    expect(find.text(_notSaved), findsNothing);
    expectAllHeld();
  });

  testWidgets('without a connection nothing is claimed until it is checked', (
    tester,
  ) async {
    await start(tester);
    server.offline = true;
    await save(tester);

    expect(find.text(_unconfirmed), findsOneWidget);
    expect(find.text(_saved), findsNothing);
    expect(saveButton(tester).onPressed, isNull);
    expectTypedTextKept();

    await tapText(tester, 'Check again');
    expect(find.text(_unconfirmed), findsOneWidget);
    expectTypedTextKept();

    server.offline = false;
    await tapText(tester, 'Check again');
    expect(find.text(_notSaved), findsOneWidget);
    expect(find.text(_unconfirmed), findsNothing);
    expectTypedTextKept();

    await save(tester);
    expect(find.text(_saved), findsOneWidget);
    expectAllHeld();
  });

  group('removing the office pin', () {
    Future<void> stopSharing(WidgetTester tester) async {
      await tapText(tester, 'Stop sharing office pin');
      await tapText(tester, 'Stop sharing');
    }

    setUp(() => server.pin = '2026-12-01T09:00:00Z');

    testWidgets('that did not arrive says that nothing changed', (
      tester,
    ) async {
      await start(tester);
      server.lost = 'pin';
      await stopSharing(tester);

      expect(
        find.text('The office location was not changed. Try again.'),
        findsOneWidget,
      );
      expect(find.text('Stop sharing office pin'), findsOneWidget);
      expectTypedTextKept();
    });

    testWidgets('that arrived without an answer is confirmed', (tester) async {
      await start(tester);
      server
        ..lost = 'pin'
        ..arrives = true;
      await stopSharing(tester);

      expect(find.text(_saved), findsOneWidget);
      expect(find.text('Stop sharing office pin'), findsNothing);
    });
  });
}
