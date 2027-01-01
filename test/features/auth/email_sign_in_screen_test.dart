import 'package:flutter_test/flutter_test.dart';
import 'package:haqsathi/features/auth/data/supabase_email_sign_in_repository.dart';
import 'package:haqsathi/features/auth/domain/authentication_failure.dart';
import 'package:haqsathi/features/auth/domain/authentication_repository.dart';
import 'package:haqsathi/features/auth/domain/email_sign_in.dart';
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
    }) async {
      await DesignFrame(
        'email',
        const AuthenticationScreen(),
        account: null,
        overrides: () => [
          ...FakeNetwork().overrides,
          ...FakePhoneSignIn().overrides(ways: ways),
          emailSignInRepositoryProvider.overrideWithValue(server),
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
