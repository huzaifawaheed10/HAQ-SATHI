import 'package:flutter/widgets.dart' show Locale;
import 'package:flutter_test/flutter_test.dart';
import 'package:haqsathi/features/discovery/data/supabase_lawyer_directory_repository.dart';
import 'package:haqsathi/features/discovery/domain/lawyer_directory.dart';
import 'package:haqsathi/features/discovery/presentation/lawyer_directory_screen.dart';
import 'package:haqsathi/features/profile/data/supabase_citizen_profile_repository.dart';
import 'package:haqsathi/features/profile/domain/citizen_profile.dart';

import '../../support/choose_city.dart';
import '../../support/feature_test_harness.dart';
import '../../support/profile_fakes.dart';

const _saved =
    '\u2068Swabi\u2069 is saved in your profile. You can change it on My Profile.';

class _Directory implements LawyerDirectoryRepository {
  final searches = <DirectoryQuery>[];
  final homeCities = <String?>[];
  List<String?> lawyerCities = const [];

  @override
  Future<DirectoryPage> search(
    String userId,
    DirectoryQuery query, {
    String? homeCity,
  }) async {
    searches.add(query);
    homeCities.add(homeCity);
    return DirectoryPage(
      lawyers: [
        for (final city in lawyerCities)
          DirectoryLawyer(
            id: 'in $city',
            name: 'Lawyer in $city',
            city: city,
            experienceYears: 1,
            feePaisa: 0,
            proBono: false,
            categories: const [],
            languages: const [],
          ),
      ],
      categories: const [],
      hasMore: false,
    );
  }
}

void main() {
  late FakeCitizenSession auth;
  late FakeProfiles profiles;
  late _Directory directory;

  setUp(() {
    auth = FakeCitizenSession();
    profiles = FakeProfiles();
    directory = _Directory();
  });
  tearDown(() => auth.events.close());

  Future<void> start(WidgetTester tester, {String locale = 'en'}) =>
      pumpFeature(
        tester,
        locale: Locale(locale),
        screen: const LawyerDirectoryScreen(),
        overrides: [
          ...signedInOverrides(auth),
          citizenProfileRepositoryProvider.overrideWithValue(profiles),
          lawyerDirectoryRepositoryProvider.overrideWithValue(directory),
        ],
      );

  testWidgets('a saved city is in the header and is not asked for again', (
    tester,
  ) async {
    await start(tester);

    expect(find.text('City One'), findsOneWidget);
    expect(find.text('Choose your city'), findsNothing);
    expect(find.text('Location is off'), findsNothing);
  });

  testWidgets('choosing a city saves it in the profile, says so and puts its '
      'lawyers first', (tester) async {
    profiles.first = const CitizenProfile(displayName: 'Test Citizen');
    directory.lawyerCities = const ['Swabi', 'City Two'];
    await start(tester);
    expect(
      find.text('The city you choose will be saved in your profile.'),
      findsOneWidget,
    );

    await chooseCity(tester, 'Swabi');
    await settle(tester);

    expect(profiles.details, [
      (id: 'first', name: 'Test Citizen', city: 'Swabi'),
    ]);
    expect(profiles.contacts, isEmpty);
    expect(find.text(_saved), findsOneWidget);
    expect(find.text('Choose your city'), findsNothing);
    // The list is put in order, not filtered.
    expect(directory.homeCities, [null, 'Swabi']);
    expect(directory.searches.last.city, isEmpty);
    expect(
      find.text('Lawyers in \u2068Swabi\u2069 appear first.'),
      findsOneWidget,
    );
  });

  testWidgets('a typed city is saved with the button, not while it is typed', (
    tester,
  ) async {
    profiles.first = const CitizenProfile(displayName: 'Test Citizen');
    await start(tester);
    expect(find.text('Save city'), findsNothing);

    // It starts like a city of the list.
    await typeCity(tester, 'Mardan Khel');
    await settle(tester);
    expect(profiles.details, isEmpty);

    await tapText(tester, 'Save city');
    expect(profiles.details.single.city, 'Mardan Khel');
    expect(find.textContaining('is saved in your profile.'), findsOneWidget);
  });

  testWidgets('a city that could not be saved is kept and can be sent again', (
    tester,
  ) async {
    profiles
      ..first = const CitizenProfile(displayName: 'Test Citizen')
      ..detailsError = StateError('offline');
    await start(tester);

    await chooseCity(tester, 'Swabi');
    await settle(tester);
    expect(
      find.text(
        'We couldn’t confirm your profile changes. '
        'Check your connection and try again.',
      ),
      findsOneWidget,
    );
    expect(find.text('Swabi'), findsOneWidget);
    expect(find.text('No city set'), findsOneWidget);
    expect(directory.homeCities, [null]);

    profiles.detailsError = null;
    await tapText(tester, 'Save city');
    expect(find.text(_saved), findsOneWidget);
    expect(directory.homeCities, [null, 'Swabi']);
  });

  testWidgets('a refused city is not shown as saved', (tester) async {
    profiles
      ..first = const CitizenProfile(displayName: 'Test Citizen')
      ..detailsError = ProfileFailure.denied;
    await start(tester);

    await chooseCity(tester, 'Swabi');
    await settle(tester);
    expect(
      find.textContaining('We couldn’t confirm access to your profile.'),
      findsOneWidget,
    );
    expect(find.text(_saved), findsNothing);
  });

  testWidgets('the Urdu app stores the English name and says so in Urdu', (
    tester,
  ) async {
    profiles.first = const CitizenProfile(displayName: 'Test Citizen');
    await start(tester, locale: 'ur');
    expect(
      find.text(
        'آپ جو شہر منتخب کریں گے وہ آپ کے پروفائل میں محفوظ ہو جائے گا۔',
      ),
      findsOneWidget,
    );

    await chooseCity(tester, 'صوابی');
    await settle(tester);
    expect(profiles.details.single.city, 'Swabi');
    expect(
      find.text(
        '\u2068صوابی\u2069 آپ کے پروفائل میں محفوظ ہو گیا ہے۔ آپ اسے "میرا پروفائل" میں بدل سکتے ہیں۔',
      ),
      findsOneWidget,
    );
  });

  testWidgets('no profile city shows No city set and asks for one', (
    tester,
  ) async {
    profiles.first = const CitizenProfile(displayName: 'Test Citizen');
    await start(tester);

    expect(find.text('No city set'), findsOneWidget);
    expect(find.text('Choose your city'), findsOneWidget);
    expect(directory.homeCities, [null]);
    expect(find.textContaining('appear first'), findsNothing);
  });

  testWidgets('the search puts the profile city first and says so', (
    tester,
  ) async {
    directory.lawyerCities = const [' city one', 'City Two', null];
    await start(tester);

    // Once: the list waits for the city instead of changing its order later.
    expect(directory.homeCities, ['City One']);
    expect(directory.searches.single.city, isEmpty);
    expect(
      find.text('Lawyers in \u2068City One\u2069 appear first.'),
      findsOneWidget,
    );
  });

  testWidgets('it does not say so when nobody is from that city', (
    tester,
  ) async {
    directory.lawyerCities = const ['City Two', null];
    await start(tester);

    expect(find.text('Lawyer in City Two'), findsOneWidget);
    expect(find.textContaining('appear first'), findsNothing);
  });

  testWidgets('a profile that cannot be loaded does not stop the search', (
    tester,
  ) async {
    profiles.loadError = ProfileFailure.unavailable;
    await start(tester);

    expect(directory.homeCities, [null]);
    expect(find.textContaining('appear first'), findsNothing);
  });
}
