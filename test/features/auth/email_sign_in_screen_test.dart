import 'package:flutter_test/flutter_test.dart';
import 'package:haqsathi/app/widgets/haq_parts.dart';
import 'package:haqsathi/features/auth/data/supabase_email_sign_in_repository.dart';
import 'package:haqsathi/features/auth/domain/authentication_failure.dart';
import 'package:haqsathi/features/auth/domain/authentication_repository.dart';
import 'package:haqsathi/features/auth/domain/email_sign_in.dart';
import 'package:haqsathi/features/auth/presentation/authentication_controller.dart';
import 'package:haqsathi/features/auth/presentation/authentication_screen.dart';
import 'package:material_ui/material_ui.dart';

import '../../support/design_frames.dart';
import '../../support/fake_email_sign_in.dart';
import '../../support/fake_network.dart';
import '../../support/fake_phone_sign_in.dart';
import '../../support/feature_test_harness.dart';

void main() {
  test('finds typing mistakes in an address', () {
    expect(looksLikeEmail('name@example.com'), isTrue);
    for (final wrong in ['', 'name', 'name@', 'name@example', 'a b@c.de']) {
      expect(looksLikeEmail(wrong), isFalse, reason: wrong);
    }
  });

  group('the page', () {
    late FakeEmailSignIn server;
    setUp(() => server = FakeEmailSignIn());

    Future<void> show(
      WidgetTester tester, {
      Set<AuthenticationProvider> ways = const {AuthenticationProvider.email},
      Widget page = const AuthenticationScreen(),
      DateTime Function()? clock,
      bool online = true,
    }) async {
      await DesignFrame(
        'email',
        page,
        account: null,
        overrides: () => [
          ...(FakeNetwork()..online = online).overrides,
          ...FakePhoneSignIn().overrides(ways: ways),
          emailSignInRepositoryProvider.overrideWithValue(server),
          if (clock != null) oauthClockProvider.overrideWithValue(clock),
        ],
      ).pump(tester, locale: const Locale('en'));
      tester.view
        ..devicePixelRatio = 1
        ..physicalSize = const Size(400, 2000);
      await tester.pump();
    }

    Finder field(String hint) =>
        find.ancestor(of: find.text(hint), matching: find.byType(TextField));
    Future<void> press(WidgetTester tester, String label) async {
      await tester.tap(find.text(label));
      await settle(tester);
    }

    testWidgets('makes an account, and the address can be read', (
      tester,
    ) async {
      await show(tester);
      expect(find.text('Google'), findsNothing);
      await tester.enterText(field('Your name'), 'Synthetic Name');
      final email = field('name@example.com');
      await tester.enterText(email, 'person@example.com');
      expect(tester.widget<TextField>(email).obscureText, isFalse);
      final password = field('At least 8 characters');
      await tester.enterText(password, 'short');
      await press(tester, 'Continue');
      expect(
        find.text('Use at least 8 characters for the password.'),
        findsOneWidget,
      );
      expect(server.made, isEmpty);

      expect(tester.widget<TextField>(password).obscureText, isTrue);
      await tester.tap(find.byTooltip('Show password'));
      await tester.pump();
      expect(tester.widget<TextField>(password).obscureText, isFalse);
      await tester.enterText(password, 'long enough');
      await press(tester, 'Continue');
      expect(server.made.single, ('person@example.com', 'long enough'));
      expect(server.entered, isEmpty);
    });

    testWidgets('says that the address has an account', (tester) async {
      server.fails = AuthenticationFailureKind.emailTaken;
      await show(tester);
      await tester.enterText(field('Your name'), 'Synthetic Name');
      await tester.enterText(field('name@example.com'), 'name@example.com');
      await tester.enterText(field('At least 8 characters'), 'long enough');
      await press(tester, 'Continue');
      expect(
        find.text('This email already has an account. Sign in instead.'),
        findsOneWidget,
      );
    });

    group('forgot password', () {
      const page = ForgotPasswordScreen(email: 'name@example.com');
      var now = DateTime(2027, 1, 2, 9);
      Finder labelled(String label) => find.descendant(
        of: find.widgetWithText(LabeledField, label),
        matching: find.byType(TextField),
      );

      Future<void> save(WidgetTester tester, String code) async {
        await tester.enterText(labelled('Code from the email'), code);
        await tester.enterText(labelled('New password'), 'long enough');
        await press(tester, 'Save password');
      }

      testWidgets('saves it with a code of 8 digits', (tester) async {
        await show(tester, page: page);
        expect(find.text('Save password'), findsNothing);
        await press(tester, 'Send code');
        expect(server.codesSent, ['name@example.com']);
        expect(find.textContaining('If this email has'), findsOneWidget);

        await save(tester, '12345');
        expect(find.textContaining('Enter all digits'), findsOneWidget);
        // Urdu digits, and no more than eight.
        await save(tester, '۱۲۳۴۵۶۷۸۹');
        expect(server.reset.single, (
          'name@example.com',
          '12345678',
          'long enough',
        ));
      });

      testWidgets('sends again after 60 seconds', (tester) async {
        await show(tester, page: page, clock: () => now);
        await press(tester, 'Send code');
        expect(find.text('1:00'), findsOneWidget);
        await press(tester, '1:00');
        expect(server.codesSent, hasLength(1));
        now = now.add(const Duration(seconds: 60));
        await tester.pump(const Duration(seconds: 1));
        await press(tester, 'Send again');
        expect(server.codesSent, hasLength(2));
      });

      testWidgets('tells a wrong code from an old one', (tester) async {
        await show(tester, page: page, clock: () => now);
        await press(tester, 'Send code');
        server.fails = AuthenticationFailureKind.wrongCode;
        await save(tester, '123456');
        expect(find.textContaining('This code is wrong.'), findsOneWidget);
        now = now.add(const Duration(hours: 1));
        await save(tester, '123457');
        expect(find.textContaining('This code is too old.'), findsOneWidget);
      });

      testWidgets('says that there is no internet', (tester) async {
        await show(tester, page: page, online: false);
        await press(tester, 'Send code');
        expect(find.textContaining('Connection unavailable'), findsOneWidget);
        expect(server.codesSent, isEmpty);
      });
    });

    testWidgets('email or phone can be chosen where both are on', (
      tester,
    ) async {
      await show(tester, ways: AuthenticationProvider.values.toSet());
      expect(find.text('Send code'), findsNothing);
      await press(tester, 'Phone number');
      expect(find.text('Send code'), findsOneWidget);
      expect(field('name@example.com'), findsNothing);
      expect(find.text('Google'), findsOneWidget);
    });
  });
}
