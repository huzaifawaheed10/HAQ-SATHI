import 'package:flutter/rendering.dart' show RenderParagraph;
import 'package:flutter_test/flutter_test.dart';
import 'package:haqsathi/app/widgets/entry_page.dart';
import 'package:haqsathi/features/account/domain/account_status.dart';
import 'package:haqsathi/features/lawyer_profile/data/lawyer_work_repository.dart';
import 'package:haqsathi/features/lawyer_profile/presentation/lawyer_work_screen.dart';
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

  testWidgets('the hearing date reads in one piece in both languages', (
    tester,
  ) async {
    final work = _Cases([
      LawyerWorkItem(
        id: 'c1',
        title: 'Synthetic case',
        status: 'filed',
        hearingAt: DateTime(2026, 12, 28, 10),
      ),
    ]);
    for (final (locale, label) in [('en', 'Hearing: '), ('ur', 'سماعت: ')]) {
      await pumpFeature(
        tester,
        screen: const LawyerWorkScreen(cases: true),
        locale: Locale(locale),
        overrides: [
          ...signedInOverrides(auth),
          lawyerWorkRepositoryProvider.overrideWithValue(work),
        ],
      );

      final line = tester.renderObject<RenderParagraph>(
        find.textContaining(label),
      );
      final text = line.text.toPlainText();
      double left(String part) {
        final start = text.indexOf(part);
        return line
            .getBoxesForSelection(
              TextSelection(
                baseOffset: start,
                extentOffset: start + part.length,
              ),
            )
            .single
            .left;
      }

      final drawn = [
        for (final part in ['28', 'Dec', '2026', '10:00', 'AM']) left(part),
      ];
      expect(drawn, [...drawn]..sort(), reason: 'left to right in $locale');
      await tester.pumpWidget(const SizedBox());
    }
  });

  testWidgets('case cards and the lines below them are 12 px apart', (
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
      find.ancestor(of: find.text(title), matching: find.byType(EntryCard)),
    );
    final first = card('Synthetic case one');
    final second = card('Synthetic case two');
    final hearings = tester.getRect(find.text('Upcoming hearings'));
    // Each card has its own notes; the last one is under Upcoming hearings.
    final hearingsNote = tester.getRect(find.text('Not connected yet').last);
    final shared = tester.getRect(
      find.text(
        'Shared-case changes are unavailable until withdrawal is supported.',
      ),
    );
    final newCase = tester.getRect(
      find.widgetWithText(FilledButton, '+ New Case'),
    );

    expect(second.top - first.bottom, moreOrLessEquals(12, epsilon: 0.01));
    expect(hearings.top - second.bottom, moreOrLessEquals(12, epsilon: 0.01));
    expect(
      shared.top - hearingsNote.bottom,
      moreOrLessEquals(12, epsilon: 0.01),
    );
    expect(newCase.top - shared.bottom, moreOrLessEquals(12, epsilon: 0.01));
  });
}
