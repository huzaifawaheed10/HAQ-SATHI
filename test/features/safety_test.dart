import 'package:flutter_test/flutter_test.dart';
import 'package:haqsathi/app/router/route_access.dart';
import 'package:haqsathi/app/widgets/haq_parts.dart';
import 'package:haqsathi/core/text/bidi_isolate.dart';
import 'package:haqsathi/features/safety/data/safety_repository.dart';
import 'package:haqsathi/features/safety/domain/safety.dart';
import 'package:material_ui/material_ui.dart';

import '../support/app_harness.dart';
import '../support/design_frames.dart';
import '../support/feature_test_harness.dart';
import '../support/profile_fakes.dart';

final class _Safety implements SafetyRepository {
  final blockedTargets = <String>[];
  final unblocked = <String>[];
  final reports = <String>[];
  var people = <BlockedPerson>[];
  SafetyProblem? problem;

  String _name(SafetyTarget target) => switch (target) {
    RequestTarget(:final id) => 'request $id',
    CaseTarget(:final id) => 'case $id',
    LawyerTarget(:final id) => 'lawyer $id',
  };

  void _fail() {
    if (problem case final problem?) throw SafetyFailure(problem);
  }

  @override
  Future<void> block(String owner, SafetyTarget target) async {
    _fail();
    blockedTargets.add(_name(target));
  }

  @override
  Future<void> unblock(String owner, String userId) async {
    _fail();
    unblocked.add(userId);
    people = [
      for (final person in people)
        if (person.userId != userId) person,
    ];
  }

  @override
  Future<List<BlockedPerson>> blocked(String owner) async => people;

  @override
  Future<void> reportCitizen(
    String owner,
    SafetyTarget target,
    String reason,
    String? details,
  ) async {
    _fail();
    reports.add('${_name(target)}: $reason / $details');
  }
}

Future<void> _show(WidgetTester tester, Finder finder) => tester
    .scrollUntilVisible(finder, 300, scrollable: find.byType(Scrollable).first);

void main() {
  late _Safety safety;
  setUp(() => safety = _Safety());

  Future<RunningApp> start(
    WidgetTester tester,
    String path, {
    bool lawyer = false,
  }) async {
    final app = await pumpApp(
      tester,
      account: lawyer ? verifiedLawyer : eligibleCitizen,
      overrides: [safetyRepositoryProvider.overrideWithValue(safety)],
    );
    await app.go(path);
    return app;
  }

  Future<void> block(WidgetTester tester, RunningApp app) async {
    await app.tapText('Block');
    expect(find.textContaining('They are not told'), findsOneWidget);
    expect(safety.blockedTargets, isEmpty);
    await app.tapText('Block this person');
  }

  testWidgets('a citizen blocks from a request after saying so twice', (
    tester,
  ) async {
    final app = await start(tester, citizenHistoryPath);
    await openMenu(tester, on: isolated('Adv. Synthetic Mahmood Khan'));
    await block(tester, app);
    expect(safety.blockedTargets, ['request r1']);
    expect(find.text('Blocked. You can unblock in Settings.'), findsOneWidget);
  });

  testWidgets('a block that fails says so', (tester) async {
    safety.problem = SafetyProblem.unconfirmed;
    final app = await start(tester, citizenHistoryPath);
    await openMenu(tester, on: isolated('Adv. Synthetic Mahmood Khan'));
    await block(tester, app);
    expect(
      find.textContaining('Could not confirm that they are blocked'),
      findsOneWidget,
    );
  });

  testWidgets('a block of somebody who has no account any more says so', (
    tester,
  ) async {
    safety.problem = SafetyProblem.nobodyThere;
    final app = await start(tester, citizenHistoryPath);
    await openMenu(tester, on: isolated('Adv. Synthetic Mahmood Khan'));
    await block(tester, app);
    expect(find.text('There is nobody to block here now.'), findsOneWidget);
  });

  testWidgets('a lawyer reports a citizen from a request', (tester) async {
    final app = await start(tester, lawyerRequestsPath, lawyer: true);
    await openMenu(tester);
    await app.tapText('Report this person');
    await app.tapText('Send report');
    expect(find.text('Say what is wrong.'), findsOneWidget);
    expect(safety.reports, isEmpty);

    await tester.enterText(
      find.widgetWithText(TextField, 'What is wrong?'),
      'Threats',
    );
    await tester.enterText(
      find.widgetWithText(TextField, 'Details (optional)'),
      'Synthetic details.',
    );
    await app.tapText('Send report');
    expect(safety.reports, ['request r1: Threats / Synthetic details.']);
    expect(find.text('Report sent to the administrator.'), findsOneWidget);
  });

  testWidgets('a second report of the same person is explained', (
    tester,
  ) async {
    safety.problem = SafetyProblem.alreadyReported;
    final app = await start(tester, lawyerRequestsPath, lawyer: true);
    await openMenu(tester);
    await app.tapText('Report this person');
    await tester.enterText(
      find.widgetWithText(TextField, 'What is wrong?'),
      'Spam',
    );
    await app.tapText('Send report');
    expect(
      find.textContaining('You already reported this person'),
      findsOneWidget,
    );
  });

  testWidgets('a case shared with a client offers both, another one does not', (
    tester,
  ) async {
    final app = await start(tester, lawyerCasesPath, lawyer: true);
    await _show(tester, find.text(isolated('Finished rent case')).first);
    await openMenu(tester, on: isolated('Finished rent case'));
    expect(find.text('View updates'), findsOneWidget);
    expect(find.text('Report this person'), findsNothing);
    await tester.tapAt(const Offset(5, 5));
    await waitForMotion(tester);

    await openMenu(tester, on: isolated('2 shops: shared property case'));
    expect(find.text('Report this person'), findsOneWidget);
    await block(tester, app);
    expect(safety.blockedTargets, ['case c2']);
  });

  testWidgets('a citizen blocks a lawyer from the profile', (tester) async {
    final app = await start(tester, '$lawyerDirectoryPath/l1');
    await app.tap(find.byType(HaqMenu));
    await block(tester, app);
    expect(safety.blockedTargets, ['lawyer l1']);
  });

  testWidgets('Settings lists the blocked people and unblocks them', (
    tester,
  ) async {
    safety.people = const [BlockedPerson(userId: 'u9', name: 'Synthetic Nine')];
    final app = await start(tester, settingsPath);
    await app.tapText('Blocked people');
    expect(app.path, blockedPeoplePath);
    expect(find.textContaining('Synthetic Nine'), findsOneWidget);
    await app.tapText('Unblock');
    expect(safety.unblocked, ['u9']);
    expect(find.text('You have not blocked anyone.'), findsOneWidget);
  });
}
