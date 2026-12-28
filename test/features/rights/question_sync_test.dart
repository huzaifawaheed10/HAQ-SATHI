import 'package:flutter_test/flutter_test.dart';
import 'package:haqsathi/app/router/route_access.dart';
import 'package:haqsathi/features/rights/data/question_repository.dart';
import 'package:material_ui/material_ui.dart' show TextField;

import '../../support/app_harness.dart';
import '../../support/design_frames.dart' show verifiedLawyer;
import '../../support/fake_network.dart';
import '../../support/fake_questions.dart';
import '../../support/profile_fakes.dart' show eligibleCitizen;

void main() {
  late FakeQuestions questions;
  late FakeNetwork network;

  setUp(() {
    questions = FakeQuestions();
    network = FakeNetwork();
  });

  Future<RunningApp> open(WidgetTester tester, {bool lawyer = false}) =>
      pumpApp(
        tester,
        account: lawyer ? verifiedLawyer : eligibleCitizen,
        overrides: [
          questionRepositoryProvider.overrideWithValue(questions),
          ...network.overrides,
        ],
      );

  testWidgets('what was asked without internet is sent when it is back', (
    tester,
  ) async {
    network.online = false;
    questions.offline = true;
    final app = await open(tester);
    expect(questions.sends, 0);
    await app.go(citizenRightsPath);
    await tester.enterText(find.byType(TextField), 'arrest');
    await app.tapText('Find my rights');
    expect(questions.questions.single.waits, isTrue);

    questions.offline = false;
    network.turn(true);
    await app.wait(const Duration(seconds: 1));
    expect(questions.sends, 1);
    expect(questions.questions.single.waits, isFalse);
  });

  testWidgets('also when the app is opened later', (tester) async {
    await open(tester);
    expect(questions.sends, 1);
  });

  testWidgets('a lawyer has none to send', (tester) async {
    await open(tester, lawyer: true);
    expect(questions.sends, 0);
  });

  testWidgets('signing out takes the questions off the phone', (tester) async {
    questions.onPhone = 'first';
    final app = await open(tester);
    await app.session.signOut();
    await app.wait(const Duration(seconds: 1));
    // The session ended by itself: the questions wait for the same person.
    expect(questions.onPhone, 'first');

    app.session.signedIn = true;
    app.session.switchTo('first');
    await app.wait(const Duration(seconds: 1));
    await app.go(citizenProfilePath);
    await app.tapText('Sign out');
    await app.wait(const Duration(seconds: 1));
    expect(questions.onPhone, isNull);
  });
}
