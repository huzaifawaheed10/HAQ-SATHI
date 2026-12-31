import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:haqsathi/app/widgets/haq_controls.dart';
import 'package:haqsathi/app/widgets/haq_parts.dart';
import 'package:haqsathi/core/platform/external_app.dart';
import 'package:haqsathi/features/phone_sharing/data/supabase_phone_sharing_repository.dart';
import 'package:haqsathi/features/phone_sharing/presentation/request_contact.dart';
import 'package:material_ui/material_ui.dart';

import '../../support/app_actions.dart' show tapLink;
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
      body: RequestContact(
        userId: 'u1',
        requestId: 'r1',
        withLawyer: withLawyer,
        onEnded: onEnded ?? () {},
        builder: (_, menu, contact) =>
            Column(children: [if (menu.isNotEmpty) HaqMenu(menu), contact]),
      ),
    ),
    overrides: [
      ...signedInOverrides(auth),
      phoneSharingRepositoryProvider.overrideWithValue(sharing),
      if (openApp != null) externalAppProvider.overrideWithValue(openApp),
    ],
  );

  /// Shares the own number, and says yes to the question.
  Future<void> share(WidgetTester tester) async {
    await chooseFromMenu(tester, 'Share my phone number');
    await tester.tap(find.text('Share'));
    await waitForMotion(tester);
  }

  const share_ = 'Share my phone number';
  const stop = 'Stop sharing my phone number';

  testWidgets('a number that is not shared gives no buttons', (tester) async {
    await pump(tester, FakePhoneSharing());

    expect(
      find.text('The lawyer has not shared a phone number yet.'),
      findsOneWidget,
    );
    expect(find.text('Call Lawyer'), findsNothing);
    expect(find.text('WhatsApp'), findsNothing);
  });

  testWidgets('a shared number can be called and written to', (tester) async {
    final opened = <String>[];
    var works = true;
    await pump(
      tester,
      FakePhoneSharing(otherPhone: '0300 0000323'),
      openApp: (uri) async {
        opened.add('$uri');
        return works;
      },
    );

    await tapText(tester, 'Call Lawyer');
    await tapText(tester, 'WhatsApp');
    expect(opened, ['tel:03000000323', 'https://wa.me/923000000323']);
    expect(find.textContaining('could not be opened'), findsNothing);

    works = false;
    await tapText(tester, 'Call Lawyer');
    expect(
      find.text(
        'The phone app could not be opened. '
        'Dial \u20680300 0000323\u2069 yourself.',
      ),
      findsOneWidget,
    );
    await tapText(tester, 'WhatsApp');
    expect(find.text('WhatsApp could not be opened.'), findsOneWidget);
  });

  testWidgets('a number that has no WhatsApp can only be called', (
    tester,
  ) async {
    await pump(tester, FakePhoneSharing(otherPhone: '1099'));
    expect(find.text('Call Lawyer'), findsOneWidget);
    expect(find.text('WhatsApp'), findsNothing);
  });

  testWidgets('sharing the own number asks first, and stopping does not', (
    tester,
  ) async {
    final sharing = FakePhoneSharing();
    await pump(tester, sharing);

    await chooseFromMenu(tester, share_);
    expect(find.text('Share your phone number?'), findsOneWidget);
    expect(
      find.textContaining('The lawyer may have saved it by then.'),
      findsOneWidget,
    );
    await tester.tap(find.text('Cancel'));
    await waitForMotion(tester);
    expect(sharing.sent, isEmpty);

    await share(tester);
    expect(sharing.sent, [true]);

    await chooseFromMenu(tester, stop);
    expect(sharing.sent, [true, false]);
    expect(find.textContaining('Not changed'), findsNothing);
    await openMenu(tester);
    expect(find.text(share_), findsOneWidget);
  });

  testWidgets('it waits for the server', (tester) async {
    final answer = Completer<void>();
    final sharing = FakePhoneSharing()..onSend = (_) => answer.future;
    await pump(tester, sharing);

    await share(tester);
    expect(find.byType(LinearProgressIndicator), findsOneWidget);
    expect(find.byType(HaqMenu), findsNothing);

    sharing.shares = true;
    answer.complete();
    await waitForMotion(tester);
    await openMenu(tester);
    expect(find.text(stop), findsOneWidget);
  });

  testWidgets('a refusal changes nothing and says so', (tester) async {
    final sharing = FakePhoneSharing()
      ..onSend = (_) async => throw StateError('no');
    await pump(tester, sharing);

    await share(tester);
    expect(find.text('Not changed. Please try again.'), findsOneWidget);
    expect(find.textContaining('StateError'), findsNothing);

    sharing.onSend = null;
    await share(tester);
    expect(sharing.shares, isTrue);
    expect(find.text('Not changed. Please try again.'), findsNothing);
  });

  testWidgets('a lost answer is settled by asking the server', (tester) async {
    final sharing = FakePhoneSharing();
    sharing.onSend = (share) async {
      sharing.shares = share;
      throw TimeoutException('synthetic');
    };
    await pump(tester, sharing);

    await share(tester);

    expect(find.textContaining('Not changed'), findsNothing);
    await openMenu(tester);
    expect(find.text(stop), findsOneWidget);
  });

  testWidgets('when the server cannot be asked, nothing is claimed', (
    tester,
  ) async {
    final sharing = FakePhoneSharing(otherPhone: '+000000323');
    await pump(tester, sharing);
    expect(find.text('Call Lawyer'), findsOneWidget);

    sharing
      ..onLoad = (() async => throw StateError('offline'))
      ..onSend = (_) async => throw StateError('offline');
    await share(tester);

    expect(find.byType(HaqMenu), findsNothing);
    expect(find.text('Call Lawyer'), findsNothing);
    expect(
      find.text('Could not confirm whether your number is shared.'),
      findsOneWidget,
    );

    sharing.onLoad = null;
    await tapText(tester, 'Try again');
    expect(find.text('Call Lawyer'), findsOneWidget);
    expect(find.text('Not changed. Please try again.'), findsOneWidget);
  });

  testWidgets('a state that cannot be loaded can be tried again', (
    tester,
  ) async {
    final sharing = FakePhoneSharing()
      ..onLoad = () async => throw StateError('offline');
    await pump(tester, sharing);

    expect(find.text('Phone sharing could not be loaded.'), findsOneWidget);
    expect(find.byType(HaqMenu), findsNothing);

    sharing.onLoad = null;
    await tapText(tester, 'Try again');
    expect(find.byType(HaqMenu), findsOneWidget);
  });

  testWidgets('a request that cannot share offers nothing', (tester) async {
    await pump(tester, FakePhoneSharing(canShare: false));

    expect(find.byType(HaqMenu), findsNothing);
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

    await chooseFromMenu(tester, 'End request');
    expect(find.text('End this request?'), findsOneWidget);
    expect(find.textContaining('This cannot be undone.'), findsOneWidget);
    await tester.tap(find.text('Cancel'));
    await waitForMotion(tester);
    expect((sharing.ends, ended), (0, 0));

    await chooseFromMenu(tester, 'End request');
    await tester.tap(find.widgetWithText(FilledButton, 'End request'));
    await waitForMotion(tester);
    expect((sharing.ends, ended), (1, 1));
    expect(find.textContaining('Not ended'), findsNothing);
    await openMenu(tester);
    expect(find.text('End request'), findsNothing);
  });

  testWidgets('a request that did not end says so', (tester) async {
    final sharing = FakePhoneSharing(canEnd: true)
      ..onEnd = () async => throw StateError('no');
    await pump(tester, sharing);
    await chooseFromMenu(tester, 'End request');
    await tester.tap(find.widgetWithText(FilledButton, 'End request'));
    await waitForMotion(tester);

    expect(find.text('Not ended. Please try again.'), findsOneWidget);
    await openMenu(tester);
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
    await chooseFromMenu(tester, 'End request');
    await tester.tap(find.widgetWithText(FilledButton, 'End request'));
    await waitForMotion(tester);

    expect(
      find.text('Could not confirm whether the request has ended.'),
      findsOneWidget,
    );
    expect(find.byType(HaqMenu), findsNothing);
  });

  testWidgets('a request with a case cannot be ended here', (tester) async {
    await pump(tester, FakePhoneSharing());
    await openMenu(tester);
    expect(find.text('End request'), findsNothing);
  });

  testWidgets('without a saved number it points to the profile', (
    tester,
  ) async {
    await pump(tester, FakePhoneSharing(hasPhone: false));

    await openMenu(tester);
    expect(find.text(share_), findsNothing);
    await tester.tap(find.text('Add my phone number'));
    await waitForMotion(tester);
    await waitForMotion(tester);
    expect(find.text('STUB /citizen/profile?field=phone'), findsOneWidget);
  });

  group('for the lawyer', () {
    bool? switchValue(WidgetTester tester) =>
        tester.widget<HaqSwitch>(find.byType(HaqSwitch)).value;

    testWidgets('sharing is a switch on the card, off at first', (
      tester,
    ) async {
      final sharing = FakePhoneSharing();
      await pump(tester, sharing, withLawyer: false);
      expect(
        find.text('The citizen has not shared a phone number yet.'),
        findsOneWidget,
      );
      expect(switchValue(tester), isFalse);

      await tapText(tester, 'Share my phone number with this citizen');
      await waitForMotion(tester);
      expect(
        find.textContaining('Only this citizen can see it'),
        findsOneWidget,
      );
      await tester.tap(find.text('Share'));
      await waitForMotion(tester);
      expect(sharing.sent, [true]);
      expect(switchValue(tester), isTrue);

      await tapText(tester, 'Share my phone number with this citizen');
      expect(sharing.sent, [true, false]);
      expect(switchValue(tester), isFalse);
    });

    testWidgets('without a saved number the switch stays off', (tester) async {
      await pump(tester, FakePhoneSharing(hasPhone: false), withLawyer: false);

      expect(tester.widget<HaqSwitch>(find.byType(HaqSwitch)).enabled, isFalse);
      await tapLink(tester, 'Save your phone number');
      await waitForMotion(tester);
      expect(find.text('STUB /lawyer/profile?field=phone'), findsOneWidget);
    });

    testWidgets('a shared number of the citizen can be called', (tester) async {
      final opened = <Uri>[];
      await pump(
        tester,
        FakePhoneSharing(otherPhone: '+92 300 0000321'),
        withLawyer: false,
        openApp: (uri) async {
          opened.add(uri);
          return true;
        },
      );
      await tapText(tester, 'Call');
      await tapText(tester, 'WhatsApp');
      expect(opened.map((uri) => uri.scheme), ['tel', 'https']);
    });
  });

  testWidgets('coming back to the app asks the server again', (tester) async {
    final sharing = FakePhoneSharing(otherPhone: '+000000323');
    await pump(tester, sharing);
    expect(find.text('Call Lawyer'), findsOneWidget);
    expect(sharing.loads, 1);

    // The other person switches it off in the meantime.
    sharing.otherPhone = null;
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pump();
    expect(find.text('Call Lawyer'), findsNothing);
    await settle(tester);

    expect(sharing.loads, 2);
    expect(
      find.text('The lawyer has not shared a phone number yet.'),
      findsOneWidget,
    );
  });
}
