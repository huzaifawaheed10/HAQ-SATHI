import 'package:flutter_test/flutter_test.dart';
import 'package:haqsathi/app/router/route_access.dart';
import 'package:material_ui/material_ui.dart';

import '../support/app_forms.dart';
import '../support/app_harness.dart';
import '../support/design_frames.dart';
import '../support/feature_test_harness.dart';

const _question = 'Discard what you entered?';

void main() {
  for (final form in appForms) {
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
    await typeInto(app, find.byType(TextField).last, 'Adjourned');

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
    await typeInto(app, find.byType(TextField).last, 'Adjourned');

    await tester.fling(
      find.text('Only you can see this. The case is not shared with a client.'),
      const Offset(0, 900),
      3000,
    );
    await settle(tester);
    await tester.pump(const Duration(seconds: 1));
    expect(fieldWith('Adjourned'), findsOneWidget);
  });

  testWidgets('a tab over a half-filled form below it asks too', (
    tester,
  ) async {
    final app = await pumpApp(tester);
    await app.go(citizenHistoryPath);
    await app.tap(find.byTooltip('My Profile'));
    await app.tap(find.byTooltip('Change my name'));
    await typeInto(app, find.byType(TextField).first, 'New Name');
    await app.tapText('More settings');
    await app.tapText('Lawyer application');
    expect(app.path, lawyerApplicationStatusPath);

    await app.tapText('Rights');
    expect(find.text(_question), findsOneWidget);
    await app.tapText('Keep editing');
    await app.back();
    await app.back();
    expect(fieldWith('New Name'), findsOneWidget);
  });

  testWidgets('Sign out asks before it drops an edited profile', (
    tester,
  ) async {
    final app = await pumpApp(tester);
    await app.go(citizenHistoryPath);
    await app.tap(find.byTooltip('My Profile'));
    await app.tap(find.byTooltip('Change my name'));
    await typeInto(app, find.byType(TextField).first, 'New Name');

    await app.tapText('More settings');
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
    await typeInto(app, find.byType(TextField), 'My deposit');

    await app.session.signOut();
    await settle(tester);
    expect(find.text(_question), findsNothing);
    expect(app.path, '/auth');
  });

  testWidgets('the question is in Urdu in the Urdu app', (tester) async {
    final app = await pumpApp(tester);
    await app.go('$lawyerDirectoryPath/l1/request');
    await app.chooseLanguage('ur');
    await typeInto(app, find.byType(TextField), 'میری رقم');
    await app.back();
    expect(find.text('درج کی ہوئی معلومات ترک کریں؟'), findsOneWidget);
    expect(find.text('ترمیم جاری رکھیں'), findsOneWidget);
    expect(find.text('ترک کریں'), findsOneWidget);
  });
}
