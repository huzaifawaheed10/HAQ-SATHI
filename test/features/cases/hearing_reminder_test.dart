import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:haqsathi/features/account/domain/account_status.dart';
import 'package:haqsathi/features/cases/data/case_progress_repository.dart';
import 'package:haqsathi/features/cases/data/phone_hearing_reminders.dart';
import 'package:haqsathi/features/cases/domain/case_progress.dart';
import 'package:haqsathi/features/cases/domain/hearing_reminder.dart';
import 'package:haqsathi/features/lawyer_profile/data/lawyer_work_repository.dart';
import 'package:haqsathi/features/lawyer_profile/presentation/lawyer_work_screen.dart';

import '../../support/fake_hearing_reminders.dart';
import '../../support/feature_test_harness.dart';
import '../../support/profile_fakes.dart';

class _Work implements LawyerWorkRepository {
  List<LawyerWorkItem> items = const [];

  @override
  Future<List<LawyerWorkItem>> load(
    String owner, {
    required bool cases,
  }) async => items;

  @override
  dynamic noSuchMethod(Invocation invocation) => throw UnimplementedError();
}

class _Progress implements CaseProgressRepository {
  _Progress(this.work);
  final _Work work;
  bool fails = false;
  final sent = <int?>[];

  @override
  Future<void> setReminder(String lawyerId, String caseId, int? minutes) async {
    sent.add(minutes);
    if (fails) throw const CaseActionFailure(CaseActionProblem.unconfirmed);
    work.items = [
      for (final item in work.items) _case(item.id, item.hearingAt!, minutes),
    ];
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => throw UnimplementedError();
}

const _verifiedLawyer = AccountStatus(
  role: AccountRole.lawyer,
  isActive: true,
  lawyerStatus: LawyerApplicationStatus.verified,
  requiredConsentVersion: 'privacy-safety-v1',
  hasCurrentConsent: true,
);

const _title = 'State vs Synthetic Khan';
const _client = 'Synthetic Client';

LawyerWorkItem _case(
  String id,
  DateTime hearing,
  int? minutes, {
  String stage = 'filed',
}) => LawyerWorkItem(
  id: id,
  title: _title,
  status: stage,
  clientName: _client,
  hearingAt: hearing,
  reminderMinutes: minutes,
);

void main() {
  test('the time of a reminder', () {
    final now = DateTime(2026, 12, 24, 12);
    DateTime? at(DateTime? hearing, int? minutes) =>
        reminderTime(hearingAt: hearing, minutesBefore: minutes, now: now);

    expect(at(DateTime(2026, 12, 26, 9), 1440), DateTime(2026, 12, 25, 9));
    expect(at(DateTime(2026, 12, 25, 9), 1440), isNull);
    expect(at(DateTime(2026, 12, 26, 9), null), isNull);
    expect(at(null, 1440), isNull);
  });

  group('on Cases', () {
    late FakeCitizenSession auth;
    late _Work work;
    late _Progress progress;
    late FakeHearingReminders phone;
    final soon = DateTime.now().add(const Duration(hours: 5));
    final later = DateTime.now().add(const Duration(days: 9));

    setUp(() {
      auth = FakeCitizenSession()..status = _verifiedLawyer;
      work = _Work();
      progress = _Progress(work);
      phone = FakeHearingReminders();
    });
    tearDown(() => auth.events.close());

    Future<void> start(WidgetTester tester) => pumpFeature(
      tester,
      screen: const LawyerWorkScreen(cases: true),
      overrides: [
        ...signedInOverrides(auth),
        lawyerWorkRepositoryProvider.overrideWithValue(work),
        caseProgressRepositoryProvider.overrideWithValue(progress),
        hearingRemindersProvider.overrideWithValue(phone),
      ],
    );

    testWidgets('the phone gets the reminders that are still to come, and no '
        'word about the case', (tester) async {
      work.items = [
        _case('a', later, 1440),
        _case('b', later, null),
        _case('c', soon, 1440),
        _case('d', later, 1440, stage: 'closed'),
      ];
      await start(tester);

      expect(phone.set, [
        (caseId: 'a', at: later.subtract(const Duration(days: 1))),
      ]);
      expect(phone.shown, isNot(contains(_title)));
      expect(phone.shown, isNot(contains(_client)));
      // Looking at the list is no reason to ask for anything.
      expect(phone.asked, 0);
    });

    testWidgets('it is switched on and off on the card', (tester) async {
      work.items = [_case('a', later, null)];
      await start(tester);
      expect(find.text('No reminder'), findsOneWidget);

      await tapText(tester, 'Remind me');
      expect(phone.asked, 1);
      expect(progress.sent, [1440]);
      expect(find.text('Reminder: 1 day before the hearing'), findsOneWidget);
      expect(phone.set, hasLength(1));

      await tapText(tester, 'Remove reminder');
      expect(phone.asked, 1);
      expect(progress.sent, [1440, null]);
      expect(find.text('No reminder'), findsOneWidget);
      expect(phone.set, isEmpty);
    });

    testWidgets('a change without an answer is not shown as done', (
      tester,
    ) async {
      progress.fails = true;
      work.items = [_case('a', later, null)];
      await start(tester);
      await tapText(tester, 'Remind me');

      expect(find.text('No reminder'), findsOneWidget);
      expect(
        find.text('The reminder was not changed. Please try again.'),
        findsOneWidget,
      );
    });

    testWidgets('a phone that shows no notifications says so', (tester) async {
      phone.isAllowed = false;
      work.items = [_case('a', later, 1440)];
      await start(tester);

      expect(
        find.textContaining('Notifications are off for HaqSathi'),
        findsOneWidget,
      );
    });

    testWidgets('less than a day before the hearing none is offered', (
      tester,
    ) async {
      work.items = [_case('a', soon, null)];
      await start(tester);

      expect(find.text('No reminder'), findsNothing);
      expect(find.text('Remind me'), findsNothing);
    });
  });

  test('Android gets the time and no exact alarm', () async {
    TestWidgetsFlutterBinding.ensureInitialized();
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    addTearDown(() => debugDefaultTargetPlatformOverride = null);
    AndroidFlutterLocalNotificationsPlugin.registerWith();
    const channel = MethodChannel('dexterous.com/flutter/local_notifications');
    final calls = <MethodCall>[];
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(channel, (call) async {
      calls.add(call);
      return call.method == 'initialize' ? true : null;
    });
    addTearDown(() => messenger.setMockMethodCallHandler(channel, null));

    final reminders = PhoneHearingReminders(FlutterLocalNotificationsPlugin());
    final at = DateTime.utc(2099, 1, 2, 5);
    const texts = (title: 'x', body: 'y', category: 'z');
    await Future.wait([
      reminders.replaceAll(const [], texts),
      reminders.replaceAll([(caseId: 'a', at: at)], texts),
    ]);

    expect(
      [for (final call in calls) call.method],
      ['initialize', 'cancelAll', 'cancelAll', 'zonedSchedule'],
    );
    final sent = calls.last.arguments as Map<Object?, Object?>;
    expect(sent['scheduledDateTime'], startsWith('2099-01-02T05:00:00'));
    expect(sent['timeZoneName'], 'Etc/UTC');
    expect(
      (sent['platformSpecifics']! as Map)['scheduleMode'],
      'inexactAllowWhileIdle',
    );
    expect((sent['platformSpecifics']! as Map)['channelName'], 'z');
  });
}
