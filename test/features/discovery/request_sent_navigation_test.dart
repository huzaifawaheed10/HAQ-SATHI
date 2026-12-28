import 'package:flutter_test/flutter_test.dart';
import 'package:haqsathi/features/discovery/data/consultation_repository.dart';
import 'package:haqsathi/features/discovery/data/supabase_lawyer_directory_repository.dart';
import 'package:haqsathi/features/discovery/domain/lawyer_directory.dart';
import 'package:haqsathi/features/discovery/presentation/consultation_request_screen.dart';
import 'package:haqsathi/features/discovery/presentation/lawyer_portfolio_screen.dart';
import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../support/feature_test_harness.dart';
import '../../support/profile_fakes.dart';

/// Records submissions. Never reaches Supabase.
class FakeConsultation implements ConsultationRepository {
  final submitted = <(String, String, String, String)>[];

  @override
  SupabaseClient get client => throw UnimplementedError('not used by the fake');

  @override
  Future<String?> attempt(String owner, String lawyer) async => null;

  @override
  Future<bool> reconcile(String owner, String lawyer) async => false;

  @override
  Future<RequestOutcome> submit(
    String owner,
    String lawyer,
    String purpose,
    String description, {
    List<String> articles = const [],
    bool sharePhone = false,
  }) async {
    submitted.add((owner, lawyer, purpose, description));
    return RequestOutcome.sent;
  }
}

const _category = PracticeCategory(id: 1, nameEn: 'Family', nameUr: 'خاندانی');

/// Synthetic portfolio. Returns one fixed lawyer and never calls a backend.
class FakePortfolio implements LawyerPortfolioRepository {
  @override
  Future<LawyerPortfolio?> loadPortfolio(String userId, String lawyerId) async {
    return LawyerPortfolio(
      summary: DirectoryLawyer(
        id: lawyerId,
        name: 'Synthetic Advocate',
        city: 'Synthetic City',
        experienceYears: 5,
        feePaisa: 0,
        proBono: true,
        categories: const [_category],
        languages: const ['ur'],
      ),
    );
  }
}

void main() {
  late FakeCitizenSession auth;
  setUp(() => auth = FakeCitizenSession());
  tearDown(() => auth.events.close());

  testWidgets(
    'a successful send navigates to Request Sent with the purpose and lawyer name',
    (tester) async {
      final repo = FakeConsultation();
      await pumpFeature(
        tester,
        screen: const ConsultationRequestScreen(
          lawyerId: 'L1',
          lawyerName: 'Synthetic Advocate',
        ),
        overrides: [
          ...signedInOverrides(auth),
          consultationRepositoryProvider.overrideWithValue(repo),
        ],
      );

      await tester.tap(find.text('Legal issue'));
      await settle(tester);
      await tester.enterText(find.byType(TextField), 'Synthetic question');
      await settle(tester);
      // The heading row also reads "Send Request" (design frame S18), so tap
      // the button itself rather than the first matching text.
      final send = find.widgetWithText(FilledButton, 'Send Request');
      await tester.ensureVisible(send);
      await tester.pump();
      await tester.tap(send);
      await settle(tester);

      expect(repo.submitted, hasLength(1));
      expect(repo.submitted.single.$2, 'L1');
      expect(repo.submitted.single.$3, 'legal_issue');
      expect(
        find.text(
          'STUB /citizen/request-sent?purpose=legal_issue&lawyer=Synthetic+Advocate',
        ),
        findsOneWidget,
      );
    },
  );

  testWidgets(
    'the portfolio passes the display name as ?lawyer= on Send Request',
    (tester) async {
      await pumpFeature(
        tester,
        screen: const LawyerPortfolioScreen(lawyerId: 'L1'),
        overrides: [
          ...signedInOverrides(auth),
          lawyerPortfolioRepositoryProvider.overrideWithValue(FakePortfolio()),
        ],
      );

      await tapText(tester, 'Send Request');

      expect(
        find.text('STUB /citizen/lawyers/L1/request?lawyer=Synthetic+Advocate'),
        findsOneWidget,
      );
    },
  );
}
