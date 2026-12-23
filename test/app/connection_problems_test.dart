import 'package:flutter_test/flutter_test.dart';
import 'package:haqsathi/app/router/route_access.dart';
import 'package:haqsathi/features/account/domain/account_status.dart';
import 'package:haqsathi/features/auth/domain/authentication_failure.dart';
import 'package:material_ui/material_ui.dart';

import '../support/app_forms.dart';
import '../support/app_harness.dart';
import '../support/design_frames.dart';

const _offline = AuthenticationFailure(AuthenticationFailureKind.network);

/// Every place where a person types. A new case asks its own question before
/// it is dropped, so it is not in [appForms].
final _typing = [
  ...appForms,
  AppForm(
    'a new case',
    account: verifiedLawyer,
    open: (app) async {
      await app.go(lawyerCasesPath);
      await app.tapText('+ New Case');
    },
    fill: (app) => typeInto(app, find.byType(TextField).first, 'Rent dispute'),
    typed: () => fieldWith('Rent dispute'),
    before: lawyerCasesPath,
  ),
  AppForm(
    'the name of a lawyer',
    open: (app) => app.go(lawyerDirectoryPath),
    fill: (app) => typeInto(app, find.byType(TextField).first, 'Khan'),
    typed: () => fieldWith('Khan'),
    before: lawyerDirectoryPath,
  ),
  AppForm(
    'a question about rights',
    open: (app) => app.go(citizenRightsPath),
    fill: (app) => typeInto(app, find.byType(TextField).first, 'arrested'),
    typed: () => fieldWith('arrested'),
    before: citizenRightsPath,
  ),
];

void main() {
  for (final form in _typing) {
    group('What was typed stays: ${form.name},', () {
      late RunningApp app;
      late String path;

      Future<void> fill(WidgetTester tester) async {
        app = await pumpApp(tester, account: form.account);
        await form.open(app);
        await form.fill(app);
        path = app.path;
        expect(form.typed(), findsOneWidget);
      }

      void expectTyped() {
        expect(app.path, path);
        expect(form.typed(), findsOneWidget);
      }

      testWidgets('after a look at another app', (tester) async {
        await fill(tester);
        await app.leaveAndReturn();
        expectTyped();
      });

      testWidgets('after a look at another app without internet', (
        tester,
      ) async {
        await fill(tester);
        app.session.statusError = const AccountUnanswered();
        await app.leaveAndReturn();
        expectTyped();
      });

      testWidgets('when the session is renewed', (tester) async {
        await fill(tester);
        app.session.renewToken(
          expiresAt: DateTime.now().add(const Duration(hours: 1)),
        );
        await app.wait(Duration.zero);
        expectTyped();
      });

      testWidgets('when the session cannot be renewed without internet', (
        tester,
      ) async {
        await fill(tester);
        app.session.restoreError = _offline;
        app.session.statusError = const AccountUnanswered();
        app.session.renewToken(
          expiresAt: DateTime.now().add(const Duration(seconds: 30)),
        );
        await app.wait(const Duration(minutes: 1));
        expectTyped();

        // The internet is back, and the SDK renews the session.
        app.session.renewToken(
          expiresAt: DateTime.now().add(const Duration(hours: 1)),
        );
        await app.wait(Duration.zero);
        expectTyped();
      });
    });
  }
}
