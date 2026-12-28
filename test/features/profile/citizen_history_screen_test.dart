import 'package:flutter_test/flutter_test.dart';
import 'package:haqsathi/app/connectivity/connectivity_status.dart';
import 'package:haqsathi/core/platform/share_file.dart';
import 'package:haqsathi/core/text/bidi_isolate.dart';
import 'package:haqsathi/features/discovery/data/request_follow_up_repository.dart';
import 'package:haqsathi/features/notices/data/supabase_notices_repository.dart';
import 'package:haqsathi/features/notices/domain/notice.dart';
import 'package:haqsathi/features/phone_sharing/data/supabase_phone_sharing_repository.dart';
import 'package:haqsathi/features/profile/data/citizen_history_repository.dart';
import 'package:haqsathi/features/profile/data/supabase_citizen_profile_repository.dart';
import 'package:haqsathi/features/profile/domain/citizen_profile.dart';
import 'package:haqsathi/features/profile/presentation/citizen_history_screen.dart';
import 'package:haqsathi/features/rights/data/question_repository.dart';
import 'package:haqsathi/features/rights/domain/asked_question.dart';
import 'package:material_ui/material_ui.dart';

import '../../support/app_actions.dart' show tapLink;
import '../../support/fake_history.dart';
import '../../support/fake_notices.dart';
import '../../support/fake_phone_sharing.dart';
import '../../support/fake_questions.dart';
import '../../support/feature_test_harness.dart';
import '../../support/profile_fakes.dart';

// Far-future dates, so "upcoming" does not depend on when the test runs.
final _accepted = SentRequest(
  'Synthetic accepted request',
  'accepted',
  id: 'r1',
  lawyerId: 'l1',
  lawyerName: 'Synthetic Lawyer',
  wasAccepted: true,
  purpose: 'legal_issue',
  sentAt: DateTime.utc(2099, 1, 3, 9),
);
const _waiting = SentRequest(
  'Synthetic sent request',
  'sent',
  id: 'r2',
  lawyerId: 'l2',
  lawyerName: '',
  purpose: 'consultation',
);
final _case = SharedCase(
  id: 'k1',
  title: 'Synthetic case',
  court: 'Synthetic Court',
  stage: 'hearing',
  progressPercent: 20,
  hearingAt: DateTime.utc(2099, 1, 12, 10),
  updates: [
    CaseUpdate('Synthetic newer update', postedAt: DateTime.utc(2099, 1, 5)),
    CaseUpdate('Synthetic older update', postedAt: DateTime.utc(2099, 1, 4)),
  ],
);

AskedQuestion _question(int number, {bool waits = false}) => AskedQuestion(
  id: 'q$number',
  text: 'Synthetic question $number',
  articles: const ['10', '14'],
  askedAt: DateTime(2099, 1, number),
  waits: waits,
);

/// Text a person wrote is shown inside a Unicode first-strong isolate, so it
/// keeps its own direction in a card of the other language.
String iso(String text) => '\u2068$text\u2069';

void main() {
  late FakeCitizenSession auth;
  late FakeHistory history;
  late FakeFollowUp followUp;
  late FakePhoneSharing phone;
  late FakeQuestions questions;
  late FakeShareSheet sheet;
  late FakeNotices notices;
  late FakeProfiles profiles;
  setUp(() {
    auth = FakeCitizenSession();
    history = FakeHistory([_accepted, _waiting], [_case]);
    followUp = FakeFollowUp();
    phone = FakePhoneSharing(otherPhone: '0300 0000323');
    questions = FakeQuestions();
    sheet = FakeShareSheet();
    notices = FakeNotices();
    profiles = FakeProfiles();
  });
  tearDown(() => auth.events.close());

  Future<void> open(
    WidgetTester tester, {
    Locale locale = const Locale('en'),
    Stream<bool>? online,
  }) => pumpFeature(
    tester,
    screen: const CitizenHistoryScreen(),
    locale: locale,
    overrides: [
      ...signedInOverrides(auth),
      citizenHistoryRepositoryProvider.overrideWithValue(history),
      requestFollowUpRepositoryProvider.overrideWithValue(followUp),
      phoneSharingRepositoryProvider.overrideWithValue(phone),
      questionRepositoryProvider.overrideWithValue(questions),
      shareSheetProvider.overrideWithValue(sheet),
      noticesRepositoryProvider.overrideWithValue(notices),
      citizenProfileRepositoryProvider.overrideWithValue(profiles),
      onlineStatusProvider.overrideWith((_) => online ?? Stream.value(true)),
    ],
  );

  final lawyer = iso('Synthetic Lawyer');

  group('a shared case', () {
    testWidgets('shows its stage, progress and latest update', (tester) async {
      await open(tester);

      expect(find.text(iso('Synthetic case')), findsOneWidget);
      expect(find.text('Hearing · 20%'), findsOneWidget);
      // The lawyer of the case cannot be found in the list any more.
      expect(
        find.text('Lawyer not listed now · ${iso('Synthetic Court')}'),
        findsOneWidget,
      );
      expect(
        tester
            .widget<LinearProgressIndicator>(
              find.byType(LinearProgressIndicator),
            )
            .value,
        0.2,
      );
      expect(
        find.text('Latest update: ${iso('“Synthetic newer update”')}'),
        findsOneWidget,
      );
    });

    testWidgets('opens all its updates with their dates', (tester) async {
      await open(tester);
      expect(find.textContaining('Synthetic older update'), findsNothing);

      await chooseFromMenu(tester, 'All updates', on: iso('Synthetic case'));
      expect(find.text(iso('Synthetic older update')), findsOneWidget);
      expect(find.textContaining('04 Jan 2099'), findsOneWidget);
    });

    testWidgets('that is no longer shared says so', (tester) async {
      history.cases = const [
        SharedCase(
          title: 'Synthetic case',
          court: 'Synthetic Court',
          stage: 'filed',
          progressPercent: 0,
          withdrawn: true,
        ),
      ];
      await open(tester);
      expect(
        find.textContaining('The lawyer stopped sharing this case.'),
        findsOneWidget,
      );
    });
  });

  group('an accepted request', () {
    testWidgets('has the buttons of the design and nothing else', (
      tester,
    ) async {
      await open(tester);

      expect(find.text(lawyer), findsOneWidget);
      expect(find.text('Accepted'), findsOneWidget);
      expect(find.text('Call Lawyer'), findsOneWidget);
      expect(find.text('WhatsApp'), findsOneWidget);
      // What was asked is behind the three dots.
      expect(find.textContaining('Synthetic accepted request'), findsNothing);
      await chooseFromMenu(tester, 'My request', on: lawyer);
      expect(find.text('Legal issue · 03 Jan 2099'), findsOneWidget);
      expect(find.text(iso('Synthetic accepted request')), findsOneWidget);
    });

    testWidgets('sends a file with another app of the phone', (tester) async {
      await open(tester);
      const button = 'Share PDF / FIR via Phone Share Sheet';
      await tapText(tester, button);
      expect(sheet.titles, hasLength(1));
      expect(find.text('The file could not be shared.'), findsNothing);

      sheet.unavailable = true;
      await tapText(tester, button);
      expect(find.text('The file could not be shared.'), findsOneWidget);
    });

    testWidgets('shares the own number from its menu', (tester) async {
      await open(tester);
      expect(phone.asked, ['first/r1']);
      await chooseFromMenu(tester, 'Share my phone number', on: lawyer);
      await tester.tap(find.text('Share'));
      await waitForMotion(tester);
      expect(phone.sent, [true]);
    });
  });

  group('rating the lawyer', () {
    Finder send() => find.widgetWithText(FilledButton, 'Send rating');

    testWidgets('takes one to five stars, once', (tester) async {
      await open(tester);
      await chooseFromMenu(tester, 'Rate this lawyer', on: lawyer);
      expect(
        find.textContaining('You can rate each lawyer once.'),
        findsOneWidget,
      );
      // Without a star there is nothing to send.
      expect(tester.widget<FilledButton>(send()).onPressed, isNull);

      await tester.tap(find.byTooltip('4 stars'));
      await tester.pump();
      history.requests = [
        SentRequest(
          'Synthetic accepted request',
          'accepted',
          id: 'r1',
          lawyerId: 'l1',
          lawyerName: 'Synthetic Lawyer',
          wasAccepted: true,
          stars: 4,
          sentAt: DateTime.utc(2099, 1, 3, 9),
        ),
      ];
      await tester.tap(send());
      await waitForMotion(tester);

      expect(followUp.ratings, [('r1', 4)]);
      expect(find.text('Thank you. You gave 4 of 5 stars.'), findsOneWidget);
      await openMenu(tester, on: lawyer);
      expect(find.text('Rate this lawyer'), findsNothing);
    });

    for (final (problem, message) in [
      (RatingProblem.alreadyRated, 'You have rated this lawyer already.'),
      (RatingProblem.refused, 'This lawyer cannot be rated now.'),
      (RatingProblem.unconfirmed, 'Could not confirm your rating.'),
    ]) {
      testWidgets('says what went wrong: ${problem.name}', (tester) async {
        followUp.ratingProblem = problem;
        await open(tester);
        await chooseFromMenu(tester, 'Rate this lawyer', on: lawyer);
        await tester.tap(find.byTooltip('1 star'));
        await tester.pump();
        await tester.tap(send());
        await waitForMotion(tester);
        expect(find.textContaining(message), findsOneWidget);
        expect(send(), findsOneWidget);
      });
    }

    testWidgets('is not offered before a lawyer accepted', (tester) async {
      await open(tester);
      await openMenu(tester, on: 'Name not provided');
      expect(find.text('Rate this lawyer'), findsNothing);
    });
  });

  testWidgets('a request without an answer shows what was asked', (
    tester,
  ) async {
    await open(tester);
    expect(find.text('Sent'), findsOneWidget);
    expect(find.text('Consultation'), findsOneWidget);
    expect(find.text(iso('Synthetic sent request')), findsOneWidget);
    // One accepted request, so one share button.
    expect(find.textContaining('Phone Share Sheet'), findsOneWidget);
  });

  testWidgets('accepted requests come first', (tester) async {
    history.requests = [_waiting, _accepted];
    await open(tester);
    expect(
      tester.getTopLeft(find.text('Accepted')).dy,
      lessThan(tester.getTopLeft(find.text('Sent')).dy),
    );
  });

  group('saved questions', () {
    testWidgets('show the question, its date and the articles', (tester) async {
      questions.questions.add(_question(1));
      await open(tester);

      expect(find.text('Saved question'), findsOneWidget);
      expect(find.text('01 Jan 2099'), findsOneWidget);
      expect(find.text(iso('Synthetic question 1')), findsOneWidget);
      expect(find.text('Art. 10'), findsOneWidget);
      expect(find.text('Art. 14'), findsOneWidget);
      expect(find.textContaining('Only on this phone'), findsNothing);
    });

    testWidgets('say when they still wait for the internet', (tester) async {
      questions.questions.add(_question(1, waits: true));
      await open(tester);
      expect(
        find.text('Only on this phone, until there is internet.'),
        findsOneWidget,
      );
    });

    testWidgets('are the newest three, and all of them on request', (
      tester,
    ) async {
      questions.questions.addAll([
        for (var number = 5; number > 0; number--) _question(number),
      ]);
      await open(tester);
      expect(find.text('Saved question'), findsNWidgets(3));
      expect(find.text(iso('Synthetic question 5')), findsOneWidget);
      expect(find.text(iso('Synthetic question 2')), findsNothing);

      await tapText(tester, 'Show all 5 questions');
      expect(find.text('Saved question'), findsNWidgets(5));
      expect(find.textContaining('Show all'), findsNothing);
    });

    testWidgets('are there when the rest cannot be loaded', (tester) async {
      questions.questions.add(_question(1));
      history.error = StateError('network');
      await open(tester);

      expect(
        find.text('Your requests and cases could not be loaded.'),
        findsOneWidget,
      );
      expect(find.text(iso('Synthetic question 1')), findsOneWidget);

      history.error = null;
      await tapText(tester, 'Try again');
      expect(history.loads, 2);
      expect(find.text(iso('Synthetic case')), findsOneWidget);
    });
  });

  testWidgets('it loads again once there is internet', (tester) async {
    history.error = StateError('network');
    final online = Stream.fromIterable([false]).asyncExpand((first) async* {
      yield first;
      await Future<void>.delayed(const Duration(seconds: 5));
      yield true;
    });
    await open(tester, online: online);
    expect(history.loads, 1);

    history.error = null;
    await tester.pump(const Duration(seconds: 5));
    await waitForMotion(tester);
    expect(history.loads, 2);
    expect(find.text(iso('Synthetic case')), findsOneWidget);
  });

  testWidgets('upcoming dates and the help links', (tester) async {
    await open(tester);

    expect(find.text('Upcoming dates'), findsOneWidget);
    expect(find.text('Hearing · ${iso('Synthetic case')}'), findsOneWidget);
    expect(
      find.text(
        'Send documents to your lawyer through WhatsApp or email. '
        'HaqSathi does not store them.',
      ),
      findsOneWidget,
    );
    await tapLink(tester, 'Lawyers', inside: 'Find another lawyer in the');
    await waitForMotion(tester);
    expect(find.text('STUB /citizen/lawyers'), findsOneWidget);
  });

  testWidgets('Ask Rights link opens the Rights tab', (tester) async {
    history
      ..requests = const []
      ..cases = const [];
    await open(tester);

    expect(find.textContaining('Nothing here yet.'), findsOneWidget);
    expect(find.text('Upcoming dates'), findsNothing);
    await tapLink(tester, 'Ask Rights');
    await waitForMotion(tester);
    expect(find.text('STUB /citizen/rights'), findsOneWidget);
  });

  group('the name in the bar', () {
    testWidgets('is short and opens My Profile', (tester) async {
      await open(tester);
      await tester.tap(find.text(isolated('Test C.')));
      await waitForMotion(tester);
      expect(find.text('STUB /citizen/profile'), findsOneWidget);
    });

    testWidgets('gives way to "My Profile" without a name', (tester) async {
      profiles.first = const CitizenProfile();
      await open(tester);
      expect(find.text('My Profile'), findsOneWidget);
    });

    testWidgets('has the number of new notices', (tester) async {
      notices.notices = [
        newNotice('n1', NoticeKind.requestAnswered),
        newNotice('n2', NoticeKind.caseShared),
      ];
      await open(tester);
      final badge = tester.widget<Badge>(find.byType(Badge));
      expect(badge.isLabelVisible, isTrue);
      expect(find.text('2'), findsOneWidget);
    });
  });

  testWidgets('Urdu history fits a narrow screen with large text', (
    tester,
  ) async {
    questions.questions.add(_question(1));
    await open(tester, locale: const Locale('ur'));
    tester.view.physicalSize = const Size(320, 3200);
    tester.platformDispatcher.textScaleFactorTestValue = 1.5;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await settle(tester);

    expect(tester.takeException(), isNull);
    expect(find.text('سماعت · 20%'), findsOneWidget);
    expect(find.text('قبول شدہ'), findsOneWidget);
    expect(find.text('وکیل کو کال کریں'), findsOneWidget);
  });
}
