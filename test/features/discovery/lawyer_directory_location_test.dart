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

  @override
  Future<DirectoryPage> search(String userId, DirectoryQuery query) async {
    searches.add(query);
    return const DirectoryPage(lawyers: [], categories: [], hasMore: false);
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
  });
}
