import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:haqsathi/app/widgets/haq_controls.dart';
import 'package:haqsathi/app/router/route_access.dart';
import 'package:haqsathi/core/platform/phone_location.dart';
import 'package:haqsathi/features/account/domain/account_status.dart';
import 'package:haqsathi/features/discovery/data/supabase_lawyer_directory_repository.dart';
import 'package:haqsathi/features/discovery/domain/lawyer_directory.dart';
import 'package:haqsathi/features/profile/data/supabase_citizen_profile_repository.dart';
import 'package:haqsathi/features/profile/domain/citizen_profile.dart';
import 'package:material_ui/material_ui.dart';

import '../../support/app_harness.dart';
import '../../support/fake_directory.dart';
import '../../support/fake_phone.dart';
import '../../support/profile_fakes.dart';

/// Screen 14, and 23 while it loads.
void main() {
  late FakeDirectory directory;
  late FakeLocation location;

  setUp(() {
    directory = FakeDirectory([
      fakeLawyer('Far', city: 'Islamabad', rating: 4.8, ratings: 12),
      fakeLawyer('City', years: 3, free: true, categories: [family, criminal]),
      fakeLawyer(
        'Office',
        pin: (latitude: 34.018, longitude: 71.578),
        years: 1,
        fee: 0,
        categories: [property],
        rating: 4.4,
        ratings: 1,
      ),
    ]);
    location = FakeLocation();
  });

  Future<RunningApp> open(
    WidgetTester tester, {
    AccountStatus account = eligibleCitizen,
  }) => pumpApp(
    tester,
    account: account,
    overrides: [
      lawyerDirectoryRepositoryProvider.overrideWithValue(directory),
      lawyerPortfolioRepositoryProvider.overrideWithValue(directory),
      citizenProfileRepositoryProvider.overrideWithValue(
        FakeProfiles()
          ..first = const CitizenProfile(
            displayName: 'Test Citizen',
            city: 'Peshawar',
          ),
      ),
      phoneLocationProvider.overrideWithValue(location),
    ],
  );

  Finder field() => find.byType(TextField);
  Finder top(String name) => find.text('Adv. $name');

  testWidgets('has the parts of the design in its order', (tester) async {
    final app = await open(tester);
    expect(app.path, lawyerDirectoryPath);
    var last = double.negativeInfinity;
    for (final part in [
      find.text('Find a Lawyer'),
      field(),
      find.textContaining('No emergency?'),
      find.text('Top categories'),
      find.text('Property').first,
      find.text('Nearby lawyers'),
      find.text('Family · Peshawar'),
      find.text('Top lawyers'),
      find.text('Criminal · 8 yrs'),
      find.text('Property · 1 yr'),
      find.text('Family · 3 yrs'),
    ]) {
      expect(part, findsOneWidget, reason: '$part');
      final top = tester.getTopLeft(part).dy;
      expect(top, greaterThan(last), reason: '$part');
      last = top;
    }
    // A title that can be tapped is 48 dp high. That is space enough.
    for (final (title, card) in [
      ('Nearby lawyers', 'Family · Peshawar'),
      ('Top lawyers', 'Criminal · 8 yrs'),
    ]) {
      final cards = find.ancestor(
        of: find.text(card),
        matching: find.byType(InkWell),
      );
      expect(
        tester.getTopLeft(cards.first).dy -
            tester.getBottomLeft(find.text(title)).dy,
        lessThanOrEqualTo(16),
        reason: title,
      );
    }
    expect(find.text('Peshawar'), findsOneWidget);
    expect(find.byTooltip('Filter By'), findsOneWidget);
    expect(find.byType(BackButton), findsNothing);
    expect(location.reads, 0);
  });

  testWidgets('has a tile with a picture for six categories', (tester) async {
    final app = await open(tester);
    final row = find
        .ancestor(of: find.text('Labour'), matching: find.byType(Row))
        .first;
    expect(
      [
        for (final label in tester.widgetList<Text>(
          find.descendant(of: row, matching: find.byType(Text)),
        ))
          label.data,
      ],
      ['Property', 'Criminal', 'Family', 'Labour', 'Rights', 'Tax'],
    );
    expect(
      find.descendant(of: row, matching: find.byType(Icon)),
      findsNWidgets(6),
    );

    await app.tapText('Labour');
    expect(app.path, nearbyLawyersPath);
    expect(find.textContaining('No lawyers match'), findsOneWidget);
    expect(find.widgetWithText(HaqChoice, 'Labour'), findsNWidgets(2));
    await app.back();
    await app.tap(find.text('Property').first);
    expect(top('Office'), findsOneWidget);
    expect(top('City'), findsNothing);
  });

  testWidgets('Nearby lawyers leads to all of them, without a filter', (
    tester,
  ) async {
    final app = await open(tester);
    await app.tapText('Labour');
    await app.back();
    await app.tapText('Nearby lawyers');
    expect(app.path, nearbyLawyersPath);
    for (final name in ['City', 'Office', 'Far']) {
      expect(top(name), findsOneWidget);
    }
  });

  testWidgets('the two cards are the first two of that list', (tester) async {
    final app = await open(tester);
    // Of the city, by experience.
    expect(find.text('Family · Peshawar'), findsOneWidget);
    expect(find.text('Property · Peshawar'), findsOneWidget);

    await app.tapText('Nearby lawyers');
    await app.tapText('Near Me (GPS)');
    await app.back();
    expect(find.text('Property · 1.1 km'), findsOneWidget);
    expect(find.text('Family · about 1 km'), findsOneWidget);

    await app.tapText('Property · 1.1 km');
    expect(app.path, '$lawyerDirectoryPath/Office');
  });

  testWidgets('Top lawyers: best rating, then most experience, five at most', (
    tester,
  ) async {
    directory.lawyers = [
      for (final (id, rating, years) in [
        ('A', null, 40),
        ('B', 4.0, 1),
        ('C', 4.6, 2),
        ('D', 4.6, 9),
        ('E', null, 3),
        ('F', null, 20),
        ('G', 3.1, 30),
      ])
        fakeLawyer(
          id,
          rating: rating,
          ratings: rating == null ? 0 : 7,
          years: years,
          city: 'Multan',
        ),
    ];
    final app = await open(tester);
    final start = tester.getTopLeft(find.text('Top lawyers')).dy;
    final rows = [
      for (final lawyer in directory.lawyers)
        for (final element in top(lawyer.id).evaluate())
          if (tester.getTopLeft(find.byElementPredicate((e) => e == element)).dy
              case final y when y > start)
            (y, lawyer.id),
    ]..sort((a, b) => a.$1.compareTo(b.$1));
    expect([for (final row in rows) row.$2], ['D', 'C', 'B', 'G', 'A']);
    expect(find.text('4.6 (7)', findRichText: true), findsNWidgets(2));
    expect(find.bySemanticsLabel(RegExp('4.6 of 5 stars')), findsWidgets);
    expect(find.text('No ratings yet'), findsWidgets);

    await app.tap(top('D').last);
    expect(app.path, '$lawyerDirectoryPath/D');
  });

  testWidgets('shows what a lawyer asks for, and says "free" when it is', (
    tester,
  ) async {
    await open(tester);
    expect(find.text('Rs. 1,000'), findsOneWidget);
    expect(find.text('Free cases'), findsOneWidget);
    expect(find.text('Free consultation'), findsOneWidget);
  });

  group('a name', () {
    testWidgets('finds lawyers as you type, also one who is busy', (
      tester,
    ) async {
      directory.lawyers = [
        ...directory.lawyers,
        fakeLawyer('Office Two', available: false),
      ];
      final app = await open(tester);
      await tester.enterText(field(), 'off');
      await app.wait(const Duration(milliseconds: 500));
      expect(find.text('Top categories'), findsNothing);
      expect(top('Office'), findsOneWidget);
      expect(top('Office Two'), findsOneWidget);
      expect(top('City'), findsNothing);
      // The list was loaded once.
      expect(directory.owners, hasLength(1));

      await app.tap(top('Office Two'));
      expect(app.path, '$lawyerDirectoryPath/Office%20Two');
    });

    testWidgets('that nobody has', (tester) async {
      final app = await open(tester);
      await tester.enterText(field(), 'zzz');
      await app.wait(const Duration(milliseconds: 500));
      expect(find.text('No lawyer has this name.'), findsOneWidget);
      await tester.enterText(field(), '');
      await app.wait(const Duration(milliseconds: 500));
      expect(find.text('Top categories'), findsOneWidget);
    });
  });

  testWidgets('without lawyers says so, and shows no empty lists', (
    tester,
  ) async {
    directory.lawyers = [];
    await open(tester);
    expect(find.textContaining('No lawyers have joined yet'), findsOneWidget);
    expect(find.text('Top lawyers'), findsNothing);
  });

  group('while it loads', () {
    testWidgets('has the parts of the design, then the lawyers', (
      tester,
    ) async {
      final loading = directory.delayed = Completer();
      final app = await open(tester);
      expect(find.text('Finding verified lawyers near you…'), findsOneWidget);
      expect(
        find.textContaining('You can still read your rights while you wait'),
        findsOneWidget,
      );
      expect(find.text('Peshawar'), findsOneWidget);
      loading.complete(
        LawyerDirectory(
          lawyers: directory.lawyers,
          categories: directory.categories,
        ),
      );
      await app.wait(const Duration(seconds: 1));
      expect(find.text('Finding verified lawyers near you…'), findsNothing);
      expect(find.text('Top lawyers'), findsOneWidget);
    });

    testWidgets('holds still when motion is reduced', (tester) async {
      tester.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(disableAnimations: true);
      addTearDown(
        tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
      );
      directory.delayed = Completer();
      await open(tester);
      expect(find.text('Finding verified lawyers near you…'), findsOneWidget);
      expect(tester.hasRunningAnimations, isFalse);
    });

    testWidgets(
      'a list that comes after another person signed in is not shown',
      (tester) async {
        final loading = directory.delayed = Completer();
        final app = await open(tester);
        directory.delayed = null;
        directory.lawyers = [];
        app.session.switchTo('second');
        await app.wait(const Duration(seconds: 1));
        loading.complete(
          LawyerDirectory(lawyers: [fakeLawyer('One')], categories: const []),
        );
        await app.wait(const Duration(seconds: 1));
        expect(top('One'), findsNothing);
        expect(directory.owners, hasLength(2));
      },
    );
  });

  testWidgets('a failed load says so without details and can be tried again', (
    tester,
  ) async {
    directory.error = StateError('private');
    final app = await open(tester);
    expect(find.textContaining('could not be loaded'), findsOneWidget);
    expect(find.textContaining('private'), findsNothing);
    directory.error = null;
    await app.tapText('Try again');
    expect(find.text('Top lawyers'), findsOneWidget);
  });

  testWidgets('an admin comes to none of the three pages', (tester) async {
    final app = await open(
      tester,
      account: const AccountStatus(
        role: AccountRole.admin,
        isActive: true,
        lawyerStatus: null,
        requiredConsentVersion: 'privacy-safety-v1',
        hasCurrentConsent: true,
      ),
    );
    for (final page in [
      lawyerDirectoryPath,
      nearbyLawyersPath,
      lawyerFiltersPath,
    ]) {
      await app.go(page);
      expect(app.path, adminOverviewPath, reason: page);
    }
    expect(directory.owners, isEmpty);
  });

  testWidgets('in Urdu, dark and with large text on a narrow phone', (
    tester,
  ) async {
    tester.platformDispatcher.platformBrightnessTestValue = Brightness.dark;
    tester.platformDispatcher.textScaleFactorTestValue = 1.4;
    addTearDown(() {
      tester.platformDispatcher.clearPlatformBrightnessTestValue();
      tester.platformDispatcher.clearTextScaleFactorTestValue();
    });
    final app = await open(tester);
    tester.view.physicalSize = const Size(320, 640);
    await app.chooseLanguage('ur');
    expect(find.text('وکیل تلاش کریں'), findsOneWidget);
    expect(tester.takeException(), isNull);
    final title = tester.element(find.text('وکیل تلاش کریں'));
    expect(Directionality.of(title), TextDirection.rtl);
    expect(Theme.of(title).brightness, Brightness.dark);

    await app.go(nearbyLawyersPath);
    expect(
      find.textContaining('اردو، پشتو', skipOffstage: false),
      findsWidgets,
    );
    expect(tester.takeException(), isNull);
    await app.go(lawyerFiltersPath);
    // The page builds what is near the screen.
    await tester.scrollUntilVisible(
      find.widgetWithText(HaqChoice, 'پشتو'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await app.tap(find.widgetWithText(HaqChoice, 'پشتو'));
    expect(tester.takeException(), isNull);
  });
}
