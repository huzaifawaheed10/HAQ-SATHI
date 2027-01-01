import 'package:flutter_test/flutter_test.dart';
import 'package:haqsathi/app/widgets/haq_parts.dart';
import 'package:haqsathi/core/text/bidi_isolate.dart';
import 'package:haqsathi/features/account/domain/account_status.dart';
import 'package:haqsathi/features/cases/domain/case_progress.dart';
import 'package:haqsathi/features/lawyer_profile/data/lawyer_work_repository.dart';
import 'package:haqsathi/features/lawyer_profile/presentation/lawyer_work_screen.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../support/feature_test_harness.dart';
import '../../support/profile_fakes.dart';

class _Cases implements LawyerWorkRepository {
  _Cases(this.items);

  final List<LawyerWorkItem> items;
  Object? error;

  @override
  SupabaseClient get client => throw UnimplementedError('Not used in tests');

  @override
  Future<void> decide(String owner, String requestId, bool accept) async {}

  @override
  Future<List<LawyerWorkItem>> load(String owner, {required bool cases}) async {
    if (error case final failure?) throw failure;
    return items;
  }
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

  testWidgets('a list that cannot load offers Try again, which loads it', (
    tester,
  ) async {
    final work = _Cases(const [])..error = StateError('network');
    await pumpFeature(
      tester,
      screen: const LawyerWorkScreen(cases: true),
      overrides: [
        ...signedInOverrides(auth),
        lawyerWorkRepositoryProvider.overrideWithValue(work),
      ],
    );

    expect(find.text('Unable to load. Please try again.'), findsOneWidget);
    expect(find.text('Retry'), findsNothing);

    work.error = null;
    await tapText(tester, 'Try again');

    expect(find.text('Unable to load. Please try again.'), findsNothing);
    expect(find.text('No cases yet.'), findsOneWidget);
  });

  testWidgets(
    '"No hearing planned" stands there only when the cases are known',
    (tester) async {
      final work = _Cases(const [])..error = StateError('network');
      await pumpFeature(
        tester,
        screen: const LawyerWorkScreen(cases: true),
        overrides: [
          ...signedInOverrides(auth),
          lawyerWorkRepositoryProvider.overrideWithValue(work),
        ],
      );
      expect(find.text('Unable to load. Please try again.'), findsOneWidget);
      expect(find.text('No hearing planned'), findsNothing);

      work.error = null;
      await tapText(tester, 'Try again');
      expect(find.text('No hearing planned'), findsOneWidget);
    },
  );

  testWidgets('the hearing reads in one piece in both languages', (
    tester,
  ) async {
    final year = DateTime.now().year + 1;
    final work = _Cases([
      LawyerWorkItem(
        id: 'c1',
        title: 'Synthetic case',
        status: 'filed',
        hearingAt: DateTime(year, 12, 28, 10),
      ),
    ]);
    for (final locale in ['en', 'ur']) {
      await pumpFeature(
        tester,
        screen: const LawyerWorkScreen(cases: true),
        locale: Locale(locale),
        overrides: [
          ...signedInOverrides(auth),
          lawyerWorkRepositoryProvider.overrideWithValue(work),
        ],
      );

      // The large line at the top of the page, and the list of the hearings.
      final head = find.textContaining('$year').first;
      final row = find
          .descendant(
            of: find.byType(HaqFact),
            matching: find.textContaining('$year'),
          )
          .first;
      for (final (line, parts) in [
        (head, ['28', 'Dec', '$year']),
        (head, ['10:00', 'AM']),
        (row, ['28', 'Dec', '$year']),
      ]) {
        final drawn = [for (final part in parts) drawnLeft(tester, line, part)];
        expect(drawn, [...drawn]..sort(), reason: 'left to right in $locale');
      }
      await tester.pumpWidget(const SizedBox());
    }
  });

  testWidgets('a thin line stands between the cases and the parts below them', (
    tester,
  ) async {
    await pumpFeature(
      tester,
      screen: const LawyerWorkScreen(cases: true),
      overrides: [
        ...signedInOverrides(auth),
        lawyerWorkRepositoryProvider.overrideWithValue(
          _Cases(const [
            LawyerWorkItem(
              id: 'c1',
              title: 'Synthetic case one',
              status: 'filed',
            ),
            LawyerWorkItem(
              id: 'c2',
              title: 'Synthetic case two',
              status: 'hearing',
            ),
          ]),
        ),
      ],
    );

    Rect card(String title) => tester.getRect(
      find
          .ancestor(of: find.text(title), matching: find.byType(HaqSection))
          .first,
    );
    final first = card(isolated('Synthetic case one'));
    final second = card(isolated('Synthetic case two'));
    final hearings = card('Upcoming hearings');
    final update = card('Quick Case Update');

    // 13 dp above and below each of them.
    for (final (above, below) in [
      (first, second),
      (second, update),
      (update, hearings),
    ]) {
      expect(below.top - above.bottom, moreOrLessEquals(27, epsilon: 0.01));
    }
    expect(find.byType(HaqLine), findsNWidgets(3));
  });

  group('upcoming hearings', () {
    final now = DateTime.now();
    LawyerWorkItem hearing(
      String title,
      Duration fromNow, {
      String stage = 'hearing',
      bool shared = false,
    }) => LawyerWorkItem(
      id: title,
      title: title,
      status: stage,
      sharing: shared ? CaseSharing.shared : CaseSharing.private,
      hearingAt: now.add(fromNow),
    );

    Future<void> start(WidgetTester tester, List<LawyerWorkItem> items) =>
        pumpFeature(
          tester,
          screen: const LawyerWorkScreen(cases: true),
          overrides: [
            ...signedInOverrides(auth),
            lawyerWorkRepositoryProvider.overrideWithValue(_Cases(items)),
          ],
        );

    /// The texts of the hearings card, from top to bottom.
    List<String?> shown(WidgetTester tester) => [
      for (final text in tester.widgetList<Text>(
        find.descendant(
          of: find.ancestor(
            of: find.text('Upcoming hearings'),
            matching: find.byType(HaqSection),
          ),
          matching: find.byType(Text),
        ),
      ))
        text.data,
    ];

    testWidgets('lists what is still to come, the soonest first', (
      tester,
    ) async {
      final later = hearing('Later', const Duration(days: 40));
      final sooner = hearing('Sooner', const Duration(hours: 2), shared: true);
      await start(tester, [
        later,
        hearing('Past', const Duration(minutes: -1)),
        hearing('Ended', const Duration(days: 1), stage: 'closed'),
        const LawyerWorkItem(id: 'n', title: 'No date', status: 'filed'),
        sooner,
      ]);

      expect(shown(tester), [
        'Upcoming hearings',
        for (final item in [sooner, later]) ...[
          DateFormat('d MMM\u00A0· HH:mm').format(item.hearingAt!),
          isolated(item.title),
        ],
      ]);
    });

    testWidgets('says so when there are none', (tester) async {
      await start(tester, [hearing('Past', const Duration(days: -1))]);

      expect(shown(tester), ['Upcoming hearings', 'No upcoming hearings.']);
    });
  });
}
