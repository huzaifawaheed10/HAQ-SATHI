import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:haqsathi/app/widgets/haq_controls.dart';
import 'package:haqsathi/app/router/route_access.dart';
import 'package:haqsathi/app/settings/preference_store.dart';
import 'package:haqsathi/core/platform/phone_location.dart';
import 'package:haqsathi/features/discovery/data/supabase_lawyer_directory_repository.dart';
import 'package:haqsathi/features/profile/data/supabase_citizen_profile_repository.dart';
import 'package:haqsathi/features/profile/domain/citizen_profile.dart';
import 'package:material_ui/material_ui.dart';

import '../../support/app_harness.dart';
import '../../support/fake_directory.dart';
import '../../support/fake_phone.dart';
import '../../support/memory_preferences.dart';
import '../../support/profile_fakes.dart';

/// The list of screen 09, "Location is off" (24) and the city.
void main() {
  late FakeDirectory directory;
  late FakeProfiles profiles;
  late FakeLocation location;
  late MemoryPreferences phone;

  setUp(() {
    directory = FakeDirectory([
      fakeLawyer('Far', city: 'Islamabad'),
      fakeLawyer('City', free: true, categories: [family, criminal]),
      fakeLawyer(
        'Office',
        pin: (latitude: 34.018, longitude: 71.578),
        years: 1,
        fee: 0,
        categories: [property],
      ),
      fakeLawyer('Nowhere', city: null, categories: [cyber]),
    ]);
    profiles = FakeProfiles()
      ..first = const CitizenProfile(
        displayName: 'Test Citizen',
        city: 'Peshawar',
      );
    location = FakeLocation();
    phone = MemoryPreferences();
  });

  Future<RunningApp> open(WidgetTester tester, {bool list = true}) async {
    final app = await pumpApp(
      tester,
      overrides: [
        lawyerDirectoryRepositoryProvider.overrideWithValue(directory),
        lawyerPortfolioRepositoryProvider.overrideWithValue(directory),
        citizenProfileRepositoryProvider.overrideWithValue(profiles),
        phoneLocationProvider.overrideWithValue(location),
        preferenceStoreProvider.overrideWithValue(PreferenceStore(phone)),
      ],
    );
    if (list) await app.tapText('Nearby lawyers');
    return app;
  }

  /// The names of the lawyers from top to bottom.
  List<String> names(WidgetTester tester) {
    final found = [
      for (final lawyer in directory.lawyers)
        if (find.text(lawyer.name!).evaluate().isNotEmpty) lawyer.name!,
    ];
    double top(String name) => tester.getTopLeft(find.text(name)).dy;
    return found..sort((a, b) => top(a).compareTo(top(b)));
  }

  Finder choice(String label) => find.widgetWithText(HaqChoice, label);
  bool chosen(WidgetTester tester, String label) =>
      tester.widget<HaqChoice>(choice(label)).selected;

  group('the list', () {
    testWidgets('has the parts of the design in its order', (tester) async {
      final app = await open(tester);
      expect(app.path, nearbyLawyersPath);
      var last = double.negativeInfinity;
      for (final part in [
        find.text('Nearby Lawyers'),
        choice('Near Me (GPS)'),
        find.text('Adv. City'),
        find.text('Family & Criminal · Peshawar'),
        find.text('8 yrs exp · Urdu, Pashto · High Court').first,
        find.textContaining(
          'Not sure which lawyer you need?',
          findRichText: true,
        ),
        find.text('Browse categories'),
        find.text('Popular categories'),
        choice('Criminal'),
      ]) {
        expect(part, findsOneWidget, reason: '$part');
        final top = tester.getTopLeft(part).dy;
        expect(top, greaterThan(last), reason: '$part');
        last = top;
      }
      expect(choice('City: Peshawar'), findsOneWidget);
      // One of each on every card.
      for (final button in ['Send Request', 'Profile', 'Report']) {
        expect(find.text(button), findsNWidgets(4), reason: button);
      }
      expect(find.text('Free cases'), findsOneWidget);
      expect(find.text('Rs. 1,000'), findsNWidgets(2));
      expect(find.text('Free consultation'), findsOneWidget);
      expect(find.textContaining('1 yr exp'), findsOneWidget);
    });

    testWidgets('starts with the lawyers of the city, then the others', (
      tester,
    ) async {
      await open(tester);
      expect(names(tester), [
        'Adv. City',
        'Adv. Office',
        'Adv. Far',
        'Adv. Nowhere',
      ]);
      final others = tester.getTopLeft(find.text('Lawyers in other cities')).dy;
      expect(
        others,
        greaterThan(tester.getTopLeft(find.text('Adv. Office')).dy),
      );
      expect(others, lessThan(tester.getTopLeft(find.text('Adv. Far')).dy));
      expect(find.textContaining(' km'), findsNothing);
      expect(location.reads, 0);
    });

    testWidgets('of another city, or of all', (tester) async {
      final app = await open(tester);
      await app.tapText('City: Peshawar');
      await app.tap(find.widgetWithText(ListTile, 'Islamabad'));
      expect(names(tester).first, 'Adv. Far');
      expect(choice('City: Islamabad'), findsOneWidget);
      // Only for this search. The profile keeps its city.
      expect(profiles.details, isEmpty);

      await app.tapText('City: Islamabad');
      await app.tap(find.widgetWithText(ListTile, 'All cities'));
      expect(names(tester), [
        'Adv. City',
        'Adv. Far',
        'Adv. Nowhere',
        'Adv. Office',
      ]);
      expect(find.text('Lawyers in other cities'), findsNothing);
    });

    testWidgets('leads to a request, the profile and a report', (tester) async {
      final app = await open(tester);
      for (final (button, page) in [
        ('Send Request', '$lawyerDirectoryPath/City/request'),
        ('Profile', '$lawyerDirectoryPath/City'),
        ('Report', '$lawyerDirectoryPath/City/report'),
      ]) {
        await app.tapText(button);
        expect(app.path, page);
        await app.back();
        expect(app.path, nearbyLawyersPath);
      }
    });

    testWidgets('a lawyer who takes no requests gets none', (tester) async {
      directory.lawyers = [fakeLawyer('Busy', available: false)];
      final app = await open(tester);
      expect(find.text('Adv. Busy'), findsNothing);
      expect(
        find.text('No lawyers match. Change the filters or the city.'),
        findsOneWidget,
      );

      await app.tapLink('filter by fee, language and distance');
      expect(app.path, lawyerFiltersPath);
      await app.tapText('Available now');
      await app.tapText('Apply Filters');
      expect(app.path, nearbyLawyersPath);
      expect(find.text('Not accepting requests'), findsOneWidget);
      expect(
        tester
            .widget<FilledButton>(
              find.widgetWithText(FilledButton, 'Send Request'),
            )
            .onPressed,
        isNull,
      );
    });

    testWidgets('shows twenty and then more', (tester) async {
      directory.lawyers = [for (var i = 10; i < 35; i++) fakeLawyer('$i')];
      final app = await open(tester);
      // The page builds what is near the screen, so look at both ends.
      Future<bool> has(String name) async {
        await tester.scrollUntilVisible(
          find.text(name).hitTestable(),
          300,
          scrollable: find.byType(Scrollable).first,
          maxScrolls: 60,
        );
        return true;
      }

      expect(await has('Adv. 29'), isTrue);
      await tester.scrollUntilVisible(
        find.text('Show more'),
        300,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Adv. 30'), findsNothing);
      await app.tapText('Show more');
      expect(await has('Adv. 34'), isTrue);
      expect(find.text('Show more'), findsNothing);
    });

    testWidgets('of a popular category, and of all again', (tester) async {
      final app = await open(tester);
      await app.tap(choice('Property'));
      expect(names(tester), ['Adv. Office']);
      await app.tap(choice('Property').last);
      expect(names(tester), hasLength(4));

      // One that is not among them is shown while it is chosen.
      await app.tapText('Browse categories');
      expect(app.path, lawyerDirectoryPath);
      expect(choice('Cybercrime'), findsNothing);
    });
  });

  group('Near Me', () {
    testWidgets('puts the nearest first and says how far they are', (
      tester,
    ) async {
      final app = await open(tester);
      await app.tapText('Near Me (GPS)');
      expect(location.reads, 1);
      expect(names(tester), [
        'Adv. City',
        'Adv. Office',
        'Adv. Far',
        'Adv. Nowhere',
      ]);
      // From the office of one, from the centre of the city of the others.
      expect(find.text('Property · Peshawar · 1.1 km away'), findsOneWidget);
      expect(
        find.text('Criminal · Islamabad · about 139 km away'),
        findsOneWidget,
      );
      expect(find.text('Cybercrime'), findsOneWidget);
      expect(chosen(tester, 'Near Me (GPS)'), isTrue);
      expect(chosen(tester, 'City: Peshawar'), isFalse);
      expect(find.text('Lawyers in other cities'), findsNothing);

      // The city ends it.
      await app.tapText('City: Peshawar');
      await app.tap(find.widgetWithText(ListTile, 'Peshawar'));
      expect(find.textContaining(' km'), findsNothing);
      expect(chosen(tester, 'Near Me (GPS)'), isFalse);
      expect(chosen(tester, 'City: Peshawar'), isTrue);
    });

    testWidgets('keeps the place in memory only', (tester) async {
      final app = await open(tester);
      await app.tapText('Near Me (GPS)');
      expect(phone.values.toString(), isNot(contains('34.0')));
      // It is still known on the first page, and for the next person not.
      await app.back();
      expect(find.text('Property · 1.1 km'), findsOneWidget);
      app.session.switchTo('second');
      await app.wait(const Duration(seconds: 1));
      expect(find.textContaining(' km'), findsNothing);
    });

    testWidgets('says that it looks, and what to do when it finds nothing', (
      tester,
    ) async {
      location.searching = Completer();
      final app = await open(tester);
      await app.tapText('Near Me (GPS)');
      expect(
        tester.widget<HaqChoice>(choice('Finding you…')).onSelected,
        isNull,
      );
      location.problem = LocationProblem.notFound;
      location.searching!.complete();
      await app.wait(const Duration(seconds: 1));
      expect(
        find.text(
          'The phone did not find its location. Try again, or choose a city.',
        ),
        findsOneWidget,
      );
      expect(names(tester), hasLength(4));
    });
  });

  group('Location is off', () {
    testWidgets('has the parts of the design in its order', (tester) async {
      location.problem = LocationProblem.denied;
      final app = await open(tester);
      await app.tapText('Near Me (GPS)');
      var last = double.negativeInfinity;
      for (final part in [
        find.text('Find a Lawyer'),
        find.text('Location is off'),
        find.textContaining('Choose a city to see lawyers'),
        choice('Peshawar'),
        find.text('Turn on location'),
        find.text('Continue with city'),
        find.textContaining('Your exact location is used only'),
        find.text('How distance sorting works'),
        find.text('Nearest lawyers appear first'),
        find.text('You can change the city any time'),
        find.textContaining('never blocks you from reading your rights'),
      ]) {
        expect(part, findsOneWidget, reason: '$part');
        final top = tester.getTopLeft(part).dy;
        expect(top, greaterThan(last), reason: '$part');
        last = top;
      }
      expect(find.text('No GPS'), findsOneWidget);
      for (final city in ['Islamabad', 'Lahore', 'Karachi']) {
        expect(choice(city), findsOneWidget);
      }
    });

    testWidgets('goes on with a city', (tester) async {
      location.problem = LocationProblem.denied;
      final app = await open(tester);
      await app.tapText('Near Me (GPS)');
      // The city of the profile is chosen already.
      expect(chosen(tester, 'Peshawar'), isTrue);
      await app.tap(choice('Islamabad'));
      await app.tapText('Continue with city');
      expect(app.path, nearbyLawyersPath);
      expect(find.text('Location is off'), findsNothing);
      expect(names(tester).first, 'Adv. Far');
      expect(profiles.details, isEmpty);
    });

    testWidgets('opens the settings of the phone, then tries again', (
      tester,
    ) async {
      for (final problem in [LocationProblem.off, LocationProblem.denied]) {
        location
          ..problem = problem
          ..settings.clear();
        final app = await open(tester);
        await app.tapText('Near Me (GPS)');
        await app.tapText('Turn on location');
        expect(location.settings, [problem]);

        location.problem = null;
        await app.leaveAndReturn();
        expect(find.text('Location is off'), findsNothing);
        expect(find.textContaining('139 km'), findsOneWidget);
      }
    });

    testWidgets('is what a citizen without a city starts with', (tester) async {
      profiles.first = const CitizenProfile(displayName: 'Test Citizen');
      final app = await open(tester, list: false);
      expect(app.path, lawyerDirectoryPath);
      expect(find.text('Location is off'), findsOneWidget);
      // Nothing was asked for yet.
      expect(location.reads, 0);

      await app.tap(choice('Lahore'));
      await app.tapText('Continue with city');
      expect(find.text('Top lawyers'), findsOneWidget);
      // From now on it is the city of the profile.
      expect(profiles.details.single.city, 'Lahore');
      expect(profiles.details.single.name, 'Test Citizen');
    });

    testWidgets('without a chosen city asks for one', (tester) async {
      profiles.first = const CitizenProfile(displayName: 'Test Citizen');
      final app = await open(tester, list: false);
      await app.tapText('Continue with city');
      expect(find.widgetWithText(ListTile, 'All cities'), findsNothing);
      await app.tap(find.widgetWithText(ListTile, 'Abbottabad'));
      expect(find.text('Top lawyers'), findsOneWidget);
      expect(profiles.details.single.city, 'Abbottabad');
    });

    testWidgets('a city that cannot be saved is still used', (tester) async {
      profiles
        ..first = const CitizenProfile(displayName: 'Test Citizen')
        ..detailsError = StateError('offline');
      final app = await open(tester, list: false);
      await app.tap(choice('Peshawar'));
      await app.tapText('Continue with city');
      expect(find.text('Top lawyers'), findsOneWidget);
    });

    testWidgets('comes when the switch of the app is off, and turns it on', (
      tester,
    ) async {
      phone.values['ui.use_location'] = 'false';
      final app = await open(tester);
      await app.tapText('Near Me (GPS)');
      expect(location.reads, 0);
      expect(find.text('Location is off'), findsOneWidget);

      await app.tapText('Turn on location');
      expect(location.reads, 1);
      expect(phone.values['ui.use_location'], 'true');
      expect(find.textContaining('139 km'), findsOneWidget);
    });

    testWidgets('a profile that cannot be loaded does not stop the search', (
      tester,
    ) async {
      profiles.loadError = ProfileFailure.unavailable;
      await open(tester, list: false);
      expect(find.text('Location is off'), findsNothing);
      expect(find.text('Top lawyers'), findsOneWidget);
    });
  });
}
