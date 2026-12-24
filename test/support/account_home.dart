import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:haqsathi/app/haqsathi_app.dart';
import 'package:haqsathi/app/router/app_router.dart';
import 'package:haqsathi/features/discovery/data/supabase_lawyer_directory_repository.dart';
import 'package:haqsathi/features/discovery/domain/lawyer_directory.dart';
import 'package:haqsathi/features/profile/data/supabase_citizen_profile_repository.dart';
import 'package:haqsathi/features/profile/domain/citizen_profile.dart';

import 'profile_fakes.dart';

/// Ready accounts land on their work screen, not the holding page. Tests that
/// drive the Account buttons open the holding page through its route first.
Future<void> openAccountHome(WidgetTester tester) async {
  ProviderScope.containerOf(tester.element(find.byType(HaqSathiApp)))
      .read(appRouterProvider)
      .go('/account');
  await tester.pumpAndSettle();
}

/// Fakes for the landing screen a ready citizen opens first, so the app does
/// not reach Supabase while the test is still starting.
List<Override> landingOverrides({CitizenProfileRepository? profiles}) => [
  lawyerDirectoryRepositoryProvider.overrideWithValue(_EmptyDirectory()),
  citizenProfileRepositoryProvider.overrideWithValue(
    profiles ?? FakeProfiles(),
  ),
];

final class _EmptyDirectory implements LawyerDirectoryRepository {
  @override
  Future<DirectoryPage> search(
    String userId,
    DirectoryQuery query, {
    String? homeCity,
  }) async => const DirectoryPage(lawyers: [], categories: [], hasMore: false);
}
