import 'package:flutter_test/flutter_test.dart';
import 'package:haqsathi/app/router/route_access.dart';
import 'package:haqsathi/features/account/domain/account_status.dart';
import 'package:material_ui/material_ui.dart';

import '../support/app_harness.dart';
import '../support/design_frames.dart';
import '../support/feature_test_harness.dart';
import '../support/profile_fakes.dart';

const _question = 'Discard what you entered?';

/// A form of the app: how to reach it, what is typed into it, and where Back
/// leads from it.
final class _Form {
  const _Form(
    this.name, {
    this.account = eligibleCitizen,
    required this.open,
    required this.fill,
    required this.typed,
    required this.before,
    this.tab,
  });
  final String name;
  final AccountStatus account;
  final Future<void> Function(RunningApp app) open;
  final Future<void> Function(RunningApp app) fill;

  /// Still on the screen after "Keep editing".
  final Finder Function() typed;

  /// The path of the screen before the form.
  final String before;

  /// A bottom tab on the same screen, and what it opens.
  final (String, String)? tab;
}

Future<void> _type(RunningApp app, Finder field, String text) async {
  await app.tester.ensureVisible(field);
  await app.tester.enterText(field, text);
  await settle(app.tester);
}

Finder _text(String text) => find.widgetWithText(TextField, text);

final _forms = [
  _Form(
    'a request to a lawyer',
    open: (app) => app.go('$lawyerDirectoryPath/l1/request'),
    fill: (app) => _type(app, find.byType(TextField), 'My deposit'),
    typed: () => _text('My deposit'),
    before: '$lawyerDirectoryPath/l1',
    tab: ('Rights', citizenRightsPath),
  ),
  _Form(
    'a report about a lawyer',
    open: (app) => app.go('$lawyerDirectoryPath/l1/report'),
    fill: (app) => _type(app, find.byType(TextField), 'Asked for more'),
    typed: () => _text('Asked for more'),
    before: '$lawyerDirectoryPath/l1',
    tab: ('Rights', citizenRightsPath),
  ),
  _Form(
    'the citizen profile',
    open: (app) async {
      await app.go(citizenHistoryPath);
      await app.tapText('My Profile');
    },
    fill: (app) => _type(app, find.byType(TextField).first, 'New Name'),
    typed: () => _text('New Name'),
    before: citizenHistoryPath,
    tab: ('Rights', citizenRightsPath),
  ),
  _Form(
    'the lawyer application',
    open: (app) async {
      await app.go(lawyerApplicationStatusPath);
      await app.tapText('Start your application');
    },
    fill: (app) => _type(app, find.byType(TextField).first, '2019-77'),
    typed: () => _text('2019-77'),
    before: lawyerApplicationStatusPath,
  ),
  _Form(
    'the lawyer profile',
    account: verifiedLawyer,
    open: (app) async {
      await app.go(lawyerProfilePath);
      await app.tapText('Edit profile');
    },
    fill: (app) => _type(app, find.byType(TextField).first, 'Mardan'),
    typed: () => _text('Mardan'),
    before: lawyerRequestsPath,
    tab: ('Cases', lawyerCasesPath),
  ),
  _Form(
    'a case update',
    account: verifiedLawyer,
    open: (app) async {
      await app.go(lawyerCasesPath);
      await app.tapText('Quick case update');
    },
    fill: (app) => _type(app, find.byType(TextField).last, 'Adjourned'),
    typed: () => _text('Adjourned'),
    before: lawyerCasesPath,
  ),
  _Form(
    'the reason for an action on a report',
    account: administrator,
    open: (app) async {
      await app.go(adminReportsPath);
      await app.tapText('Fee dispute');
    },
    fill: (app) => _type(app, find.byType(TextField).last, 'No evidence'),
    typed: () => _text('No evidence'),
    before: adminReportsPath,
  ),
  _Form(
    'the reason for a rejected application',
    account: administrator,
    open: (app) async {
      await app.go(adminReviewPath);
      await app.tapText('Reject with reason');
    },
    fill: (app) => _type(app, find.byType(TextField).last, 'Not on the roll'),
    typed: () => _text('Not on the roll'),
    before: adminReviewPath,
  ),
];

void main() {
  for (final form in _forms) {
    group('${form.name}:', () {
      testWidgets('Back asks, and Keep editing keeps the text', (tester) async {
        final app = await pumpApp(tester, account: form.account);
        await form.open(app);
        final path = app.path;
        await form.fill(app);

        await app.back();
        expect(find.text(_question), findsOneWidget);
        await app.tapText('Keep editing');

        expect(find.text(_question), findsNothing);
        expect(form.typed(), findsOneWidget);
        expect(app.path, path);
        expect(app.closed, 0);
      });

      testWidgets('Back and Discard returns to the screen before', (
        tester,
      ) async {
        final app = await pumpApp(tester, account: form.account);
        await form.open(app);
        await form.fill(app);

        await app.back();
        await app.tapText('Discard');

        expect(form.typed(), findsNothing);
        expect(app.path, form.before);
        expect(app.closed, 0);
      });

      testWidgets('Back leaves at once when nothing was typed', (tester) async {
        final app = await pumpApp(tester, account: form.account);
        await form.open(app);
        final fields = find.byType(TextField).evaluate().length;

        await app.back();

        expect(find.text(_question), findsNothing);
        expect(app.path, form.before);
        expect(find.byType(TextField).evaluate().length, lessThan(fields));
        expect(app.closed, 0);
      });

      if (form.tab case (final label, final path)) {
        testWidgets('a bottom tab asks too', (tester) async {
          final app = await pumpApp(tester, account: form.account);
          await form.open(app);
          await form.fill(app);

          await app.tapText(label);
          expect(find.text(_question), findsOneWidget);
          await app.tapText('Keep editing');
          expect(form.typed(), findsOneWidget);

          await app.tapText(label);
          await app.tapText('Discard');
          expect(app.path, path);
        });
      }
    });
  }

  testWidgets('a tap outside a half-written case update asks', (tester) async {
    final app = await pumpApp(tester, account: verifiedLawyer);
    await app.go(lawyerCasesPath);
    await app.tapText('Quick case update');
    await _type(app, find.byType(TextField).last, 'Adjourned');

    await tester.tapAt(const Offset(500, 20));
    await settle(tester);
    expect(find.text(_question), findsOneWidget);
  });

  testWidgets('a half-written case update cannot be dragged away', (
    tester,
  ) async {
    final app = await pumpApp(tester, account: verifiedLawyer);
    await app.go(lawyerCasesPath);
    await app.tapText('Quick case update');
    await _type(app, find.byType(TextField).last, 'Adjourned');

    await tester.fling(
      find.text('Only you can see this. The case is not shared with a client.'),
      const Offset(0, 900),
      3000,
    );
    await settle(tester);
    await tester.pump(const Duration(seconds: 1));
    expect(_text('Adjourned'), findsOneWidget);
  });

  testWidgets('a tab over a half-filled form below it asks too', (
    tester,
  ) async {
    final app = await pumpApp(tester);
    await app.go(citizenHistoryPath);
    await app.tapText('My Profile');
    await _type(app, find.byType(TextField).first, 'New Name');
    await app.tapText('Lawyer application');
    expect(app.path, lawyerApplicationStatusPath);

    await app.tapText('Rights');
    expect(find.text(_question), findsOneWidget);
    await app.tapText('Keep editing');
    await app.back();
    expect(_text('New Name'), findsOneWidget);
  });

  testWidgets('Sign out asks before it drops an edited profile', (
    tester,
  ) async {
    final app = await pumpApp(tester);
    await app.go(citizenHistoryPath);
    await app.tapText('My Profile');
    await _type(app, find.byType(TextField).first, 'New Name');

    await app.tapText('Sign out');
    expect(find.text(_question), findsOneWidget);
    expect(app.session.signOuts, 0);
    await app.tapText('Discard');
    expect(app.session.signOuts, 1);
  });

  testWidgets('a session that ends leaves a half-filled form without asking', (
    tester,
  ) async {
    final app = await pumpApp(tester);
    await app.go('$lawyerDirectoryPath/l1/request');
    await _type(app, find.byType(TextField), 'My deposit');

    await app.session.signOut();
    await settle(tester);
    expect(find.text(_question), findsNothing);
    expect(app.path, '/auth');
  });

  testWidgets('the question is in Urdu in the Urdu app', (tester) async {
    final app = await pumpApp(tester);
    await app.go('$lawyerDirectoryPath/l1/request');
    await app.tapText('اردو');
    await _type(app, find.byType(TextField), 'میری رقم');
    await app.back();
    expect(find.text('درج کی ہوئی معلومات ترک کریں؟'), findsOneWidget);
    expect(find.text('ترمیم جاری رکھیں'), findsOneWidget);
    expect(find.text('ترک کریں'), findsOneWidget);
  });
}
