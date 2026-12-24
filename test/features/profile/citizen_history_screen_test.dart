import 'package:flutter_test/flutter_test.dart';
import 'package:haqsathi/app/widgets/entry_page.dart';
import 'package:haqsathi/features/phone_sharing/data/supabase_phone_sharing_repository.dart';
import 'package:haqsathi/features/profile/data/citizen_history_repository.dart';
import 'package:haqsathi/features/profile/presentation/citizen_history_screen.dart';
import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart' show SupabaseClient;

import '../../support/fake_phone_sharing.dart';
import '../../support/feature_test_harness.dart';
import '../../support/profile_fakes.dart';
import '../../support/reading_order.dart';

/// Synthetic history; never reaches Supabase.
final class _History implements CitizenHistoryRepository {
  _History(this.history);
  final CitizenHistory history;

  @override
  SupabaseClient get client => throw UnimplementedError();

  @override
  Future<CitizenHistory> load(String owner) async => history;
}

/// Fails while [fail] is set, and counts loads.
final class _FlakyHistory implements CitizenHistoryRepository {
  bool fail = true;
  int calls = 0;

  @override
  SupabaseClient get client => throw UnimplementedError();

  @override
  Future<CitizenHistory> load(String owner) async {
    calls++;
    if (fail) throw StateError('network');
    return _synthetic;
  }
}

// Far-future dates, so "upcoming" does not depend on when the test runs.
final _synthetic = CitizenHistory(
  [
    SavedQuestion(
      'Synthetic saved question',
      askedAt: DateTime.utc(2099, 1, 2, 9),
      articleNos: const ['10'],
    ),
  ],
  [
    SentRequest(
      'Synthetic accepted request',
      'accepted',
      id: 'r1',
      purpose: 'legal_issue',
      sentAt: DateTime.utc(2099, 1, 3, 9),
    ),
    const SentRequest(
      'Synthetic sent request',
      'sent',
      id: 'r2',
      purpose: 'emergency',
    ),
  ],
  [
    SharedCase(
      title: 'Synthetic case',
      court: 'Synthetic Court',
      stage: 'hearing',
      progressPercent: 20,
      hearingAt: DateTime.utc(2099, 1, 12, 10),
      updates: [
        CaseUpdate(
          'Synthetic newer update',
          postedAt: DateTime.utc(2099, 1, 5),
        ),
        CaseUpdate(
          'Synthetic older update',
          postedAt: DateTime.utc(2099, 1, 4),
        ),
      ],
    ),
  ],
);

/// Text a person wrote is shown inside a Unicode first-strong isolate, so it
/// keeps its own direction in a card of the other language.
String iso(String text) => '\u2068$text\u2069';

void main() {
  late FakeCitizenSession auth;
  setUp(() => auth = FakeCitizenSession());
  tearDown(() => auth.events.close());

  Future<void> open(
    WidgetTester tester,
    CitizenHistory history, {
    Locale locale = const Locale('en'),
    FakePhoneSharing? sharing,
  }) => pumpFeature(
    tester,
    screen: const CitizenHistoryScreen(),
    locale: locale,
    overrides: [
      ...signedInOverrides(auth),
      citizenHistoryRepositoryProvider.overrideWithValue(_History(history)),
      phoneSharingRepositoryProvider.overrideWithValue(
        sharing ?? FakePhoneSharing(connected: false),
      ),
    ],
  );

  testWidgets('only the accepted request offers phone sharing', (tester) async {
    final sharing = FakePhoneSharing(otherPhone: '+000000323');
    await open(tester, _synthetic, sharing: sharing);

    expect(sharing.asked, ['first/r1']);
    expect(find.textContaining('+000000323'), findsOneWidget);
    await tapText(tester, 'Share my phone number with this lawyer');
    expect(sharing.sent, [true]);
  });

  testWidgets('an accepted request is read in the order of the screen', (
    tester,
  ) async {
    await open(
      tester,
      _synthetic,
      sharing: FakePhoneSharing(otherPhone: '+000000323'),
    );

    expectReadInOrder(tester, [
      'Synthetic accepted request',
      'Phone numbers',
      "Lawyer's phone number:",
      '+000000323',
      'Share my phone number with this lawyer',
      'Only this lawyer can see it',
    ]);
  });

  testWidgets('a failed load shows the error, and Try again loads again', (
    tester,
  ) async {
    final repo = _FlakyHistory();
    await pumpFeature(
      tester,
      screen: const CitizenHistoryScreen(),
      overrides: [
        ...signedInOverrides(auth),
        citizenHistoryRepositoryProvider.overrideWithValue(repo),
      ],
    );

    expect(find.text('Unable to load history.'), findsOneWidget);
    final failedLoads = repo.calls;

    // The same label as the other screens' retry buttons.
    expect(find.text('Retry'), findsNothing);
    repo.fail = false;
    await tapText(tester, 'Try again');

    expect(repo.calls, failedLoads + 1);
    expect(find.text('Unable to load history.'), findsNothing);
    expect(find.text(iso('Synthetic case')), findsOneWidget);
  });

  testWidgets('shared case card shows stage, progress and the latest update', (
    tester,
  ) async {
    await open(tester, _synthetic);

    expect(find.text(iso('Synthetic case')), findsOneWidget);
    expect(find.text('Hearing · 20%'), findsOneWidget);
    expect(find.text(iso('Synthetic Court')), findsOneWidget);
    final bar = tester.widget<LinearProgressIndicator>(
      find.byType(LinearProgressIndicator),
    );
    expect(bar.value, 0.2);
    expect(
      find.text('Latest update: ${iso('“Synthetic newer update”')}'),
      findsOneWidget,
    );
    // Earlier updates are still listed, not dropped.
    expect(find.textContaining('Synthetic older update'), findsOneWidget);
  });

  testWidgets('request cards show status and purpose; missing data is marked', (
    tester,
  ) async {
    await open(tester, _synthetic);

    expect(find.text(iso('Synthetic accepted request')), findsOneWidget);
    expect(find.text('Accepted'), findsOneWidget);
    expect(find.text('Request · Legal issue · 03 Jan 2099'), findsOneWidget);
    expect(find.text('Sent'), findsOneWidget);
    expect(find.text('Request · Emergency'), findsOneWidget);
    // The lawyer's name on the case and both requests, plus contact actions
    // and phone sharing on the accepted request, have no data or backend yet.
    expect(find.text('Not connected yet'), findsNWidgets(5));
    expect(find.textContaining('Call, WhatsApp'), findsOneWidget);
    expect(find.text('Call Lawyer'), findsNothing);
  });

  testWidgets('saved question, upcoming dates and the help links', (
    tester,
  ) async {
    await open(tester, _synthetic);

    expect(find.text('Saved question'), findsOneWidget);
    expect(find.text('02 Jan 2099'), findsOneWidget);
    expect(find.text(iso('Synthetic saved question')), findsOneWidget);
    expect(find.text('Art. 10'), findsOneWidget);
    expect(find.text('Upcoming dates'), findsOneWidget);
    expect(find.text('Hearing · ${iso('Synthetic case')}'), findsOneWidget);
    expect(
      find.textContaining('does not store your documents'),
      findsOneWidget,
    );

    await tapText(tester, 'Find another lawyer in the Lawyers tab');
    expect(find.text('STUB /citizen/lawyers'), findsOneWidget);
  });

  testWidgets('Ask Rights link opens the Rights tab', (tester) async {
    await open(tester, const CitizenHistory([], [], []));

    expect(find.text('Nothing here yet.'), findsOneWidget);
    expect(find.text('Upcoming dates'), findsNothing);
    // The empty card keeps the same gap above the documents note as the
    // other cards (the phone check found them touching).
    final empty = tester.getRect(
      find.ancestor(
        of: find.text('Nothing here yet.'),
        matching: find.byType(EntryCard),
      ),
    );
    final note = tester.getRect(
      find
          .ancestor(
            of: find.textContaining('does not store your documents'),
            matching: find.byType(Container),
          )
          .first,
    );
    expect(note.top - empty.bottom, 10);
    await tapText(tester, 'Ask a new question in Ask Rights');
    expect(find.text('STUB /citizen/rights'), findsOneWidget);
  });

  testWidgets('Urdu history fits a narrow screen with large text', (
    tester,
  ) async {
    await open(tester, _synthetic, locale: const Locale('ur'));
    tester.view.physicalSize = const Size(320, 3200);
    tester.platformDispatcher.textScaleFactorTestValue = 1.5;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await settle(tester);

    expect(tester.takeException(), isNull);
    expect(find.text('سماعت · 20%'), findsOneWidget);
    expect(find.text('قبول شدہ'), findsOneWidget);
    expect(find.text('آرٹیکل 10'), findsOneWidget);
    expect(find.text('ابھی منسلک نہیں ہے'), findsNWidgets(5));
  });
}
