import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:haqsathi/app/widgets/entry_page.dart';
import 'package:haqsathi/features/discovery/data/consultation_repository.dart';
import 'package:haqsathi/features/discovery/data/supabase_lawyer_directory_repository.dart';
import 'package:haqsathi/features/discovery/domain/lawyer_directory.dart';
import 'package:haqsathi/features/discovery/presentation/consultation_request_screen.dart';
import 'package:haqsathi/features/discovery/presentation/lawyer_identity_card.dart';
import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../support/feature_test_harness.dart';
import '../../support/profile_fakes.dart';

/// Never reaches Supabase. These tests only open the form; nothing is sent.
class _NoConsultation implements ConsultationRepository {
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
    String description, [
    List<String> articles = const [],
  ]) => throw UnimplementedError('these tests do not send a request');
}

/// Synthetic portfolio; [load] decides whether it loads, waits or fails.
class _Portfolio implements LawyerPortfolioRepository {
  _Portfolio(this.load);
  final Future<LawyerPortfolio?> Function() load;

  @override
  Future<LawyerPortfolio?> loadPortfolio(String userId, String lawyerId) =>
      load();
}

Future<LawyerPortfolio?> _synthetic() async => LawyerPortfolio(
  summary: DirectoryLawyer(
    id: 'L1',
    name: 'Synthetic Advocate',
    city: 'Synthetic City',
    experienceYears: 5,
    feePaisa: 0,
    proBono: true,
    categories: const [
      PracticeCategory(id: 1, nameEn: 'Family', nameUr: 'خاندانی'),
    ],
    languages: const ['ur'],
  ),
  courts: const [],
);

void main() {
  late FakeCitizenSession auth;
  setUp(() => auth = FakeCitizenSession());
  tearDown(() => auth.events.close());

  Future<void> openRequest(
    WidgetTester tester, {
    String? lawyerName,
    Future<LawyerPortfolio?> Function() load = _synthetic,
    Locale locale = const Locale('en'),
  }) => pumpFeature(
    tester,
    screen: ConsultationRequestScreen(lawyerId: 'L1', lawyerName: lawyerName),
    locale: locale,
    overrides: [
      ...signedInOverrides(auth),
      consultationRepositoryProvider.overrideWithValue(_NoConsultation()),
      lawyerPortfolioRepositoryProvider.overrideWithValue(_Portfolio(load)),
    ],
  );

  testWidgets(
    'Send Request shows the lawyer, the next steps and no phone-share switch',
    (tester) async {
      await openRequest(tester);

      expect(find.text('Synthetic Advocate'), findsOneWidget);
      expect(find.text('Family · Accepts free cases'), findsOneWidget);
      expect(find.text('What happens next'), findsOneWidget);
      expect(find.text('The lawyer receives your request.'), findsOneWidget);
      // A number can be shared only after acceptance, so not here.
      expect(
        find.text(
          'The lawyer will see your name and city, not your phone number.',
        ),
        findsOneWidget,
      );
      expect(
        find.text(
          'It stays hidden unless you choose to share it after the lawyer accepts.',
        ),
        findsOneWidget,
      );
      expect(
        find.text(
          'Share documents directly with your lawyer, outside the app.',
        ),
        findsOneWidget,
      );
      expect(find.text('Not connected yet'), findsNothing);
      expect(find.byType(Switch), findsNothing);
    },
  );

  testWidgets('Send Request shows the next steps in Urdu', (tester) async {
    await openRequest(tester, locale: const Locale('ur'));

    expect(find.text('آگے کیا ہوگا'), findsOneWidget);
    expect(
      find.text('دستاویزات ایپ سے باہر براہِ راست اپنے وکیل کو دیں۔'),
      findsOneWidget,
    );
    expect(find.text('ابھی منسلک نہیں ہے'), findsNothing);
    expect(find.text('خاندانی · مفت مقدمات قبول کرتے ہیں'), findsOneWidget);
  });

  testWidgets('the card shows the passed name while the portfolio loads', (
    tester,
  ) async {
    final never = Completer<LawyerPortfolio?>();
    await openRequest(
      tester,
      lawyerName: 'Synthetic Advocate',
      load: () => never.future,
    );

    expect(find.text('Synthetic Advocate'), findsOneWidget);
    expect(find.text('Name not provided'), findsNothing);
  });

  testWidgets('the card is left out when the portfolio cannot be read', (
    tester,
  ) async {
    await openRequest(
      tester,
      load: () async => throw StateError('synthetic failure'),
    );

    expect(
      find.descendant(
        of: find.byType(LawyerIdentityCard),
        matching: find.byType(EntryCard),
      ),
      findsNothing,
    );
    expect(find.text('Name not provided'), findsNothing);
    // The request form itself still works.
    expect(find.widgetWithText(FilledButton, 'Send Request'), findsOneWidget);
  });
}
