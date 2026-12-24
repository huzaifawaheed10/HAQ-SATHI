import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:haqsathi/core/platform/external_app.dart';
import 'package:haqsathi/features/phone_sharing/data/supabase_phone_sharing_repository.dart';
import 'package:haqsathi/features/phone_sharing/presentation/phone_sharing_section.dart';
import 'package:material_ui/material_ui.dart';

import '../../support/fake_phone_sharing.dart';
import '../../support/feature_test_harness.dart';
import '../../support/profile_fakes.dart';

void main() {
  late FakeCitizenSession auth;
  setUp(() => auth = FakeCitizenSession());
  tearDown(() => auth.events.close());

  Future<void> pump(
    WidgetTester tester,
    FakePhoneSharing sharing, {
    Future<bool> Function(Uri uri)? openApp,
    bool withLawyer = true,
    Locale locale = const Locale('en'),
    VoidCallback? onEnded,
  }) => pumpFeature(
    tester,
    locale: locale,
    screen: Scaffold(
      body: PhoneSharingSection(
        userId: 'u1',
        requestId: 'r1',
        withLawyer: withLawyer,
        onEnded: onEnded ?? () {},
      ),
    ),
    overrides: [
      ...signedInOverrides(auth),
      phoneSharingRepositoryProvider.overrideWithValue(sharing),
      if (openApp != null) externalAppProvider.overrideWithValue(openApp),
    ],
  );

  bool switchValue(WidgetTester tester) =>
      tester.widget<Switch>(find.byType(Switch)).value;
  bool switchEnabled(WidgetTester tester) =>
      tester.widget<Switch>(find.byType(Switch)).onChanged != null;

  testWidgets('it is off at first and says what sharing means', (tester) async {
    await pump(tester, FakePhoneSharing());

    expect(switchValue(tester), isFalse);
    expect(find.text('Share my phone number with this lawyer'), findsOneWidget);
    expect(
      find.textContaining('The lawyer may have saved it by then.'),
      findsOneWidget,
    );
    expect(find.text("Lawyer's phone number: Not shared"), findsOneWidget);
  });

  testWidgets('a shared number can be called from the phone app', (
    tester,
  ) async {
    final opened = <Uri>[];
    var works = true;
    await pump(
      tester,
      FakePhoneSharing(otherPhone: '+00 000 000323'),
      openApp: (uri) async {
        opened.add(uri);
        return works;
      },
    );

    await tapText(tester, 'Call');
    expect('${opened.single}', 'tel:+00000000323');
    expect(find.textContaining('could not be opened'), findsNothing);

    works = false;
    await tapText(tester, 'Call');
    expect(
      find.text('The phone app could not be opened. Dial the number yourself.'),
      findsOneWidget,
    );
  });

  testWidgets('without a shared number there is nobody to call', (
    tester,
  ) async {
    await pump(tester, FakePhoneSharing());
    expect(find.text('Call'), findsNothing);
  });

  testWidgets('switching it on and off sends one call each', (tester) async {
    final sharing = FakePhoneSharing();
    await pump(tester, sharing);

    await tapText(tester, 'Share my phone number with this lawyer');
    expect(sharing.sent, [true]);
    expect(switchValue(tester), isTrue);

    await tapText(tester, 'Share my phone number with this lawyer');
    expect(sharing.sent, [true, false]);
    expect(switchValue(tester), isFalse);
    expect(find.textContaining('Not changed'), findsNothing);
  });

  testWidgets('the switch waits for the server', (tester) async {
    final answer = Completer<void>();
    final sharing = FakePhoneSharing()..onSend = (_) => answer.future;
    await pump(tester, sharing);

    await tapText(tester, 'Share my phone number with this lawyer');
    expect(switchValue(tester), isFalse);
    expect(switchEnabled(tester), isFalse);
    expect(find.byType(LinearProgressIndicator), findsOneWidget);

    sharing.shares = true;
    answer.complete();
    await settle(tester);
    expect(switchValue(tester), isTrue);
    expect(switchEnabled(tester), isTrue);
  });

  testWidgets('a refusal changes nothing and says so', (tester) async {
    final sharing = FakePhoneSharing()
      ..onSend = (_) async => throw StateError('no');
    await pump(tester, sharing);

    await tapText(tester, 'Share my phone number with this lawyer');

    expect(switchValue(tester), isFalse);
    expect(find.text('Not changed. Please try again.'), findsOneWidget);
    expect(find.textContaining('StateError'), findsNothing);

    sharing.onSend = null;
    await tapText(tester, 'Share my phone number with this lawyer');
    expect(switchValue(tester), isTrue);
    expect(find.text('Not changed. Please try again.'), findsNothing);
  });

  testWidgets('a lost answer is settled by asking the server', (tester) async {
    final sharing = FakePhoneSharing();
    sharing.onSend = (share) async {
      sharing.shares = share;
      throw TimeoutException('synthetic');
    };
    await pump(tester, sharing);

    await tapText(tester, 'Share my phone number with this lawyer');

    expect(switchValue(tester), isTrue);
    expect(find.textContaining('Not changed'), findsNothing);
  });

  testWidgets('when the server cannot be asked, nothing is claimed', (
    tester,
  ) async {
    final sharing = FakePhoneSharing(otherPhone: '+000000323');
    await pump(tester, sharing);
    expect(find.textContaining('+000000323'), findsOneWidget);

    sharing
      ..onLoad = (() async => throw StateError('offline'))
      ..onSend = (_) async => throw StateError('offline');
    await tapText(tester, 'Share my phone number with this lawyer');

    expect(find.byType(Switch), findsNothing);
    expect(find.textContaining('+000000323'), findsNothing);
    expect(
      find.text('Could not confirm whether your number is shared.'),
      findsOneWidget,
    );

    sharing.onLoad = null;
    await tapText(tester, 'Try again');
    expect(switchValue(tester), isFalse);
    expect(find.text('Not changed. Please try again.'), findsOneWidget);
  });

  testWidgets('a state that cannot be loaded can be tried again', (
    tester,
  ) async {
    final sharing = FakePhoneSharing()
      ..onLoad = () async => throw StateError('offline');
    await pump(tester, sharing);

    expect(find.text('Phone sharing could not be loaded.'), findsOneWidget);
    expect(find.byType(Switch), findsNothing);

    sharing.onLoad = null;
    await tapText(tester, 'Try again');
    expect(find.byType(Switch), findsOneWidget);
  });

  testWidgets('without the server part it is not connected yet', (
    tester,
  ) async {
    await pump(tester, FakePhoneSharing(connected: false));

    expect(find.text('Not connected yet'), findsOneWidget);
    expect(find.byType(Switch), findsNothing);
  });

  testWidgets('a request that cannot share offers no switch', (tester) async {
    await pump(tester, FakePhoneSharing(canShare: false));

    expect(find.byType(Switch), findsNothing);
    expect(
      find.text('Phone numbers cannot be shared on this request now.'),
      findsOneWidget,
    );
  });

  testWidgets('ending a request asks first, then reads the list again', (
    tester,
  ) async {
    final sharing = FakePhoneSharing(canEnd: true);
    var ended = 0;
    await pump(tester, sharing, onEnded: () => ended++);

    await tapText(tester, 'End request');
    expect(find.text('End this request?'), findsOneWidget);
    expect(find.textContaining('This cannot be undone.'), findsOneWidget);
    await tapText(tester, 'Cancel');
    expect((sharing.ends, ended), (0, 0));

    await tapText(tester, 'End request');
    await tester.tap(find.widgetWithText(FilledButton, 'End request'));
    await tester.pumpAndSettle();
    expect((sharing.ends, ended), (1, 1));
    expect(find.text('End request'), findsNothing);
    expect(find.textContaining('Not ended'), findsNothing);
  });

  testWidgets('a request that did not end says so', (tester) async {
    final sharing = FakePhoneSharing(canEnd: true)
      ..onEnd = () async => throw StateError('no');
    await pump(tester, sharing);
    await tapText(tester, 'End request');
    await tester.tap(find.widgetWithText(FilledButton, 'End request'));
    await tester.pumpAndSettle();

    expect(find.text('Not ended. Please try again.'), findsOneWidget);
    expect(find.text('End request'), findsOneWidget);
  });

  testWidgets('without an answer it does not say that the request ended', (
    tester,
  ) async {
    final sharing = FakePhoneSharing(canEnd: true);
    sharing.onEnd = () async {
      sharing.onLoad = () async => throw StateError('no');
      throw StateError('no');
    };
    await pump(tester, sharing);
    await tapText(tester, 'End request');
    await tester.tap(find.widgetWithText(FilledButton, 'End request'));
    await tester.pumpAndSettle();

    expect(
      find.text('Could not confirm whether the request has ended.'),
      findsOneWidget,
    );
    expect(find.text('End request'), findsNothing);
  });

  testWidgets('a request with a case cannot be ended here', (tester) async {
    await pump(tester, FakePhoneSharing());
    expect(find.text('End request'), findsNothing);
  });

  testWidgets('without a saved number it points to the profile', (
    tester,
  ) async {
    await pump(tester, FakePhoneSharing(hasPhone: false));

    expect(switchEnabled(tester), isFalse);
    expect(
      find.text('Save your phone number in your profile first.'),
      findsOneWidget,
    );
  });

  testWidgets('the number of the other person keeps its order in Urdu', (
    tester,
  ) async {
    await pump(
      tester,
      FakePhoneSharing(otherPhone: '+00 000 321'),
      withLawyer: false,
      locale: const Locale('ur'),
    );

    final line = tester.state<EditableTextState>(find.byType(EditableText));
    double left(String part) {
      final start = line.textEditingValue.text.indexOf(part);
      return line.renderEditable
          .getBoxesForSelection(
            TextSelection(baseOffset: start, extentOffset: start + part.length),
          )
          .single
          .left;
    }

    expect(left('+00'), lessThan(left('321')));
    // On a line of its own, so that its spaces do not break it in two.
    expect(line.textEditingValue.text, endsWith(':\n\u2068+00 000 321\u2069'));
    expect(find.textContaining('شہری'), findsWidgets);
  });

  testWidgets('coming back to the app asks the server again', (tester) async {
    final sharing = FakePhoneSharing(otherPhone: '+000000323');
    await pump(tester, sharing);
    expect(find.textContaining('+000000323'), findsOneWidget);
    expect(sharing.loads, 1);

    // The other person switches it off in the meantime.
    sharing.otherPhone = null;
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pump();
    expect(find.textContaining('+000000323'), findsNothing);
    await settle(tester);

    expect(sharing.loads, 2);
    expect(find.text("Lawyer's phone number: Not shared"), findsOneWidget);
  });
}
