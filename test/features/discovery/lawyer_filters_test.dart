import 'package:flutter_test/flutter_test.dart';
import 'package:haqsathi/app/widgets/haq_controls.dart';
import 'package:haqsathi/app/router/route_access.dart';
import 'package:haqsathi/app/widgets/haq_parts.dart';
import 'package:haqsathi/core/platform/phone_location.dart';
import 'package:haqsathi/features/discovery/data/saved_filters.dart';
import 'package:haqsathi/features/discovery/data/supabase_lawyer_directory_repository.dart';
import 'package:haqsathi/features/discovery/domain/lawyer_search.dart';
import 'package:haqsathi/features/profile/data/supabase_citizen_profile_repository.dart';
import 'package:haqsathi/features/profile/domain/citizen_profile.dart';
import 'package:material_ui/material_ui.dart';

import '../../support/app_harness.dart';
import '../../support/fake_directory.dart';
import '../../support/fake_phone.dart';
import '../../support/memory_preferences.dart';
import '../../support/profile_fakes.dart';

/// Screen 15.
void main() {
  late FakeDirectory directory;
  late FakeLocation location;
  late MemoryPreferences phone;

  setUp(() {
    directory = FakeDirectory([
      fakeLawyer('New', years: 0, fee: 0, languages: ['en']),
      fakeLawyer('Cheap', years: 3, fee: 50000, categories: [family]),
      fakeLawyer('Free', years: 7, fee: 200000, free: true, languages: ['ps']),
      fakeLawyer('Good', years: 12, fee: 300000, rating: 4.6, ratings: 9),
      fakeLawyer('Fair', years: 30, fee: 900000, rating: 4, ratings: 2),
      fakeLawyer('Far', city: 'Karachi', fee: 0),
      fakeLawyer('Busy', available: false),
    ]);
    location = FakeLocation();
    phone = MemoryPreferences();
  });

  Future<RunningApp> open(WidgetTester tester) async {
    final app = await pumpApp(
      tester,
      overrides: [
        lawyerDirectoryRepositoryProvider.overrideWithValue(directory),
        citizenProfileRepositoryProvider.overrideWithValue(
          FakeProfiles()
            ..first = const CitizenProfile(
              displayName: 'Test Citizen',
              city: 'Peshawar',
            ),
        ),
        phoneLocationProvider.overrideWithValue(location),
        savedFiltersStoreProvider.overrideWithValue(SavedFiltersStore(phone)),
      ],
    );
    await app.tap(find.byTooltip('Filter By'));
    expect(app.path, lawyerFiltersPath);
    return app;
  }

  Finder choice(String label) => find.widgetWithText(HaqChoice, label);
  void matches(int count) => expect(
    find.text(switch (count) {
      0 => 'No lawyer matches',
      1 => '1 lawyer matches',
      _ => '$count lawyers match',
    }),
    findsOneWidget,
  );

  Set<String> shown() => {
    for (final lawyer in directory.lawyers)
      if (find.text(lawyer.name!).evaluate().isNotEmpty) lawyer.id,
  };

  testWidgets('has the parts of the design in its order', (tester) async {
    await open(tester);
    var last = double.negativeInfinity;
    for (final part in [
      find.text('Filter By'),
      find.text('6 lawyers match'),
      find.text('Work experience'),
      find.text('Under 1 year'),
      find.text('1 to 5 years'),
      find.text('5 to 10 years'),
      find.text('Distance'),
      choice('5 km'),
      find.text('Consultation fee'),
      find.byType(Slider),
      find.text('Rs.\u00A00'),
      find.text('Minimum rating'),
      choice('4.0+'),
      find.text('Category'),
      choice('Criminal'),
      find.text('Language'),
      choice('Pashto'),
      find.text('Free cases only'),
      find.text('Available now'),
      find.text('Saved filters'),
      find.text('Apply Filters'),
    ]) {
      expect(part, findsOneWidget, reason: '$part');
      final top = tester.getTopLeft(part).dy;
      expect(top, greaterThan(last), reason: '$part');
      last = top;
    }
    // The years stand in two columns.
    for (final (left, right) in [
      ('Under 1 year', '10 to 15 years'),
      ('1 to 5 years', '15 to 20 years'),
      ('5 to 10 years', '20 years or more'),
    ]) {
      expect(
        tester.getTopLeft(find.text(right)).dx,
        greaterThan(tester.getTopRight(find.text(left)).dx),
        reason: right,
      );
    }
    expect(find.text('Any fee'), findsOneWidget);
    for (final label in ['10 km', '25 km', '4.5+', 'Family', 'Urdu']) {
      expect(choice(label), findsOneWidget, reason: label);
    }
    expect(choice('Any'), findsNWidgets(2));
    // The categories of the design come first.
    final areas = [
      for (final chip in tester.widgetList<HaqChoice>(find.byType(HaqChoice)))
        chip.label,
    ];
    expect(areas.sublist(areas.indexOf('Criminal')).take(7), [
      'Criminal',
      'Family',
      'Property',
      'Labour',
      'Constitutional and human rights',
      'Cybercrime',
      'Tax',
    ]);
    expect(find.text('Reset'), findsOneWidget);
    expect(find.byType(NavigationBar), findsNothing);
  });

  testWidgets('counts at once what a choice leaves', (tester) async {
    final app = await open(tester);
    matches(6);
    await app.tapText('1 to 5 years');
    matches(1);
    await app.tapText('5 to 10 years');
    matches(3);
    await app.tapText('1 to 5 years');
    await app.tapText('5 to 10 years');
    matches(6);

    await app.tap(choice('4.0+'));
    matches(2);
    await app.tap(choice('4.5+'));
    matches(1);
    await app.tap(choice('Any').last);
    matches(6);

    await app.tap(choice('Family'));
    matches(1);
    await app.tap(choice('Criminal'));
    matches(5);
    // The same choice again takes it back.
    await app.tap(choice('Criminal'));
    matches(6);

    await app.tap(choice('English'));
    matches(1);
    await app.tap(choice('Pashto'));
    matches(6);
    await app.tap(choice('English'));
    await app.tap(choice('Pashto'));

    await app.tapText('Free cases only');
    matches(1);
    await app.tapText('Free cases only');
    await app.tapText('Available now');
    matches(7);
  });

  testWidgets('the fee goes in steps, up to any fee', (tester) async {
    final app = await open(tester);
    Future<void> drag(double to) async {
      final box = tester.getRect(find.byType(Slider));
      await tester.tapAt(
        Offset(box.left + 24 + (box.width - 48) * to, box.center.dy),
      );
      await app.wait(Duration.zero);
    }

    await drag(4 / 11);
    expect(find.text('Up to Rs.\u00A02,000'), findsOneWidget);
    matches(4);
    await drag(0);
    expect(find.text('Up to Rs.\u00A00'), findsOneWidget);
    matches(2);
    await drag(1);
    expect(find.text('Any fee'), findsOneWidget);
    matches(6);
  });

  testWidgets('a distance asks for the place after the tap', (tester) async {
    final app = await open(tester);
    expect(location.reads, 0);
    await app.tap(choice('10 km'));
    expect(location.reads, 1);
    expect(tester.widget<HaqChoice>(choice('10 km')).selected, isTrue);
    matches(5);
    await app.tap(choice('Any').first);
    matches(6);
    // The place is known now.
    await app.tap(choice('5 km'));
    expect(location.reads, 1);
    matches(5);
  });

  testWidgets('a distance without a place says why and offers to turn it on', (
    tester,
  ) async {
    location.problem = LocationProblem.off;
    final app = await open(tester);
    await app.tap(choice('10 km'));
    expect(tester.widget<HaqChoice>(choice('10 km')).selected, isFalse);
    expect(find.text('Location is off'), findsOneWidget);
    matches(6);

    location.problem = null;
    await app.tapText('Turn on location');
    expect(find.text('Location is off'), findsNothing);
    await app.tap(choice('10 km'));
    matches(5);
  });

  testWidgets('Apply shows what is left, Reset takes all back', (tester) async {
    final app = await open(tester);
    await app.tap(choice('4.0+'));
    await app.tapText('Apply Filters');
    expect(app.path, nearbyLawyersPath);
    expect(shown(), {'Good', 'Fair'});

    // The list shows what is on, and it leads back to the filters.
    await app.tap(choice('4.0+ stars'));
    expect(app.path, lawyerFiltersPath);
    expect(tester.widget<HaqChoice>(choice('4.0+')).selected, isTrue);
    await app.tapText('Reset');
    matches(6);
    await app.tapText('Apply Filters');
    expect(app.path, nearbyLawyersPath);
    expect(shown(), hasLength(6));
    expect(choice('4.0+ stars'), findsNothing);
  });

  testWidgets('closing changes nothing', (tester) async {
    final app = await open(tester);
    await app.tap(choice('4.5+'));
    await app.tap(find.byTooltip('Close'));
    expect(app.path, lawyerDirectoryPath);
    await app.tap(find.byTooltip('Filter By'));
    matches(6);
  });

  group('saved filters', () {
    testWidgets('are the last three that were applied', (tester) async {
      final app = await open(tester);
      expect(
        find.text('The last filters you apply are kept here, on this phone.'),
        findsOneWidget,
      );
      Future<void> apply(List<String> choices) async {
        for (final label in choices) {
          await app.tap(find.text(label));
        }
        await app.tapText('Apply Filters');
        await app.back();
        await app.tap(find.byTooltip('Filter By'));
      }

      await apply(['Family']);
      expect(find.widgetWithText(HaqChoice, 'Family'), findsNWidgets(2));
      await apply(['Family', 'Free cases only']);
      await apply(['Free cases only', 'Criminal', '10 km']);
      await apply(['Reset', 'Free cases only']);
      final saved = find.descendant(
        of: find
            .ancestor(
              of: find.text('Saved filters'),
              matching: find.byType(Column),
            )
            .first,
        matching: find.byType(HaqChoice),
      );
      expect(
        [for (final chip in tester.widgetList<HaqChoice>(saved)) chip.label],
        ['Free cases', 'Criminal\u00A0· 10 km', 'Family'],
      );
    });

    testWidgets('fill the page with one tap', (tester) async {
      await SavedFiltersStore(phone)
          .write([const LawyerFilters(categoryId: 3, freeOnly: true)]);
      final app = await open(tester);
      await app.tapText('Family\u00A0· Free cases');
      expect(tester.widget<HaqChoice>(choice('Family')).selected, isTrue);
      matches(0);
    });

    testWidgets('that cannot be read are left out', (tester) async {
      phone.values[SavedFiltersStore.key] = '[{"category": "x"}]';
      await open(tester);
      expect(find.textContaining('The last filters you apply'), findsOneWidget);
    });

    testWidgets('are gone when the person signs out', (tester) async {
      await SavedFiltersStore(phone)
          .write([const LawyerFilters(freeOnly: true)]);
      final app = await open(tester);
      await app.tap(find.byTooltip('Close'));
      await app.go(settingsPath);
      await app.tapText('Sign out');
      await app.wait(const Duration(seconds: 1));
      expect(phone.values[SavedFiltersStore.key], isNull);
    });
  });
}
