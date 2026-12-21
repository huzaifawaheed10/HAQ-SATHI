import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:haqsathi/app/router/route_access.dart';
import 'package:haqsathi/features/account/domain/account_status.dart';
import 'package:haqsathi/features/lawyer_profile/data/lawyer_work_repository.dart';
import 'package:haqsathi/features/lawyer_profile/presentation/lawyer_work_screen.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../support/feature_test_harness.dart';
import '../../support/profile_fakes.dart';

class _Work implements LawyerWorkRepository {
  _Work(this.items);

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
    Locale locale = const Locale('en'),
  }) => pumpFeature(
    tester,
    screen: const LawyerWorkScreen(cases: false),
    locale: locale,
    overrides: [
      ...signedInOverrides(auth),
      lawyerWorkRepositoryProvider.overrideWithValue(_Work(items)),
    ],
  );

  testWidgets('zero requests shows the empty state and profile checklist', (
    tester,
  ) async {
    await start(tester, items: const []);

    expect(find.text('No requests yet'), findsOneWidget);
    expect(find.text('Complete my profile'), findsOneWidget);
    expect(find.text('Add your office location and hours'), findsOneWidget);
    expect(find.text('No requests in this list.'), findsNothing);
  });

  testWidgets('a checklist row opens the lawyer profile', (tester) async {
    await start(tester, items: const []);

    await tapText(tester, 'Add your office location and hours');
    await settle(tester);

    expect(find.text('STUB $lawyerProfilePath'), findsOneWidget);
  });

  testWidgets(
    'with requests, the empty state is hidden and filter text shows',
    (tester) async {
      await start(
        tester,
        items: const [
          LawyerWorkItem(
            id: 'r1',
            title: 'Synthetic request',
            status: 'declined',
          ),
        ],
      );

      expect(find.text('No requests yet'), findsNothing);
      expect(find.text('Complete my profile'), findsNothing);
      expect(find.text('No requests in this list.'), findsOneWidget);
    },
  );

  testWidgets('zero requests empty state is shown in Urdu', (tester) async {
    await start(tester, items: const [], locale: const Locale('ur'));

    expect(find.text('ابھی کوئی درخواست نہیں'), findsOneWidget);
    expect(find.text('میری پروفائل مکمل کریں'), findsOneWidget);
  });
}
