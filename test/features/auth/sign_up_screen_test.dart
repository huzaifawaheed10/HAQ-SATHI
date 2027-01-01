import 'dart:async';
import 'dart:ui' show Tristate;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:haqsathi/app/router/route_access.dart';
import 'package:haqsathi/app/widgets/haq_picture.dart';
import 'package:haqsathi/core/theme/app_theme.dart';
import 'package:haqsathi/core/theme/haq_palette.dart';
import 'package:haqsathi/features/auth/data/oauth_attempt_store.dart';
import 'package:haqsathi/features/auth/data/supabase_authentication_repository.dart';
import 'package:haqsathi/features/auth/domain/authentication_failure.dart';
import 'package:haqsathi/features/auth/domain/authentication_repository.dart';
import 'package:haqsathi/features/auth/domain/mobile_number.dart';
import 'package:haqsathi/features/auth/domain/oauth_attempt.dart';
import 'package:haqsathi/features/auth/presentation/authentication_controller.dart';
import 'package:haqsathi/features/auth/presentation/authentication_screen.dart';
import 'package:haqsathi/features/auth/presentation/code_field.dart';
import 'package:haqsathi/l10n/generated/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

import '../../support/app_fonts.dart';
import '../../support/fake_network.dart';
import '../../support/fake_oauth_attempt_store.dart';
import '../../support/fake_phone_sign_in.dart';
import 'authentication_controller_test.dart' show FakeAuthenticationRepository;

const _google = {AuthenticationProvider.google};
const _all = {
  AuthenticationProvider.google,
  AuthenticationProvider.facebook,
  AuthenticationProvider.phone,
};
const _notSetUp = 'Not set up yet. Use Google.';
final _number = MobileNumber.tryParse('300 1234567')!;

class _Auth extends FakeAuthenticationRepository {
  final opened = <AuthenticationProvider>[];

  @override
  Future<void> startSignIn(AuthenticationProvider provider) {
    opened.add(provider);
    return super.startSignIn(provider);
  }
}

void main() {
  setUpAll(loadAppFonts);

  late _Auth auth;
  late FakePhoneSignIn server;
  late FakeNetwork network;
  late FakeOAuthAttemptStore attempts;
  late DateTime now;

  Future<void> start(
    WidgetTester tester, {
    Set<AuthenticationProvider>? ways = _all,
    Locale locale = const Locale('en'),
    Size size = const Size(390, 1200),
    double text = 1,
    bool calm = false,
  }) async {
    now = DateTime.utc(2026, 12, 30, 12);
    auth = _Auth();
    server = FakePhoneSignIn();
    network = FakeNetwork();
    attempts = FakeOAuthAttemptStore();
    addTearDown(auth.events.close);
    tester.view
      ..devicePixelRatio = 1
      ..physicalSize = size;
    addTearDown(tester.view.reset);
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        FakeAccessibilityFeatures(disableAnimations: calm);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authenticationRepositoryProvider.overrideWithValue(auth),
          oauthAttemptStoreProvider.overrideWithValue(attempts),
          oauthClockProvider.overrideWithValue(() => now),
          ...network.overrides,
          ...server.overrides(ways: ways),
        ],
        child: MaterialApp.router(
          theme: AppTheme.light,
          locale: locale,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          builder: (context, child) => MediaQuery.withClampedTextScaling(
            minScaleFactor: text,
            maxScaleFactor: text,
            child: child!,
          ),
          routerConfig: GoRouter(
            routes: [
              GoRoute(
                path: '/',
                builder: (_, _) => const AuthenticationScreen(),
              ),
              for (final path in [
                citizenRightsPath,
                termsPath,
                privacyPolicyPath,
              ])
                GoRoute(
                  path: path,
                  builder: (_, _) => Scaffold(body: Text('STUB $path')),
                ),
            ],
          ),
        ),
      ),
    );
    for (var i = 0; i < 5; i++) {
      await tester.pump(const Duration(milliseconds: 20));
    }
  }

  /// Lets [seconds] pass for the page and for its clock.
  Future<void> wait(WidgetTester tester, int seconds) async {
    for (var i = 0; i < seconds; i++) {
      now = now.add(const Duration(seconds: 1));
      await tester.pump(const Duration(seconds: 1));
    }
  }

  Future<void> press(WidgetTester tester, String label) async {
    await tester.ensureVisible(find.text(label));
    await tester.pump();
    await tester.tap(find.text(label));
    for (var i = 0; i < 8; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
  }

  Finder field(String label) => find.descendant(
    of: find.bySemanticsLabel(RegExp('^${RegExp.escape(label)}')),
    matching: find.byType(TextField),
  );
  final name = find.byType(TextField).first;
  Finder phone() => find.byType(TextField).at(1);
  final code = find.descendant(
    of: find.byType(CodeField),
    matching: find.byType(TextField),
  );

  Future<void> type(WidgetTester tester, Finder field, String text) async {
    await tester.ensureVisible(field);
    await tester.enterText(field, text);
    await tester.pump(const Duration(milliseconds: 100));
  }

  String typed(WidgetTester tester, Finder field) =>
      tester.widget<TextField>(field).controller!.text;

  bool enabled(WidgetTester tester, String key) => tester
      .widget<ButtonStyleButton>(
        find.ancestor(
          of: find.text(key),
          matching: find.byWidgetPredicate((it) => it is ButtonStyleButton),
        ),
      )
      .enabled;

  bool chosen(WidgetTester tester, String role) =>
      tester.getSemantics(find.text(role)).flagsCollection.isSelected ==
      Tristate.isTrue;

  /// How clearly the six boxes are seen.
  double boxes(WidgetTester tester) => tester
      .widget<Opacity>(
        find
            .descendant(
              of: find.byType(CodeField),
              matching: find.byType(Opacity),
            )
            .first,
      )
      .opacity;

  /// Whether [message] is a mistake: it stands in red.
  bool red(WidgetTester tester, String message) =>
      tester.widget<Text>(find.text(message)).style!.color ==
      HaqPalette.of(tester.element(find.text(message))).redText;

  testWidgets('has the parts of the design in its order, and nothing else', (
    tester,
  ) async {
    await start(tester);
    var last = double.negativeInfinity;
    for (final part in [
      find.text('Know your rights.\nReach a verified lawyer.'),
      find.text('اپنے حقوق جانیں، تصدیق شدہ وکیل تک پہنچیں۔'),
      find.text('Citizen'),
      find.text('Full name'),
      find.text('Phone number'),
      find.text('Send code'),
      find.text('Verification code (OTP)'),
      find.byType(CodeField),
      find.text('Continue'),
      find.text('or'),
      find.text('Google'),
      find.textContaining('Already registered?'),
      find.textContaining('By continuing you agree'),
    ]) {
      expect(part, findsOneWidget, reason: '$part');
      final top = tester.getTopLeft(part).dy;
      expect(top, greaterThan(last), reason: '$part');
      last = top;
    }
    for (final role in ['Lawyer', 'Admin']) {
      expect(
        tester.getCenter(find.text(role)).dy,
        moreOrLessEquals(
          tester.getCenter(find.text('Citizen')).dy,
          // The chosen one is pushed in.
          epsilon: 3,
        ),
      );
    }
    expect(
      tester.getCenter(find.text('Facebook')).dy,
      tester.getCenter(find.text('Google')).dy,
    );
    expect(find.byType(TextField), findsNWidgets(3));
    expect(find.text('Why HaqSathi'), findsNothing);
    expect(find.textContaining('Your phone number is shared'), findsNothing);
    expect(find.text(_notSetUp), findsNothing);
  });

  testWidgets('one of the three can be chosen', (tester) async {
    await start(tester);
    expect(chosen(tester, 'Citizen'), isTrue);
    await press(tester, 'Lawyer');
    expect(chosen(tester, 'Lawyer'), isTrue);
    expect(chosen(tester, 'Citizen'), isFalse);
  });

  testWidgets('sends a code, and the next one after a minute', (tester) async {
    await start(tester);
    expect(tester.widget<CodeField>(find.byType(CodeField)).enabled, isFalse);

    await type(tester, phone(), '0300 1234567');
    expect(typed(tester, phone()), '300 1234567');
    await press(tester, 'Send code');

    expect(server.sent, [_number]);
    expect(tester.widget<CodeField>(find.byType(CodeField)).enabled, isTrue);
    expect(tester.widget<TextField>(code).focusNode!.hasFocus, isTrue);
    expect(find.text('The code is on its way by SMS.'), findsOneWidget);
    expect(find.text('1:00'), findsOneWidget);
    expect(enabled(tester, '1:00'), isFalse);
    await wait(tester, 1);
    expect(find.text('0:59'), findsOneWidget);
    await wait(tester, 58);
    expect(find.text('0:01'), findsOneWidget);
    await wait(tester, 1);
    expect(enabled(tester, 'Send again'), isTrue);

    await press(tester, 'Send again');
    expect(server.sent, hasLength(2));
  });

  testWidgets('a number that is none is not sent, and stays', (tester) async {
    await start(tester);
    await type(tester, phone(), '42 1234');
    await press(tester, 'Send code');
    const message = 'Enter a mobile number, for example 300\u00A01234567.';
    expect(red(tester, message), isTrue);
    expect(server.sent, isEmpty);
    expect(typed(tester, phone()), '421 234');

    await type(tester, phone(), '300 1234567');
    expect(find.text(message), findsNothing);
  });

  testWidgets('Continue says what is missing, one after the other', (
    tester,
  ) async {
    await start(tester);
    await press(tester, 'Continue');
    expect(red(tester, 'Enter your name first.'), isTrue);

    await type(tester, name, 'Synthetic Name');
    expect(find.text('Enter your name first.'), findsNothing);
    await press(tester, 'Continue');
    expect(red(tester, 'Enter your phone number first.'), isTrue);

    await type(tester, phone(), '300 1234567');
    await press(tester, 'Continue');
    expect(red(tester, 'Press “Send code” first.'), isTrue);

    await press(tester, 'Send code');
    await type(tester, code, '123');
    await press(tester, 'Continue');
    expect(red(tester, 'Enter the 6 digits of the code.'), isTrue);

    expect(server.tried, isEmpty);
    expect(typed(tester, name), 'Synthetic Name');
    expect(typed(tester, phone()), '300 1234567');
    expect(typed(tester, code), '123');
  });

  testWidgets('Continue brings the keyboard back after Back has closed it', (
    tester,
  ) async {
    await start(tester);
    await press(tester, 'Continue');
    expect(tester.testTextInput.isVisible, isTrue);

    // The field keeps the focus.
    tester.testTextInput.hide();
    await press(tester, 'Continue');
    expect(tester.testTextInput.isVisible, isTrue);
  });

  testWidgets('the right code signs in with the name and the choice', (
    tester,
  ) async {
    await start(tester);
    await press(tester, 'Lawyer');
    await type(tester, name, ' Synthetic Name ');
    await type(tester, phone(), '300 1234567');
    await press(tester, 'Send code');
    await type(tester, code, '123456');
    expect(find.text('Verified ✓'), findsNothing);
    await press(tester, 'Continue');

    expect(server.tried, [(_number, '123456')]);
    expect(attempts.value?.provider, 'phone');
    expect(attempts.value?.intent, RegistrationIntent.lawyer);
    expect(attempts.value?.name, 'Synthetic Name');
    expect(find.text('Verified ✓'), findsOneWidget);
    expect(boxes(tester), 1);
    expect(auth.opened, isEmpty);
  });

  testWidgets('a wrong code is said in red under the boxes, and stays', (
    tester,
  ) async {
    await start(tester);
    await type(tester, name, 'Synthetic Name');
    await type(tester, phone(), '300 1234567');
    await press(tester, 'Send code');
    await type(tester, code, '111111');
    server.signInFails = AuthenticationFailureKind.wrongCode;
    await press(tester, 'Continue');

    const message =
        'This code is wrong or too old. Check it, or send a new one.';
    expect(red(tester, message), isTrue);
    expect(
      tester.getTopLeft(find.text(message)).dy,
      greaterThan(tester.getBottomLeft(find.byType(CodeField)).dy),
    );
    expect(
      tester.getBottomLeft(find.text(message)).dy,
      lessThan(tester.getTopLeft(find.text('Continue')).dy),
    );
    expect(typed(tester, code), '111111');
    expect(find.text('Verified ✓'), findsNothing);

    await type(tester, code, '11111');
    expect(find.text(message), findsNothing);
  });

  testWidgets('the boxes and the line below are seen above the keyboard', (
    tester,
  ) async {
    await start(tester, size: const Size(360, 825));
    await type(tester, name, 'Synthetic Name');
    await type(tester, phone(), '300 1234567');
    await press(tester, 'Send code');
    final page = find.byType(Scrollable).first;
    await tester.drag(page, const Offset(0, 900));
    await tester.pump();
    await tester.showKeyboard(code);
    tester.view.viewInsets = const FakeViewPadding(bottom: 330);
    await tester.pumpAndSettle();
    const edge = 825.0 - 330;
    expect(tester.getBottomLeft(find.byType(CodeField)).dy, lessThan(edge));
    final line = find.text('The code is on its way by SMS.');
    expect(tester.getBottomLeft(line).dy, lessThan(edge));
  });

  testWidgets('while the code is checked nothing else can be pressed', (
    tester,
  ) async {
    await start(tester);
    await type(tester, name, 'Synthetic Name');
    await type(tester, phone(), '300 1234567');
    await press(tester, 'Send code');
    await type(tester, code, '123456');
    server.answer = Completer<void>();
    await press(tester, 'Continue');
    expect(find.text('Checking the code…'), findsOneWidget);
    for (final key in ['Continue', 'Google', 'Facebook']) {
      expect(enabled(tester, key), isFalse, reason: key);
    }
    server.answer!.complete();
    await tester.pump();
    await tester.pump();
    expect(find.text('Verified ✓'), findsOneWidget);
  });

  testWidgets('another number needs another code', (tester) async {
    await start(tester);
    expect(boxes(tester), lessThan(1));
    await type(tester, phone(), '300 1234567');
    await press(tester, 'Send code');
    expect(boxes(tester), 1);
    await type(tester, code, '123');
    await type(tester, phone(), '300 1234568');

    expect(boxes(tester), lessThan(1));
    expect(tester.widget<CodeField>(find.byType(CodeField)).enabled, isFalse);
    expect(find.text('The code is on its way by SMS.'), findsNothing);
    expect(enabled(tester, 'Send code'), isTrue);
    await press(tester, 'Send code');
    expect(server.sent.last, MobileNumber.tryParse('300 1234568'));
    expect(typed(tester, code), isEmpty);
  });

  testWidgets('says at once that phone numbers are not set up yet', (
    tester,
  ) async {
    await start(tester, ways: _google);
    expect(red(tester, _notSetUp), isFalse);
    await type(tester, name, 'Synthetic Name');
    await type(tester, phone(), '300 1234567');
    // There is no use in asking for a code first.
    await press(tester, 'Continue');
    expect(red(tester, _notSetUp), isTrue);
    await type(tester, phone(), '300 1234568');
    expect(red(tester, _notSetUp), isFalse);
    await type(tester, phone(), '300 1234567');
    await press(tester, 'Send code');
    expect(server.sent, isEmpty);
    expect(red(tester, _notSetUp), isTrue);
    expect(typed(tester, phone()), '300 1234567');
  });

  testWidgets('Facebook says so too, and opens no page', (tester) async {
    await start(tester, ways: _google);
    await press(tester, 'Facebook');
    expect(auth.opened, isEmpty);
    // Under the button, and under the boxes.
    final messages = find.text(_notSetUp);
    expect(messages, findsNWidgets(2));
    expect(
      tester.getTopLeft(messages.last).dy,
      greaterThan(tester.getBottomLeft(find.text('Facebook')).dy),
    );
  });

  testWidgets('Facebook opens once it is switched on', (tester) async {
    await start(tester);
    await press(tester, 'Lawyer');
    await press(tester, 'Facebook');
    expect(auth.opened, [AuthenticationProvider.facebook]);
    expect(attempts.value?.provider, 'facebook');
    expect(attempts.value?.intent, RegistrationIntent.lawyer);
  });

  testWidgets('Google never waits for the list of ways', (tester) async {
    await start(tester, ways: null);
    await press(tester, 'Google');
    expect(auth.opened, [AuthenticationProvider.google]);
    // Nobody knows whether this one would open.
    await press(tester, 'Facebook');
    expect(auth.opened, hasLength(1));
    expect(
      find.text('Connection unavailable. Check your connection and try again.'),
      findsOneWidget,
    );
  });

  testWidgets('"Sign in" opens Google while there is nothing else', (
    tester,
  ) async {
    await start(tester, ways: _google);
    await tester.tapOnText(find.textRange.ofSubstring('Sign in'));
    await tester.pump(const Duration(milliseconds: 100));
    expect(auth.opened, [AuthenticationProvider.google]);
    expect(attempts.value?.intent, isNull);
  });

  testWidgets('whoever is registered signs in without a name', (tester) async {
    await start(tester);
    await tester.tapOnText(find.textRange.ofSubstring('Sign in'));
    await tester.pump(const Duration(milliseconds: 100));
    expect(auth.opened, isEmpty);
    expect(find.text('Full name'), findsNothing);
    expect(find.text('Citizen'), findsNothing);

    await type(tester, find.byType(TextField).first, '300 1234567');
    await press(tester, 'Send code');
    await type(tester, code, '123456');
    await press(tester, 'Continue');
    expect(server.tried, [(_number, '123456')]);
    expect(attempts.value?.intent, isNull);
    expect(attempts.value?.name, isNull);
  });

  testWidgets('and gets back to the form for new people', (tester) async {
    await start(tester);
    await tester.tapOnText(find.textRange.ofSubstring('Sign in'));
    await tester.pump(const Duration(milliseconds: 100));
    await tester.tapOnText(find.textRange.ofSubstring('Sign up'));
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('Full name'), findsOneWidget);
  });

  testWidgets('the six boxes are one field, which the SMS can fill in', (
    tester,
  ) async {
    await start(tester);
    await type(tester, phone(), '300 1234567');
    await press(tester, 'Send code');
    final box = tester.widget<TextField>(code);
    expect(box.autofillHints, [AutofillHints.oneTimeCode]);
    expect(box.keyboardType, TextInputType.number);
    expect(box.enableIMEPersonalizedLearning, isFalse);

    // Urdu digits, and more than six of them.
    await type(tester, code, '۱۲۳۴۵۶۷');
    expect(typed(tester, code), '123456');
    for (final digit in ['1', '2', '3', '4', '5', '6']) {
      expect(
        find.descendant(of: find.byType(CodeField), matching: find.text(digit)),
        findsOneWidget,
      );
    }
    final handle = tester.ensureSemantics();
    final node = tester.getSemantics(field('Verification code (OTP)'));
    expect(node.value, '123456');
    expect(node.childrenCount, 0);
    handle.dispose();
    // The keyboard makes room for Continue.
    expect(box.focusNode!.hasFocus, isFalse);
  });

  testWidgets('the headline opens Ask Rights, which needs no account', (
    tester,
  ) async {
    await start(tester);
    await press(tester, 'Know your rights.\nReach a verified lawyer.');
    expect(find.text('STUB $citizenRightsPath'), findsOneWidget);
  });

  testWidgets('the scales move once, or stand still', (tester) async {
    List<String> pictures() => [
      for (final it in tester.widgetList<HaqPicture>(find.byType(HaqPicture)))
        it.name,
    ];
    await start(tester);
    expect(pictures(), ['scales_moving']);
    await tester.pumpWidget(const SizedBox());
    await start(tester, calm: true);
    expect(pictures(), ['scales']);
  });

  for (final (locale, size, text) in const [
    (Locale('en'), Size(320, 640), 1.0),
    (Locale('en'), Size(320, 640), 2.0),
    (Locale('en'), Size(390, 844), 1.3),
    (Locale('ur'), Size(320, 640), 1.0),
    (Locale('ur'), Size(320, 640), 2.0),
    (Locale('ur'), Size(390, 844), 1.0),
  ]) {
    testWidgets('fits ${size.width} dp in ${locale.languageCode} with text '
        '$text', (tester) async {
      await start(tester, locale: locale, size: size, text: text);
      final page = find.byType(Scrollable).first;
      for (var i = 0; i < 6; i++) {
        await tester.drag(page, const Offset(0, -400));
        await tester.pump();
      }
      expect(tester.takeException(), isNull);
      for (final key in tester.widgetList<ButtonStyleButton>(
        find.byWidgetPredicate((it) => it is ButtonStyleButton),
      )) {
        final box = tester.getSize(find.byWidget(key));
        expect(box.height, greaterThanOrEqualTo(48));
        expect(box.width, greaterThanOrEqualTo(48));
      }
    });
  }

  testWidgets('+92 and the number stand on one line', (tester) async {
    for (final locale in const [Locale('en'), Locale('ur')]) {
      for (final text in [1.0, 1.3, 2.0]) {
        await tester.pumpWidget(const SizedBox());
        await start(
          tester,
          locale: locale,
          size: const Size(320, 3000),
          text: text,
        );
        // The example must not need a second line: it would push the number up.
        final empty = tester.getSize(phone()).height;
        await type(tester, phone(), '300 1234567');
        final number = tester.getRect(
          find.descendant(of: phone(), matching: find.byType(EditableText)),
        );
        expect(
          number.center.dy,
          closeTo(tester.getCenter(find.text('+92')).dy, 3),
          reason: '$locale $text',
        );
        expect(tester.getSize(phone()).height, empty);
      }
    }
  });

  testWidgets('in Urdu the number and the code are read from the left', (
    tester,
  ) async {
    await start(tester, locale: const Locale('ur'));
    expect(
      find.text('اپنے حقوق جانیں۔\nتصدیق شدہ وکیل تک پہنچیں۔'),
      findsOneWidget,
    );
    expect(
      find.text('Know your rights. Reach a verified lawyer.'),
      findsOneWidget,
    );
    await type(tester, phone(), '300 1234567');
    expect(
      tester.getCenter(find.text('+92')).dx,
      lessThan(tester.getCenter(find.text('300 1234567')).dx),
    );
    await press(tester, 'کوڈ بھیجیں');
    await type(tester, code, '12');
    expect(
      tester.getCenter(find.text('1')).dx,
      lessThan(tester.getCenter(find.text('2')).dx),
    );
    // Citizen stands at the right.
    expect(
      tester.getCenter(find.text('شہری')).dx,
      greaterThan(tester.getCenter(find.text('وکیل')).dx),
    );
  });
}
