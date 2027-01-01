import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:haqsathi/features/cases/data/phone_hearing_reminders.dart';
import 'package:haqsathi/features/lawyer_profile/data/lawyer_work_repository.dart';
import 'package:haqsathi/features/lawyer_profile/data/supabase_lawyer_profile_repository.dart';
import 'package:haqsathi/features/lawyer_profile/presentation/lawyer_work_screen.dart';
import 'package:haqsathi/features/lawyer_profile/presentation/next_hearings.dart';
import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../support/design_frames.dart' show verifiedLawyer;
import '../../support/fake_hearing_reminders.dart';
import '../../support/feature_test_harness.dart';
import '../../support/profile_fakes.dart';
import '../../support/silent_server.dart';

class _Work implements LawyerWorkRepository {
  List<LawyerWorkItem> cases = const [];
  Object? caseError;

  /// Holds the cases back, as a slow network would.
  Completer<void>? hold;
  int caseReads = 0;

  @override
  SupabaseClient get client => throw UnimplementedError('Not used in tests');

  @override
  Future<void> decide(String owner, String requestId, bool accept) async {}

  @override
  Future<List<LawyerWorkItem>> load(String owner, {required bool cases}) async {
    if (!cases) return const [];
    caseReads++;
    await hold?.future;
    if (caseError case final failure?) throw failure;
    return this.cases;
  }
}

LawyerWorkItem _case(
  String title,
  Duration untilHearing, {
  String stage = 'hearing',
  int? reminder,
}) => LawyerWorkItem(
  id: title,
  title: title,
  status: stage,
  court: 'District Court Peshawar',
  hearingAt: DateTime.now().add(untilHearing),
  reminderMinutes: reminder,
);

void main() {
  late FakeCitizenSession auth;
  late _Work work;
  late FakeHearingReminders phone;

  setUp(() {
    auth = FakeCitizenSession()..status = verifiedLawyer;
    work = _Work();
    phone = FakeHearingReminders();
  });
  tearDown(() => auth.events.close());

  Future<void> start(WidgetTester tester, {String locale = 'en'}) =>
      pumpFeature(
        tester,
        screen: const LawyerWorkScreen(cases: false),
        locale: Locale(locale),
        overrides: [
          ...signedInOverrides(auth),
          lawyerWorkRepositoryProvider.overrideWithValue(work),
          // The card above the list is not needed here.
          lawyerProfileRepositoryProvider.overrideWithValue(
            SilentLawyerProfiles()..error = StateError('not used'),
          ),
          hearingRemindersProvider.overrideWithValue(phone),
        ],
      );

  test('the time left is told in full hours, and in minutes at the end', () {
    final now = DateTime(2026, 12, 25, 9);
    String? left(Duration until, {bool ur = false}) =>
        timeToHearing(now.add(until), now, ur: ur);

    expect(left(const Duration(hours: 2, minutes: 40)), '2 hours');
    expect(left(const Duration(hours: 1)), '1 hour');
    expect(left(const Duration(minutes: 59, seconds: 59)), '59 minutes');
    expect(left(const Duration(seconds: 61)), '1 minute');
    expect(left(const Duration(seconds: 5)), '1 minute');
    expect(left(const Duration(hours: 24)), '24 hours');
    expect(left(const Duration(hours: 24, seconds: 1)), isNull);
    expect(left(Duration.zero), isNull);
    expect(left(const Duration(minutes: -5)), isNull);

    expect(left(const Duration(hours: 5), ur: true), '5 گھنٹے');
    expect(left(const Duration(minutes: 1), ur: true), '1 منٹ');
  });

  testWidgets('Requests names the hearings of the next day, soonest first', (
    tester,
  ) async {
    work.cases = [
      _case('In 20 hours', const Duration(hours: 20, minutes: 30)),
      _case('In 2 days', const Duration(days: 2)),
      _case('State vs Khan', const Duration(hours: 2, minutes: 30)),
      _case('Over', const Duration(hours: -1)),
      _case('Closed', const Duration(hours: 3), stage: 'closed'),
      const LawyerWorkItem(id: 'c', title: 'No hearing', status: 'filed'),
    ];
    await start(tester);

    final first = find.text('Reminder: Hearing in 2 hours');
    final second = find.text('Reminder: Hearing in 20 hours');
    expect(find.textContaining('Reminder: Hearing'), findsNWidgets(2));
    expect(
      find.text('State vs Khan\u00A0· District Court Peshawar'),
      findsOneWidget,
    );
    expect(
      find.text('In 20 hours\u00A0· District Court Peshawar'),
      findsOneWidget,
    );
    double top(Finder text) => tester.getTopLeft(text).dy;
    expect(top(first), lessThan(top(second)));
    expect(top(second), lessThan(top(find.text('No requests yet'))));
  });

  testWidgets('the line is in Urdu in the Urdu app', (tester) async {
    work.cases = [_case('State vs Khan', const Duration(minutes: 40))];
    await start(tester, locale: 'ur');

    expect(find.text('یاد دہانی: 39 منٹ میں سماعت'), findsOneWidget);
    expect(
      find.text(
        '\u2068State vs Khan\u2069\u00A0· \u2068District Court Peshawar\u2069',
      ),
      findsOneWidget,
    );
  });

  testWidgets('it goes away when the hearing has begun', (tester) async {
    work.cases = [_case('State vs Khan', const Duration(seconds: 1))];
    await start(tester);
    expect(find.text('Reminder: Hearing in 1 minute'), findsOneWidget);

    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 1100)),
    );
    await tester.pump(const Duration(minutes: 1));
    expect(find.textContaining('Reminder: Hearing'), findsNothing);
  });

  testWidgets('the list waits for it, so the line never pushes the list down', (
    tester,
  ) async {
    work
      ..hold = Completer<void>()
      ..cases = [_case('State vs Khan', const Duration(hours: 5))];
    await start(tester);
    expect(find.text('No requests yet'), findsNothing);
    expect(find.byType(LinearProgressIndicator), findsOneWidget);

    work.hold!.complete();
    await settle(tester);
    expect(find.text('No requests yet'), findsOneWidget);
    expect(find.textContaining('Reminder: Hearing'), findsOneWidget);
  });

  for (final (locale, message, again) in const [
    ('en', 'Your next hearings could not be loaded.', 'Try again'),
    ('ur', 'آپ کی آنے والی سماعتیں لوڈ نہیں ہو سکیں۔', 'دوبارہ کوشش کریں'),
  ]) {
    testWidgets('hearings that cannot be loaded are not left out silently '
        '($locale)', (tester) async {
      work.caseError = StateError('offline');
      await start(tester, locale: locale);
      expect(find.text(message), findsOneWidget);

      work
        ..caseError = null
        ..cases = [_case('State vs Khan', const Duration(hours: 5))];
      await tapText(tester, again);
      expect(work.caseReads, 2);
      expect(find.text(message), findsNothing);
      expect(find.textContaining('State vs Khan'), findsOneWidget);
    });
  }

  testWidgets('Requests sets the reminders of the phone too', (tester) async {
    work.cases = [
      _case('State vs Khan', const Duration(days: 3), reminder: 1440),
    ];
    await start(tester);
    expect(phone.set?.single.caseId, 'State vs Khan');
  });
}
