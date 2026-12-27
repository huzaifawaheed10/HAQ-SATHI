import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:haqsathi/app/widgets/entry_header.dart';
import 'package:haqsathi/core/platform/external_app.dart';
import 'package:haqsathi/features/emergency/presentation/emergency_guide_screen.dart';
import 'package:haqsathi/features/profile/data/supabase_citizen_profile_repository.dart';
import 'package:haqsathi/features/profile/domain/citizen_profile.dart';
import 'package:haqsathi/features/rights/data/article_opening_repository.dart';
import 'package:haqsathi/features/rights/data/bundled_rights_content_repository.dart';
import 'package:haqsathi/features/rights/domain/rights_article.dart';
import 'package:material_ui/material_ui.dart';

import '../../support/feature_test_harness.dart';
import '../../support/profile_fakes.dart';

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

class _Openings implements ArticleOpeningRepository {
  final counted = <String>[];

  @override
  Future<void> count(String articleNo) async => counted.add(articleNo);
}

void main() {
  late FakeCitizenSession auth;
  late FakeProfiles profiles;
  late _Rights rights;
  late _Openings openings;

  setUp(() {
    rights = _Rights();
    openings = _Openings();
    auth = FakeCitizenSession();
    profiles = FakeProfiles();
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
      if (open != null) externalAppProvider.overrideWithValue(open),
      rightsContentRepositoryProvider.overrideWithValue(rights),
      articleOpeningRepositoryProvider.overrideWithValue(openings),
    ],
  );

  group('a helpline', () {
    testWidgets('opens the phone app with its number', (tester) async {
      final opened = <Uri>[];
      await start(
        tester,
        open: (uri) async {
          opened.add(uri);
          return true;
        },
      );
      await tapText(tester, 'Police emergency: 15');

      expect(opened, [Uri(scheme: 'tel', path: '15')]);
      expect(find.textContaining('could not be opened'), findsNothing);
    });

    testWidgets('says so when no phone app opens', (tester) async {
      var works = false;
      await start(tester, open: (_) async => works);
      await tapText(tester, 'Police emergency: 15');

      const failed = 'The phone app could not be opened. Dial 15 yourself.';
      expect(find.text(failed), findsOneWidget);

      works = true;
      await tapText(tester, 'Police emergency: 15');
      expect(find.text(failed), findsNothing);
    });

    testWidgets('says so when opening the phone app fails', (tester) async {
      await start(tester, open: (_) async => throw StateError('no app'));
      await tapText(
        tester,
        'Ministry of Human Rights, free legal advice: 1099',
      );

      expect(
        find.text('The phone app could not be opened. Dial 1099 yourself.'),
        findsOneWidget,
      );
    });

    testWidgets('says so in Urdu', (tester) async {
      await start(tester, locale: const Locale('ur'), open: (_) async => false);
      await tapText(tester, 'پولیس ایمرجنسی: 15');

      expect(
        find.text('فون ایپ نہیں کھل سکی۔ 15 خود ڈائل کریں۔'),
        findsOneWidget,
      );
    });
  });

  testWidgets('an SMS app that fails to open is said', (tester) async {
    await start(tester, open: (_) async => throw StateError('no app'));
    await tapText(tester, 'Open Pre-Filled SMS');

    expect(find.text('The SMS app could not be opened.'), findsOneWidget);
  });

  testWidgets('the steps appear once, with the draft banner and its note', (
    tester,
  ) async {
    await start(tester);

    expect(find.text('Draft, not yet legally reviewed'), findsOneWidget);
    expect(find.text('These steps and their Urdu are drafts.'), findsOneWidget);
    expect(find.text('Immediate Steps (Stay Calm)'), findsOneWidget);
    expect(
      find.text("• Ask for the officer's name, rank and police station."),
      findsOneWidget,
    );
    expect(find.text('Keep a record'), findsOneWidget);
    expect(find.text('What to do now'), findsNothing);
    expect(find.byType(CheckboxListTile), findsNothing);
    expect(find.textContaining('Stay calm'), findsNothing);
  });

  testWidgets('loading the emergency contact shows progress', (tester) async {
    profiles.pendingLoad = Completer<CitizenProfile>();
    await start(tester);

    expect(find.byType(LinearProgressIndicator), findsOneWidget);
  });

  testWidgets('a failed contact load shows a retryable message', (
    tester,
  ) async {
    profiles.loadError = StateError('network');
    await start(tester);

    expect(
      find.text('Your emergency contact could not be loaded. Try again.'),
      findsOneWidget,
    );
    expect(find.widgetWithText(OutlinedButton, 'Try again'), findsOneWidget);
  });

  testWidgets('Try again loads the saved contact once more', (tester) async {
    profiles.loadError = StateError('network');
    await start(tester);
    final failedLoads = profiles.loads.length;
    expect(failedLoads, greaterThan(0));

    profiles.loadError = null;
    await tapText(tester, 'Try again');

    expect(profiles.loads.length, failedLoads + 1);
    expect(find.text('Emergency contact: 000-222'), findsOneWidget);
    expect(
      find.text('Your emergency contact could not be loaded. Try again.'),
      findsNothing,
    );
    expect(find.text('Try again'), findsNothing);
  });

  testWidgets('offline, the steps and helplines still show', (tester) async {
    // With no connection the saved contact cannot be read from the server.
    profiles.loadError = const SocketException('Network is unreachable');
    await start(tester);

    expect(find.text('Immediate Steps (Stay Calm)'), findsOneWidget);
    expect(
      find.text("• Ask for the officer's name, rank and police station."),
      findsOneWidget,
    );
    expect(find.text('Keep a record'), findsOneWidget);
    expect(
      find.text('Ministry of Human Rights, free legal advice: 1099'),
      findsOneWidget,
    );
    expect(find.text('Police emergency: 15'), findsOneWidget);
    expect(
      find.text('If you are in danger, call for help first.'),
      findsOneWidget,
    );
    expect(
      find.text('Your emergency contact could not be loaded. Try again.'),
      findsOneWidget,
    );
    expect(find.text('Open Pre-Filled SMS'), findsNothing);
  });

  testWidgets('no saved contact asks the user to add one', (tester) async {
    profiles.first = const CitizenProfile(displayName: 'Citizen');
    await start(tester);

    expect(
      find.text('Add an emergency contact in your profile first.'),
      findsOneWidget,
    );
    expect(find.text('Open Pre-Filled SMS'), findsNothing);
  });

  testWidgets('a saved contact shows the red SMS action', (tester) async {
    await start(tester);

    expect(find.text('Emergency contact: 000-222'), findsOneWidget);
    final button = tester.widget<FilledButton>(
      find.widgetWithText(FilledButton, 'Open Pre-Filled SMS'),
    );
    expect(button.style?.backgroundColor?.resolve({}), HaqPalette.urgentRed);
  });

  testWidgets('the helplines say who answers and when 1099 is closed', (
    tester,
  ) async {
    await start(tester);

    expect(
      find.text('Ministry of Human Rights, free legal advice: 1099'),
      findsOneWidget,
    );
    expect(find.text('Not open at night'), findsOneWidget);
    expect(find.textContaining('not yet verified'), findsNothing);
    expect(find.text('Location link not included.'), findsOneWidget);
    expect(find.text('Not connected yet'), findsNothing);
    expect(find.text('Police emergency: 15'), findsOneWidget);
  });

  testWidgets('in Urdu the steps and the record are in Urdu', (tester) async {
    await start(tester, locale: const Locale('ur'));

    expect(find.text('• افسر کا نام، عہدہ اور تھانہ پوچھیں۔'), findsOneWidget);
    expect(find.text('• کیا کہا گیا اور کس کس نے دیکھا'), findsOneWidget);
    expect(find.textContaining("Ask for the officer's name"), findsNothing);
    expect(
      find.text('یہ اقدامات اور ان کا اردو ترجمہ مسودہ ہیں۔'),
      findsOneWidget,
    );
  });

  testWidgets('lists what to avoid', (tester) async {
    await start(tester);

    expect(find.text('What to avoid'), findsOneWidget);
    for (final line in [
      '• Do not run, push or fight.',
      '• Do not sign blank or unread papers.',
      '• Do not give false information.',
      '• Do not offer money.',
    ]) {
      expect(find.text(line), findsOneWidget);
    }
  });

  testWidgets('lists what to avoid in Urdu', (tester) async {
    await start(tester, locale: const Locale('ur'));

    expect(find.text('ان کاموں سے بچیں'), findsOneWidget);
    expect(find.text('• پیسوں کی پیشکش نہ کریں۔'), findsOneWidget);
  });

  testWidgets('names Articles 9, 10, 13 and 14 and opens one', (tester) async {
    await start(tester);

    for (final no in ['9', '10', '13', '14']) {
      expect(find.textContaining('Article $no:'), findsOneWidget);
    }
    await tapText(tester, 'Article 10: Arrest and detention');
    await tester.pumpAndSettle();

    expect(find.text('Art. 10 · Synthetic arrest title'), findsOneWidget);
    expect(openings.counted, ['10']);
  });

  testWidgets('says so when an article is not in this version', (tester) async {
    rights.items = const [];
    await start(tester);
    await tapText(tester, 'Article 9: Security of person');

    expect(
      find.textContaining('This article is not in this version yet'),
      findsOneWidget,
    );
    expect(openings.counted, isEmpty);
  });
}
