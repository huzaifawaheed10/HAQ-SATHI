import 'package:flutter_test/flutter_test.dart';
import 'package:haqsathi/app/widgets/entry_page.dart';
import 'package:haqsathi/app/widgets/feedback_states.dart';
import 'package:haqsathi/features/account/domain/account_status.dart';
import 'package:haqsathi/features/lawyer_profile/data/lawyer_work_repository.dart';
import 'package:haqsathi/features/lawyer_profile/data/supabase_lawyer_profile_repository.dart';
import 'package:haqsathi/features/lawyer_profile/domain/lawyer_profile.dart';
import 'package:haqsathi/features/lawyer_profile/presentation/lawyer_work_screen.dart';
import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../support/feature_test_harness.dart';
import '../../support/profile_fakes.dart';

class _Requests implements LawyerWorkRepository {
  _Requests(this.items);

  final List<LawyerWorkItem> items;

  @override
  SupabaseClient get client => throw UnimplementedError('Not used in tests');

  @override
  Future<void> decide(String owner, String requestId, bool accept) async {}

  @override
  Future<List<LawyerWorkItem>> load(
    String owner, {
    required bool cases,
  }) async => items;
}

/// A ready profile, so the Verified Advocate card is shown. Synthetic data.
class _Profile implements LawyerProfileRepository {
  @override
  Future<LawyerProfile> load(String owner) async => const LawyerProfile(
    displayName: 'Synthetic Lawyer',
    verifiedLicense: 'TEST-1',
    barCouncil: 'Synthetic Council',
    available: true,
    acceptsProBono: false,
    experienceYears: 3,
    consultationFeePaisa: 10000,
    city: 'Synthetic City',
    bio: null,
    officeAddress: null,
    officeHours: null,
    phone: '12345',
    emergencyPhone: '67890',
    hasOfficePin: false,
    languages: ['en'],
    courts: [],
    practiceAreaIds: [],
    practiceAreas: [],
    education: null,
    caseHighlights: null,
  );

  @override
  Future<void> updateProfile(
    String owner, {
    required String? city,
    required String? bio,
    required String? officeAddress,
    required String? officeHours,
    required int experienceYears,
    required int consultationFeePaisa,
    required bool available,
    required bool acceptsProBono,
    required String? education,
    required String? caseHighlights,
  }) async {}

  @override
  Future<void> updateContacts(
    String owner, {
    required String? phone,
    required String? emergencyPhone,
  }) async {}

  @override
  Future<void> updateRelationships(
    String owner, {
    required LawyerProfile original,
    required List<String> languages,
    required List<String> courts,
    required List<int> practiceAreaIds,
  }) async {}

  @override
  Future<void> setOfficePin(
    String owner, {
    required bool share,
    double? latitude,
    double? longitude,
  }) async {}
}

const _verifiedLawyer = AccountStatus(
  role: AccountRole.lawyer,
  isActive: true,
  lawyerStatus: LawyerApplicationStatus.verified,
  requiredConsentVersion: 'privacy-safety-v1',
  hasCurrentConsent: true,
);

void main() {
  late FakeCitizenSession auth;

  setUp(() {
    auth = FakeCitizenSession()..status = _verifiedLawyer;
  });
  tearDown(() => auth.events.close());

  Future<void> start(
    WidgetTester tester, {
    required List<LawyerWorkItem> items,
  }) => pumpFeature(
    tester,
    screen: const LawyerWorkScreen(cases: false),
    overrides: [
      ...signedInOverrides(auth),
      lawyerWorkRepositoryProvider.overrideWithValue(_Requests(items)),
      lawyerProfileRepositoryProvider.overrideWithValue(_Profile()),
    ],
  );

  Rect card(WidgetTester tester, String text) => tester.getRect(
    find.ancestor(of: find.text(text), matching: find.byType(EntryCard)),
  );

  testWidgets(
    'the Verified Advocate card and No requests yet are 12 px apart',
    (tester) async {
      await start(tester, items: const []);

      final identity = card(tester, 'Verified Advocate');
      final empty = tester.getRect(find.byType(HaqEmptyState));

      expect(empty.top - identity.bottom, moreOrLessEquals(12, epsilon: 0.01));
    },
  );

  testWidgets('request cards are 12 px apart', (tester) async {
    await start(
      tester,
      items: const [
        LawyerWorkItem(
          id: 'r1',
          title: 'emergency',
          status: 'sent',
          body: 'Synthetic situation one',
        ),
        LawyerWorkItem(
          id: 'r2',
          title: 'legal_issue',
          status: 'sent',
          body: 'Synthetic situation two',
        ),
      ],
    );

    final identity = card(tester, 'Verified Advocate');
    final filter = tester.getRect(
      find.byWidgetPredicate((widget) => widget is SegmentedButton),
    );
    final first = card(tester, 'Synthetic situation one');
    final second = card(tester, 'Synthetic situation two');

    expect(second.top - first.bottom, moreOrLessEquals(12, epsilon: 0.01));
    // The Verified Advocate card keeps the same gap above the filter.
    expect(filter.top - identity.bottom, moreOrLessEquals(12, epsilon: 0.01));
  });
}
