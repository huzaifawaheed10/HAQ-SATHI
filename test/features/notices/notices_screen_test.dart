import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:haqsathi/app/router/route_access.dart';
import 'package:haqsathi/app/widgets/bell_button.dart';
import 'package:haqsathi/features/notices/data/supabase_notices_repository.dart';
import 'package:haqsathi/features/notices/domain/notice.dart';
import 'package:haqsathi/features/notices/presentation/notices_screen.dart';
import 'package:haqsathi/features/profile/data/citizen_history_repository.dart';
import 'package:material_ui/material_ui.dart';

import '../../support/app_harness.dart';
import '../../support/design_frames.dart';
import '../../support/fake_notices.dart';
import '../../support/feature_test_harness.dart';
import '../../support/profile_fakes.dart';

/// Counts how often History is loaded.
class _History implements CitizenHistoryRepository {
  int loads = 0;

  @override
  Future<CitizenHistory> load(String owner) async {
    loads++;
    return const CitizenHistory([], []);
  }

  @override
  Never noSuchMethod(Invocation invocation) => throw UnimplementedError();
}

const _texts = {
  NoticeKind.applicationDecided: (
    'Your lawyer application was reviewed.',
    'آپ کی وکیل کی درخواست کا جائزہ مکمل ہو گیا ہے۔',
  ),
  NoticeKind.requestReceived: (
    'You have a new request.',
    'آپ کو ایک نئی درخواست ملی ہے۔',
  ),
  NoticeKind.requestAnswered: (
    'A lawyer answered your request.',
    'ایک وکیل نے آپ کی درخواست کا جواب دیا ہے۔',
  ),
  NoticeKind.requestCancelled: (
    'One of your requests was cancelled.',
    'آپ کی ایک درخواست منسوخ ہو گئی ہے۔',
  ),
  NoticeKind.caseShared: (
    'A lawyer shared a case with you.',
    'ایک وکیل نے آپ کے ساتھ مقدمہ شیئر کیا ہے۔',
  ),
  NoticeKind.sharingStopped: (
    'A lawyer stopped sharing a case with you.',
    'ایک وکیل نے آپ کے ساتھ مقدمہ شیئر کرنا روک دیا ہے۔',
  ),
  NoticeKind.stageChanged: (
    'A shared case moved to a new stage.',
    'شیئر کیا گیا ایک مقدمہ نئے مرحلے میں چلا گیا ہے۔',
  ),
  NoticeKind.updateShared: (
    'A shared case has a new update.',
    'شیئر کیے گئے ایک مقدمے میں نئی اپڈیٹ ہے۔',
  ),
  NoticeKind.contactUnavailable: (
    'A lawyer who accepted your request is not available in HaqSathi now.',
    'جس وکیل نے آپ کی درخواست قبول کی تھی وہ اس وقت حق ساتھی میں دستیاب نہیں۔',
  ),
  null: ('Something changed on your account.', 'آپ کے اکاؤنٹ میں کچھ بدلا ہے۔'),
};

void main() {
  late FakeCitizenSession auth;
  late FakeNotices server;
  setUp(() {
    auth = FakeCitizenSession();
    server = FakeNotices();
  });
  tearDown(() => auth.events.close());

  Override notices() => noticesRepositoryProvider.overrideWithValue(server);

  Future<void> start(WidgetTester tester, {String locale = 'en'}) =>
      pumpFeature(
        tester,
        screen: const NoticesScreen(lawyer: false),
        locale: Locale(locale),
        overrides: [...signedInOverrides(auth), notices()],
      );

  for (final (index, language) in ['en', 'ur'].indexed) {
    testWidgets('each kind has its own plain text in $language', (
      tester,
    ) async {
      server.notices = [
        for (final kind in [...NoticeKind.values, null])
          newNotice('$kind', kind, at: DateTime(2026, 12, 25, 9, 5)),
      ];
      await start(tester, locale: language);

      expect(_texts, hasLength(NoticeKind.values.length + 1));
      for (final (en, ur) in _texts.values) {
        expect(find.text([en, ur][index]), findsOneWidget);
      }
      expect(
        find.text(
          [
            '25 Dec 2026, 9:05\u00A0AM',
            '\u206825 Dec 2026, 9:05\u00A0AM\u2069',
          ][index],
        ),
        findsNWidgets(_texts.length),
      );
    });
  }

  testWidgets('new ones are marked, and read once the list was shown', (
    tester,
  ) async {
    server.notices = [
      newNotice('n2', NoticeKind.caseShared),
      Notice(id: 'n1', kind: NoticeKind.requestAnswered, at: DateTime(2026)),
    ];
    await start(tester);

    expect(server.marked, [
      ['n2'],
    ]);
    expect(server.notices.where((notice) => notice.isNew), isEmpty);
    // The mark stays while the list is open.
    expect(find.text('New'), findsOneWidget);
    final [shared, answered] = [
      for (final text in [
        'A lawyer shared a case with you.',
        'A lawyer answered your request.',
      ])
        tester.getTopLeft(find.text(text)).dy,
    ];
    expect(shared, lessThan(answered));
  });

  testWidgets('without an answer they stay new, and nothing breaks', (
    tester,
  ) async {
    server
      ..notices = [newNotice('n1', NoticeKind.caseShared)]
      ..markError = StateError('offline');
    await start(tester);
    expect(find.text('New'), findsOneWidget);
    expect(server.notices.single.isNew, isTrue);
    expect(server.marked, hasLength(1));
  });

  testWidgets('a list that cannot load says so and can be tried again', (
    tester,
  ) async {
    server.loadError = StateError('offline');
    await start(tester);
    expect(
      find.text(
        'The notices could not be loaded. Check your connection and try again.',
      ),
      findsOneWidget,
    );
    expect(find.text('No notices yet'), findsNothing);

    server.loadError = null;
    await tapText(tester, 'Try again');
    expect(find.text('No notices yet'), findsOneWidget);
  });

  group('the number of new notices', () {
    for (final (name, account, home, list) in const [
      ('History', eligibleCitizen, citizenHistoryPath, citizenNoticesPath),
      ('Requests', verifiedLawyer, lawyerRequestsPath, lawyerNoticesPath),
    ]) {
      testWidgets('leads from $name to the list', (tester) async {
        server.notices = [
          newNotice('n2', NoticeKind.requestCancelled),
          newNotice('n1', NoticeKind.requestCancelled),
        ];
        final app = await pumpApp(
          tester,
          account: account,
          overrides: [notices()],
        );
        await app.go(home);
        final bell = find.byType(BellButton);
        expect(
          find.descendant(of: bell, matching: find.text('2')),
          findsOneWidget,
        );
        expect(find.bySemanticsLabel('Notices, 2 new'), findsOneWidget);

        await app.tap(bell);
        expect(app.path, list);
        await app.back();
        expect(app.path, home);
        expect(
          find.descendant(of: bell, matching: find.text('2')),
          findsNothing,
        );
      });
    }

    testWidgets('comes within 30 seconds, and not while the app is closed', (
      tester,
    ) async {
      final app = await pumpApp(tester, overrides: [notices()]);
      await app.go(citizenHistoryPath);
      expect(find.text('1'), findsNothing);
      server.notices = [newNotice('n1', NoticeKind.caseShared)];
      await app.wait(const Duration(seconds: 31));
      expect(find.text('1'), findsOneWidget);

      for (final state in [
        AppLifecycleState.inactive,
        AppLifecycleState.hidden,
        AppLifecycleState.paused,
      ]) {
        tester.binding.handleAppLifecycleStateChanged(state);
      }
      final loads = server.loads;
      await tester.pump(const Duration(minutes: 2));
      expect(server.loads, loads);
      for (final state in [
        AppLifecycleState.hidden,
        AppLifecycleState.inactive,
        AppLifecycleState.resumed,
      ]) {
        tester.binding.handleAppLifecycleStateChanged(state);
      }
      await app.wait(const Duration(seconds: 1));
      expect(server.loads, greaterThan(loads));
    });

    testWidgets('is not there when the notices cannot be loaded', (
      tester,
    ) async {
      server.loadError = StateError('offline');
      final app = await pumpApp(tester, overrides: [notices()]);
      await app.go(citizenHistoryPath);
      expect(find.byType(BellButton), findsOneWidget);
      expect(
        find.descendant(
          of: find.byType(BellButton),
          matching: find.byType(Text),
        ),
        findsNothing,
      );
    });
  });

  group('a notice opens', () {
    for (final (account, kind, text, target) in const [
      (
        eligibleCitizen,
        NoticeKind.updateShared,
        'A shared case has a new update.',
        citizenHistoryPath,
      ),
      (
        eligibleCitizen,
        NoticeKind.applicationDecided,
        'Your lawyer application was reviewed.',
        lawyerApplicationStatusPath,
      ),
      (
        verifiedLawyer,
        NoticeKind.requestReceived,
        'You have a new request.',
        lawyerRequestsPath,
      ),
      (
        verifiedLawyer,
        NoticeKind.applicationDecided,
        'Your lawyer application was reviewed.',
        lawyerProfilePath,
      ),
      (
        eligibleCitizen,
        NoticeKind.contactUnavailable,
        'A lawyer who accepted your request is not available in HaqSathi now.',
        citizenHistoryPath,
      ),
      (
        verifiedLawyer,
        NoticeKind.contactUnavailable,
        'The account of a person whose request you accepted is not active now.',
        lawyerRequestsPath,
      ),
    ]) {
      testWidgets('$target for ${kind.name}', (tester) async {
        server.notices = [newNotice('n1', kind)];
        final app = await pumpApp(
          tester,
          account: account,
          overrides: [notices()],
        );
        await app.go(settingsPath);
        await app.tapText('Notices');
        await app.tapText(text);
        expect(app.path, target);
      });
    }
  });

  testWidgets('History is loaded again when a notice arrived since', (
    tester,
  ) async {
    final history = _History();
    server.notices = [newNotice('n1', NoticeKind.requestAnswered)];
    final app = await pumpApp(
      tester,
      overrides: [
        notices(),
        citizenHistoryRepositoryProvider.overrideWithValue(history),
      ],
    );
    await app.go(citizenHistoryPath);
    expect(history.loads, 1);
    // Reading what was known already is no reason to load it again.
    await app.openSettings();
    await app.tapText('Notices');
    await app.back();
    expect(history.loads, 1);

    server.notices = [
      newNotice('n2', NoticeKind.caseShared),
      ...server.notices,
    ];
    await app.tapText('Notices');
    await app.tapText('A lawyer shared a case with you.');
    expect(app.path, citizenHistoryPath);
    expect(history.loads, 2);
  });
}
