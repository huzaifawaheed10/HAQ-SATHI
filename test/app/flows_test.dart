import 'package:flutter_test/flutter_test.dart';
import 'package:haqsathi/core/errors/app_exception.dart';
import 'package:haqsathi/core/platform/device_services.dart';
import 'package:haqsathi/features/auth/domain/session.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../support/app_harness.dart';
import '../support/fakes.dart';

const _english = {'locale': 'en', 'theme': 'light'};

void main() {
  setUpAll(loadAppFonts);

  testWidgets('guest finds a right without an account', (tester) async {
    final world = TestWorld(settings: _english);
    await tester.startApp(world);
    await tester.tapText('Continue without an account');
    await tester.enterText(
      find.byType(TextFormField).first,
      'police arrested my brother',
    );
    await tester.tapText('Find my rights');
    expect(find.text('Safeguards as to arrest and detention'), findsOneWidget);
    expect(world.questions.saved, hasLength(1), reason: 'guests save nothing');
  });

  testWidgets('email stays readable on sign-up and no confirmation is asked', (
    tester,
  ) async {
    final world = TestWorld(settings: const {'locale': 'en'});
    await tester.startApp(world);
    await tester.tapText('Create account');
    bool hidden(String key) => tester
        .widget<EditableText>(
          find.descendant(
            of: find.byKey(ValueKey(key)),
            matching: find.byType(EditableText),
          ),
        )
        .obscureText;
    expect(hidden('fullName'), isFalse);
    expect(hidden('email'), isFalse);
    expect(hidden('password'), isTrue);
    for (final (key, value) in [
      ('fullName', 'Sample Citizen'),
      ('email', 'citizen@example.com'),
      ('password', 'long-password'),
    ]) {
      await tester.enterText(find.byKey(ValueKey(key)), value);
    }
    await tester.tapText('Create account');
    expect(world.auth.calls, contains('signUp citizen@example.com'));
    expect(find.textContaining('email we sent'), findsNothing);
  });

  testWidgets('the sign-in message sits in the middle of History', (
    tester,
  ) async {
    final world = TestWorld(settings: const {'locale': 'en', 'guest': true});
    (await tester.startApp(world)).go('/history');
    await tester.settle();
    final page = tester.getRect(find.byType(CustomScrollView));
    final top = tester.getRect(find.byIcon(LucideIcons.lock)).top;
    final button = tester.getRect(find.byType(FilledButton));
    expect(button.center.dx, moreOrLessEquals(page.center.dx, epsilon: 1));
    expect(
      (top + button.bottom) / 2,
      moreOrLessEquals(page.center.dy, epsilon: 20),
    );
  });

  testWidgets('main pages show no back arrow after changing language', (
    tester,
  ) async {
    final world = TestWorld(settings: const {'locale': 'en', 'guest': true});
    final router = await tester.startApp(world);
    router.go('/history');
    await tester.settle();
    await tester.tapText('Sign in');
    await tester.tap(find.text('اردو'));
    await tester.settle();
    router.pop();
    await tester.settle();
    expect(find.text('ریکارڈ'), findsWidgets);
    expect(find.byType(BackButton), findsNothing);
  });

  testWidgets('creating a lawyer account fits a small phone in large Urdu', (
    tester,
  ) async {
    final world = TestWorld(
      settings: const {'locale': 'ur', 'theme': 'light', 'large_text': true},
    );
    await tester.startApp(world, size: const Size(320, 568));
    await tester.tapText('اکاؤنٹ بنائیں');
    await tester.tapText('وکیل');
    expect(find.textContaining('لائسنس'), findsOneWidget);
    expect(find.byType(TextFormField), findsNWidgets(3));
    await tester.ensureVisible(find.text('سائن اِن'));
    await tester.tapText('سائن اِن');
    expect(find.byType(TextFormField), findsNWidgets(2));
    expect(tester.takeException(), isNull);
  });

  testWidgets('signed-in question is saved, and a failure is admitted', (
    tester,
  ) async {
    final world = TestWorld(session: session(), settings: _english);
    await tester.startApp(world);
    await tester.enterText(find.byType(TextFormField).first, 'police');
    await tester.tapText('Find my rights');
    expect(world.questions.saved.last.question, 'police');
    world.questions.failSave = true;
    await tester.enterText(find.byType(TextFormField).first, 'school');
    await tester.tapText('Find my rights');
    expect(find.textContaining('was not saved'), findsOneWidget);
  });

  testWidgets('consent is recorded only by pressing accept', (tester) async {
    final world = TestWorld(
      session: session(consent: false),
      settings: _english,
    );
    final router = await tester.startApp(world);
    expect(router.state.uri.path, '/consent');
    expect(world.auth.calls, isEmpty);
    await tester.tapText('Accept and continue');
    expect(world.auth.calls, ['consent privacy-safety-v1']);
    expect(router.state.uri.path, '/rights');
  });

  testWidgets('a guest cannot send a request', (tester) async {
    final world = TestWorld(settings: {..._english, 'guest': true});
    final router = await tester.startApp(world);
    router.go('/lawyers/lawyer-1/request');
    await tester.settle();
    expect(find.text('Sign in to use this'), findsOneWidget);
  });

  testWidgets('request: phone is off by default and a retry reuses its key', (
    tester,
  ) async {
    final world = TestWorld(session: session(), settings: _english);
    world.consultations.nextError = const AppException(AppErrorKind.offline);
    final router = await tester.startApp(world);
    router.go('/lawyers/lawyer-1/request');
    await tester.settle();
    await tester.fill('Describe your problem', 'I need help');
    final send = find.widgetWithText(FilledButton, 'Send request');
    for (var i = 0; i < 2; i++) {
      await tester.scrollUntilVisible(
        send,
        250,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.tap(send);
      await tester.settle();
    }
    final sent = world.consultations.sent;
    expect(sent, hasLength(2));
    expect(sent[0].sharePhone, isFalse);
    expect(sent[0].idempotencyKey, sent[1].idempotencyKey);
    expect(find.text('Open history'), findsOneWidget);
  });

  testWidgets('lawyer accepts without sharing a phone unless chosen', (
    tester,
  ) async {
    final world = TestWorld(
      session: session(
        role: AccountRole.lawyer,
        lawyerStatus: LawyerStatus.verified,
      ),
      settings: _english,
    );
    await tester.startApp(world);
    await tester.tapText('Accept');
    await tester.tap(find.text('Accept').last);
    await tester.settle();
    expect(world.consultations.decisions, [('request-sent', true, false)]);
  });

  testWidgets('client view never shows private case details', (tester) async {
    final world = TestWorld(session: session(), settings: _english);
    final router = await tester.startApp(world);
    router.go('/shared-case/case-1');
    await tester.settle();
    expect(find.text('Sample v. Example'), findsOneWidget);
    expect(find.textContaining('PRIVATE'), findsNothing);
    expect(find.textContaining('Rs'), findsNothing);
  });

  testWidgets('reminders follow the lawyer and stop on sign-out', (
    tester,
  ) async {
    final world = TestWorld(
      session: session(
        role: AccountRole.lawyer,
        lawyerStatus: LawyerStatus.verified,
      ),
      settings: _english,
    );
    await tester.startApp(world);
    expect(world.reminders.scheduled.single.caseId, 'case-1');
    world.reminders.cancelled = 0;
    await tester.tapText('Profile');
    await tester.tapText('Sign out');
    expect(world.reminders.cancelled, 1);
    expect(world.reminders.scheduled, isEmpty);
    expect(find.text('Continue without an account'), findsOneWidget);
  });

  testWidgets('family alert opens a preview and works without location', (
    tester,
  ) async {
    final world = TestWorld(
      settings: {..._english, 'guest': true},
      location: LocationResult.denied,
    );
    final router = await tester.startApp(world);
    expect(world.location.asked, 0, reason: 'location is never read at start');
    router.go('/emergency');
    await tester.settle();
    expect(world.location.asked, 0);
    await tester.fill('Emergency contact', '0300-0000000');
    await tester.tapText('Write the SMS for me');
    expect(find.textContaining('could not be added'), findsOneWidget);
    expect(world.apps.opened, isEmpty);
    await tester.tapText('Open SMS');
    expect(world.apps.opened.single, startsWith('sms 0300-0000000 I need'));
    expect(world.apps.opened.single, isNot(contains('maps')));
  });

  testWidgets('deleting the account needs the checkbox and a confirmation', (
    tester,
  ) async {
    final world = TestWorld(session: session(), settings: _english);
    final router = await tester.startApp(world);
    router.go('/delete-account');
    await tester.settle();
    final button = find.widgetWithText(FilledButton, 'Delete account');
    await tester.ensureVisible(button);
    await tester.tap(button);
    await tester.settle();
    expect(find.byType(AlertDialog), findsNothing);
    await tester.tapText('I understand that this cannot be undone.');
    await tester.tap(button);
    await tester.settle();
    expect(world.auth.calls, isEmpty);
    await tester.tap(
      find.descendant(
        of: find.byType(AlertDialog),
        matching: find.byType(FilledButton),
      ),
    );
    await tester.settle();
    expect(world.auth.calls, ['delete']);
    expect(router.state.uri.path, '/auth');
  });

  testWidgets('admin cannot publish without a reviewer and a date', (
    tester,
  ) async {
    final world = TestWorld(
      session: session(role: AccountRole.admin),
      settings: _english,
    );
    final router = await tester.startApp(world);
    router.go('/admin/articles/10');
    await tester.settle();
    final publish = find.widgetWithText(FilledButton, 'Publish');
    await tester.scrollUntilVisible(
      publish,
      300,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.ensureVisible(publish);
    await tester.settle();
    await tester.tap(publish);
    await tester.settle();
    expect(find.textContaining('reviewer’s name and the'), findsOneWidget);
    expect(world.admin.calls, isEmpty);
  });

  testWidgets('a password reset link opens the new password page', (
    tester,
  ) async {
    final world = TestWorld(session: session(), settings: _english);
    final router = await tester.startApp(world);
    world.auth.recoveries.add(null);
    await tester.settle();
    expect(router.state.uri.path, '/new-password');
  });
}
