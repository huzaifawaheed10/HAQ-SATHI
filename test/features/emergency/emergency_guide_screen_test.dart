import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:haqsathi/app/router/route_access.dart';
import 'package:haqsathi/app/settings/preference_store.dart';
import 'package:haqsathi/app/widgets/entry_header.dart';
import 'package:haqsathi/app/widgets/haq_parts.dart';
import 'package:haqsathi/app/widgets/not_government_notice.dart';
import 'package:haqsathi/core/platform/external_app.dart';
import 'package:haqsathi/core/platform/phone_location.dart';
import 'package:haqsathi/core/text/bidi_isolate.dart';
import 'package:haqsathi/core/theme/haq_key.dart';
import 'package:haqsathi/features/emergency/data/helpline_repository.dart';
import 'package:haqsathi/features/emergency/domain/helpline.dart';
import 'package:haqsathi/features/emergency/presentation/emergency_guide_screen.dart';
import 'package:haqsathi/features/profile/data/supabase_citizen_profile_repository.dart';
import 'package:haqsathi/features/profile/domain/citizen_profile.dart';
import 'package:haqsathi/features/rights/data/bundled_rights_content_repository.dart';
import 'package:haqsathi/features/rights/domain/rights_article.dart';
import 'package:material_ui/material_ui.dart';

import '../../support/app_actions.dart';
import '../../support/fake_phone.dart';
import '../../support/feature_test_harness.dart';
import '../../support/memory_preferences.dart';
import '../../support/profile_fakes.dart';

const _message =
    'HaqSathi alert: police have stopped or arrested me. Please check on me '
    'and help me reach a lawyer.';

class _Rights implements RightsContentRepository {
  List<RightsArticle> items = const [
    RightsArticle(
      no: '10',
      title: 'Synthetic arrest title',
      category: 'police',
      keywords: ['arrest'],
      simpleEn: 'Synthetic summary of an arrest.',
      simpleUr: 'گرفتاری کا مصنوعی خلاصہ۔',
    ),
  ];

  @override
  Future<List<RightsArticle>> articles() async => items;
}

class _Lines implements HelplineRepository {
  List<Helpline> lines = bundledHelplines;

  @override
  Future<List<Helpline>?> onPhone() async => null;

  @override
  Future<List<Helpline>> load() async => lines;
}

void main() {
  late FakeCitizenSession auth;
  late FakeProfiles profiles;
  late FakeLocation location;
  late _Rights rights;
  late _Lines lines;
  late MemoryPreferences settings;
  late List<Uri> opened;

  setUp(() {
    auth = FakeCitizenSession();
    profiles = FakeProfiles();
    location = FakeLocation();
    rights = _Rights();
    lines = _Lines();
    settings = MemoryPreferences();
    opened = [];
  });
  tearDown(() => auth.events.close());

  Future<void> start(
    WidgetTester tester, {
    Locale locale = const Locale('en'),
    Future<bool> Function(Uri uri)? open,
  }) => pumpFeature(
    tester,
    screen: const EmergencyGuideScreen(),
    locale: locale,
    overrides: [
      ...signedInOverrides(auth),
      citizenProfileRepositoryProvider.overrideWithValue(profiles),
      externalAppProvider.overrideWithValue(
        open ??
            (uri) async {
              opened.add(uri);
              return true;
            },
      ),
      rightsContentRepositoryProvider.overrideWithValue(rights),
      helplineRepositoryProvider.overrideWithValue(lines),
      phoneLocationProvider.overrideWithValue(location),
      preferenceStoreProvider.overrideWithValue(PreferenceStore(settings)),
    ],
  );

  /// The text of the message, decoded as Android does it.
  String body() =>
      Uri.decodeComponent(opened.single.query.substring('body='.length));

  /// The saved contact, as a row that is only read.
  Finder contactRow(String number) => find.byWidgetPredicate(
    (widget) =>
        widget is HaqFact &&
        widget.label == 'Emergency Contact' &&
        widget.value == number,
  );

  testWidgets('has the parts of the design in its order', (tester) async {
    await start(tester);
    expect(contactRow('000-222'), findsOneWidget);
    var last = double.negativeInfinity;
    for (final text in [
      'Immediate Steps\n(Stay Calm)',
      "Ask for the officer's name, rank and police station.",
      'Ask what the specific charge or warrant is.',
      'Do not sign blank or unread papers (Art. 13).',
      'Insist on calling a family member or lawyer.',
      'Family Location SMS Alert',
      '000-222',
      'Open Pre-Filled SMS + GPS Pin',
      'Verified Legal Aid Helplines',
      'Ministry of Human Rights',
      'Police emergency',
      'Keep a record',
      "The officer's name, rank and station",
      'Time and place of the stop',
      'What was said and who saw it',
      'These steps are a draft, not yet legally reviewed.',
    ]) {
      expect(find.text(text), findsOneWidget, reason: text);
      final top = tester.getTopLeft(find.text(text)).dy;
      expect(top, greaterThan(last), reason: text);
      last = top;
    }
    for (final (name, call) in [
      ('Ministry of Human Rights', 'Call 1099'),
      ('Police emergency', 'Call 15'),
    ]) {
      expect(
        tester.getBottomLeft(find.text(call)).dy,
        lessThanOrEqualTo(tester.getTopLeft(find.text(name)).dy),
      );
    }
    // Only in the menu: the design does not have them.
    expect(find.text('What to avoid'), findsNothing);
    expect(find.text('Your rights'), findsNothing);
    expect(find.byType(NotGovernmentNotice), findsNothing);
  });

  testWidgets('the parts are in Urdu too', (tester) async {
    await start(tester, locale: const Locale('ur'));
    for (final text in [
      'افسر کا نام، عہدہ اور تھانہ پوچھیں۔',
      'کیا کہا گیا اور کس کس نے دیکھا',
      'وزارت انسانی حقوق',
      'پولیس ایمرجنسی',
    ]) {
      expect(find.text(text), findsOneWidget, reason: text);
    }
    expect(find.textContaining("Ask for the officer's name"), findsNothing);
  });

  group('the family SMS', () {
    testWidgets('has a link to where the phone is', (tester) async {
      await start(tester);
      // Nothing is read before the tap.
      expect(location.reads, 0);
      await tapText(tester, 'Open Pre-Filled SMS + GPS Pin');

      expect(opened.single.scheme, 'sms');
      expect(opened.single.path, '000222');
      expect(
        body(),
        '$_message\nI am here: '
        'https://maps.google.com/?q=34.00800,71.57800',
      );
      // Somebody who needs help does not wait long.
      expect(location.search, const Duration(seconds: 10));
      // A police station is a building, where GPS often finds nothing.
      expect(location.exact, isFalse);
      expect(settings.values, isEmpty);
    });

    testWidgets('goes to a number that was typed with Urdu digits', (
      tester,
    ) async {
      profiles.first = const CitizenProfile(emergencyPhone: '۰۳۰۰ ۰۰۰۰۳۲۱');
      await start(tester);
      await tapText(tester, 'Open Pre-Filled SMS + GPS Pin');
      expect(opened.single.path, '03000000321');
    });

    testWidgets('says that it looks for the place, once', (tester) async {
      location.searching = Completer();
      await start(tester);
      await tapText(tester, 'Open Pre-Filled SMS + GPS Pin');
      final button = find.widgetWithText(
        FilledButton,
        'Finding your location…',
      );
      expect(tester.widget<FilledButton>(button).onPressed, isNull);
      expect(opened, isEmpty);

      location.searching!.complete();
      await settle(tester);
      expect(opened, hasLength(1));
      expect(find.text('Open Pre-Filled SMS + GPS Pin'), findsOneWidget);
    });

    testWidgets('stops looking when the page is left', (tester) async {
      location.searching = Completer();
      await start(tester);
      await tapText(tester, 'Open Pre-Filled SMS + GPS Pin');
      await tapText(tester, 'Rights');
      await tester.pump(const Duration(seconds: 1));
      expect(location.cancels, 1);

      location.searching!.complete();
      await settle(tester);
      expect(opened, isEmpty);
    });

    for (final (problem, reason) in [
      (
        LocationProblem.off,
        'The SMS has no location, because location is off on this phone.',
      ),
      (
        LocationProblem.denied,
        'The SMS has no location, because the app may not use it.',
      ),
      (
        LocationProblem.notFound,
        'The SMS has no location, because the phone did not find it in time.',
      ),
    ]) {
      testWidgets('opens without a place when it is ${problem.name}', (
        tester,
      ) async {
        location.problem = problem;
        await start(tester);
        await tapText(tester, 'Open Pre-Filled SMS + GPS Pin');
        expect(body(), _message);
        expect(find.text(reason), findsOneWidget);

        location.problem = null;
        opened.clear();
        await tapText(tester, 'Open Pre-Filled SMS + GPS Pin');
        expect(body(), contains('maps.google.com'));
        expect(find.text(reason), findsNothing);
      });
    }

    testWidgets('has no place when the person switched it off', (tester) async {
      settings.values['ui.use_location'] = 'false';
      await start(tester);
      expect(find.text('Open Pre-Filled SMS + GPS Pin'), findsNothing);
      await tapText(tester, 'Open Pre-Filled SMS');
      expect(body(), _message);
      expect(location.reads, 0);
    });

    testWidgets('says when no SMS app opens', (tester) async {
      await start(tester, open: (_) async => throw StateError('no app'));
      await tapText(tester, 'Open Pre-Filled SMS + GPS Pin');
      expect(find.text('The SMS app could not be opened.'), findsOneWidget);
    });

    testWidgets('has the red button of the design', (tester) async {
      await start(tester);
      final button = find.widgetWithText(
        FilledButton,
        'Open Pre-Filled SMS + GPS Pin',
      );
      final style = tester.widget<FilledButton>(button).style!;
      expect(
        (style.shape!.resolve({})! as KeyShape).look,
        KeyLook.of(HaqPalette.of(tester.element(button)), KeyKind.danger),
      );
    });
  });

  group('without a saved contact', () {
    setUp(() => profiles.first = const CitizenProfile(displayName: 'Citizen'));

    testWidgets('a citizen types a number, or saves one', (tester) async {
      await start(tester);
      final button = find.widgetWithText(
        FilledButton,
        'Open Pre-Filled SMS + GPS Pin',
      );
      expect(tester.widget<FilledButton>(button).onPressed, isNull);

      await tester.enterText(find.byType(TextField), '0300 1234567');
      await tapText(tester, 'Open Pre-Filled SMS + GPS Pin');
      expect(opened.single.path, contains('1234567'));
      expect(profiles.contacts, isEmpty);

      await tapLink(tester, 'Save one in My Profile');
      await settle(tester);
      expect(find.text('STUB $citizenProfilePath'), findsOneWidget);
    });

    testWidgets('a number that is none is not used', (tester) async {
      await start(tester);
      await tester.enterText(find.byType(TextField), '12');
      await settle(tester);
      expect(
        tester
            .widget<FilledButton>(
              find.widgetWithText(
                FilledButton,
                'Open Pre-Filled SMS + GPS Pin',
              ),
            )
            .onPressed,
        isNull,
      );
    });
  });

  group('the saved contact', () {
    testWidgets('shows that it loads', (tester) async {
      profiles.pendingLoad = Completer<CitizenProfile>();
      await start(tester);
      expect(find.byType(LinearProgressIndicator), findsOneWidget);
    });

    testWidgets('that cannot be loaded leaves the rest of the page, and a '
        'number can be typed', (tester) async {
      // With no connection the saved contact cannot be read from the server.
      profiles.loadError = const SocketException('Network is unreachable');
      await start(tester);
      expect(
        find.text('Your emergency contact could not be loaded. Try again.'),
        findsOneWidget,
      );
      expect(find.text('Immediate Steps\n(Stay Calm)'), findsOneWidget);
      expect(find.text('Call 1099'), findsOneWidget);
      expect(find.text('Call 15'), findsOneWidget);
      expect(find.text('Keep a record'), findsOneWidget);

      await tester.enterText(find.byType(TextField), '0300 1234567');
      await tapText(tester, 'Open Pre-Filled SMS + GPS Pin');
      expect(opened.single.path, contains('1234567'));
    });

    testWidgets('is loaded once more with Try again', (tester) async {
      profiles.loadError = StateError('network');
      await start(tester);
      final failed = profiles.loads.length;
      expect(failed, greaterThan(0));

      profiles.loadError = null;
      await tapText(tester, 'Try again');
      expect(profiles.loads.length, failed + 1);
      expect(contactRow('000-222'), findsOneWidget);
      expect(find.textContaining('could not be loaded'), findsNothing);
      expect(find.text('Try again'), findsNothing);
    });
  });

  group('a helpline', () {
    testWidgets('opens the phone app with its number', (tester) async {
      await start(tester);
      await tapText(tester, 'Call 15');
      expect(opened, [Uri(scheme: 'tel', path: '15')]);
      expect(find.textContaining('could not be opened'), findsNothing);
    });

    testWidgets('says so when no phone app opens', (tester) async {
      var works = false;
      await start(tester, open: (_) async => works);
      await tapText(tester, 'Call 15');
      const failed = 'The phone app could not be opened. Dial 15 yourself.';
      expect(find.text(failed), findsOneWidget);

      works = true;
      await tapText(tester, 'Call 15');
      expect(find.text(failed), findsNothing);
    });

    testWidgets('says so when opening the phone app fails, in Urdu too', (
      tester,
    ) async {
      await start(
        tester,
        locale: const Locale('ur'),
        open: (_) async => throw StateError('no app'),
      );
      await tapText(tester, '${isolated('1099')} پر کال');
      expect(
        find.text('فون ایپ نہیں کھل سکی۔ 1099 خود ڈائل کریں۔'),
        findsOneWidget,
      );
    });

    testWidgets('comes from the list that an admin keeps', (tester) async {
      lines.lines = const [
        Helpline(
          id: 'a',
          nameEn: 'Synthetic legal aid',
          nameUr: 'مصنوعی قانونی امداد',
          phone: '0800-00000',
          area: 'Pakistan',
          source: 'https://example.invalid',
          noteEn: 'Open on weekdays.',
        ),
      ];
      await start(tester);
      expect(find.text('Synthetic legal aid'), findsOneWidget);
      expect(find.text('Open on weekdays.'), findsOneWidget);
      expect(find.text('Call 1099'), findsNothing);
      await tapText(tester, 'Call 0800-00000');
      expect(opened.single.path, '0800-00000');
    });
  });

  group('the menu', () {
    Future<void> open(WidgetTester tester, String entry) async {
      await tester.tap(find.byTooltip('More'));
      await tester.pumpAndSettle();
      await tester.tap(find.text(entry));
      await tester.pumpAndSettle();
    }

    testWidgets('has what to avoid', (tester) async {
      await start(tester);
      await open(tester, 'What to avoid');
      for (final line in [
        'Do not run, push or fight.',
        'Do not sign blank or unread papers.',
        'Do not give false information.',
        'Do not offer money.',
      ]) {
        expect(find.text(line), findsOneWidget);
      }
      await tapText(tester, 'Close');
      await tester.pumpAndSettle();
      expect(find.text('Do not offer money.'), findsNothing);
    });

    testWidgets('has Articles 9, 10, 13 and 14 and opens one', (tester) async {
      await start(tester);
      await open(tester, 'Your rights');
      for (final no in ['9', '10', '13', '14']) {
        expect(find.textContaining('Article $no:'), findsOneWidget);
      }
      await tapText(tester, 'Article 10: Arrest and detention');
      await tester.pumpAndSettle();
      expect(
        find.text('Art. 10\u00A0· Synthetic arrest title'),
        findsOneWidget,
      );
    });

    testWidgets('says so when an article is not in this version', (
      tester,
    ) async {
      rights.items = const [];
      await start(tester);
      await open(tester, 'Your rights');
      await tapText(tester, 'Article 9: Security of person');
      expect(
        find.textContaining('This article is not in this version yet'),
        findsOneWidget,
      );
    });
  });
}
