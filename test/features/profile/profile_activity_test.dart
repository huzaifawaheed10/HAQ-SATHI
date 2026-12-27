import 'package:flutter_test/flutter_test.dart';
import 'package:haqsathi/app/router/route_access.dart';
import 'package:haqsathi/features/profile/data/citizen_history_repository.dart';
import 'package:haqsathi/features/profile/data/supabase_citizen_profile_repository.dart';
import 'package:haqsathi/features/profile/presentation/citizen_profile_screen.dart';
import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../support/feature_test_harness.dart';
import '../../support/profile_fakes.dart';

final class _History implements CitizenHistoryRepository {
  Object? error;
  CitizenHistory history = const CitizenHistory([], []);

  @override
  SupabaseClient get client => throw UnimplementedError();

  @override
  Future<CitizenHistory> load(String owner) async {
    if (error case final failure?) throw failure;
    return history;
  }
}

SharedCase _case({bool withdrawn = false}) => SharedCase(
  title: 'Synthetic case',
  court: 'Synthetic court',
  stage: 'filed',
  progressPercent: 0,
  withdrawn: withdrawn,
);

const _request = SentRequest('Synthetic words', 'sent', id: 'r1');

void main() {
  late FakeCitizenSession auth;
  late _History history;
  setUp(() {
    auth = FakeCitizenSession();
    history = _History();
  });
  tearDown(() => auth.events.close());

  Future<void> open(WidgetTester tester, {String language = 'en'}) =>
      pumpFeature(
        tester,
        locale: Locale(language),
        screen: const CitizenProfileScreen(),
        overrides: [
          ...signedInOverrides(auth),
          citizenProfileRepositoryProvider.overrideWithValue(FakeProfiles()),
          citizenHistoryRepositoryProvider.overrideWithValue(history),
        ],
      );

  testWidgets('the profile counts requests and the cases still shared, and '
      'opens History', (tester) async {
    history.history = CitizenHistory(
      const [_request, _request],
      [_case(), _case(withdrawn: true)],
    );
    await open(tester);

    expect(find.text('Requests: 2 · Shared cases: 1'), findsOneWidget);
    await tapText(tester, 'Your activity');
    expect(find.text('STUB $citizenHistoryPath'), findsOneWidget);
  });

  testWidgets('the counts are in Urdu in the Urdu app', (tester) async {
    await open(tester, language: 'ur');

    expect(find.text('آپ کی سرگرمی'), findsOneWidget);
    expect(find.text('درخواستیں: 0 · شیئر کیے گئے کیس: 0'), findsOneWidget);
  });

  testWidgets('counts that cannot be loaded say so', (tester) async {
    history.error = StateError('Synthetic');
    await open(tester);

    expect(find.text('Could not load'), findsOneWidget);
  });
}
