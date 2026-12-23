import 'package:flutter_test/flutter_test.dart';
import 'package:haqsathi/features/discovery/data/supabase_lawyer_directory_repository.dart';
import 'package:haqsathi/features/discovery/domain/lawyer_directory.dart';
import 'package:haqsathi/features/discovery/presentation/lawyer_directory_screen.dart';
import 'package:haqsathi/features/profile/data/supabase_citizen_profile_repository.dart';
import 'package:haqsathi/features/profile/domain/citizen_profile.dart';

import '../../support/feature_test_harness.dart';
import '../../support/profile_fakes.dart';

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

  Future<void> start(WidgetTester tester) => pumpFeature(
    tester,
    screen: const LawyerDirectoryScreen(),
    overrides: [
      ...signedInOverrides(auth),
      citizenProfileRepositoryProvider.overrideWithValue(profiles),
      lawyerDirectoryRepositoryProvider.overrideWithValue(directory),
    ],
  );

  testWidgets('shows the location card and the profile city in the header', (
    tester,
  ) async {
    await start(tester);

    expect(find.text('Location is off'), findsOneWidget);
    expect(find.text('City One'), findsOneWidget);
    expect(find.text('Continue with city'), findsOneWidget);
  });

  testWidgets('Continue with city filters the directory by the profile city', (
    tester,
  ) async {
    await start(tester);

    await tapText(tester, 'Continue with city');
    await settle(tester);

    expect(directory.searches.last.city, 'City One');
  });

  testWidgets('no profile city shows No city set and hides Continue', (
    tester,
  ) async {
    profiles.first = const CitizenProfile(displayName: 'Test Citizen');
    await start(tester);

    expect(find.text('No city set'), findsOneWidget);
    expect(find.text('Continue with city'), findsNothing);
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

    // With a city filter every lawyer is from that city.
    await tapText(tester, 'Continue with city');
    await settle(tester);
    expect(find.textContaining('appear first'), findsNothing);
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
