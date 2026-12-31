import 'package:flutter_test/flutter_test.dart';
import 'package:haqsathi/app/router/route_access.dart';
import 'package:haqsathi/app/widgets/profile_button.dart';
import 'package:haqsathi/features/notices/data/supabase_notices_repository.dart';
import 'package:haqsathi/features/notices/domain/notice.dart';
import 'package:material_ui/material_ui.dart';

import '../../support/app_fonts.dart';
import '../../support/app_harness.dart';
import '../../support/design_frames.dart' show administrator, verifiedLawyer;
import '../../support/fake_notices.dart';

/// The way to My Profile that stands on every page with the four tabs.
void main() {
  setUpAll(loadAppFonts);

  final button = find.byType(ProfileButton);
  final medal = find.byKey(ProfileButton.medal);

  void phone(WidgetTester tester, {double width = 390}) {
    tester.view.physicalSize = Size(width, 3200);
    addTearDown(tester.view.reset);
  }

  const pages = [
    citizenRightsPath,
    citizenEmergencyPath,
    lawyerDirectoryPath,
    citizenHistoryPath,
    nearbyLawyersPath,
    '$lawyerDirectoryPath/l1',
    '$lawyerDirectoryPath/l1/request',
    '$lawyerDirectoryPath/l1/report',
    '$citizenRequestSentPath?lawyer=Synthetic&purpose=consultation',
    citizenNoticesPath,
  ];

  for (final language in ['en', 'ur']) {
    testWidgets('stands at the same place on every page, in $language', (
      tester,
    ) async {
      final app = await pumpApp(tester);
      phone(tester);
      await app.chooseLanguage(language);
      for (final page in pages) {
        await app.go(page);
        expect(medal, findsOneWidget, reason: page);
        expect(
          tester.getRect(medal),
          language == 'en'
              ? const Rect.fromLTWH(390 - 20 - 44, 16, 44, 44)
              : const Rect.fromLTWH(20, 16, 44, 44),
          reason: page,
        );
        expect(
          tester.getSize(
            find.descendant(of: button, matching: find.byType(InkWell)),
          ),
          const Size(48, 48),
          reason: page,
        );
      }
    });
  }

  testWidgets('opens My Profile, which has an arrow back and no tab', (
    tester,
  ) async {
    final app = await pumpApp(tester);
    phone(tester);
    for (final page in [citizenRightsPath, citizenHistoryPath]) {
      await app.go(page);
      await app.tap(button);
      expect(app.path, citizenProfilePath);
      expect(find.byType(BackButton), findsOneWidget);
      // It does not lead to itself.
      expect(medal, findsNothing);
      final bar = tester.widget<NavigationBar>(find.byType(NavigationBar));
      final theme = NavigationBarTheme.of(tester.element(find.byWidget(bar)));
      expect(theme.indicatorColor, Colors.transparent);

      await app.tap(find.byType(BackButton));
      expect(app.path, page);
    }
  });

  testWidgets('says how many notices are new', (tester) async {
    final app = await pumpApp(
      tester,
      overrides: [
        noticesRepositoryProvider.overrideWithValue(
          FakeNotices([
            newNotice('n1', NoticeKind.values.first),
            newNotice('n2', NoticeKind.values.last),
            Notice(id: 'n3', kind: null, at: DateTime(2026, 12, 30)),
          ]),
        ),
      ],
    );
    phone(tester);
    await app.go(citizenRightsPath);
    expect(
      find.descendant(of: button, matching: find.text('2')),
      findsOneWidget,
    );
    expect(
      tester.getSemantics(find.bySemanticsLabel('My Profile, 2 new')),
      isSemantics(
        label: 'My Profile, 2 new',
        isButton: true,
        hasTapAction: true,
      ),
    );
  });

  testWidgets('without new ones there is no number', (tester) async {
    final app = await pumpApp(
      tester,
      overrides: [noticesRepositoryProvider.overrideWithValue(FakeNotices([]))],
    );
    phone(tester);
    await app.go(citizenRightsPath);
    expect(
      find.descendant(of: button, matching: find.byType(Text)),
      findsNothing,
    );
    expect(find.bySemanticsLabel('My Profile'), findsOneWidget);
  });

  testWidgets('leads a guest to sign up, and Back returns', (tester) async {
    final app = await pumpApp(tester, signedIn: false);
    phone(tester);
    await app.go(citizenRightsPath);
    await app.tap(button);
    expect(app.path, '/auth');
    expect(find.text('Google'), findsOneWidget);
    await app.back();
    expect(app.path, citizenRightsPath);
    expect(app.closed, 0);
  });

  testWidgets('a guest who signs in there gets into the app', (tester) async {
    final app = await pumpApp(tester, signedIn: false);
    phone(tester);
    await app.go(citizenRightsPath);
    await app.tap(button);
    app.session.signedIn = true;
    app.session.switchTo('first');
    await app.wait(const Duration(seconds: 1));
    expect(find.text('Google'), findsNothing);
    expect(app.path, isNot('/auth'));
  });

  for (final (who, account) in [
    ('a lawyer', verifiedLawyer),
    ('an administrator', administrator),
  ]) {
    testWidgets('$who who reads the rights has none', (tester) async {
      final app = await pumpApp(tester, account: account);
      phone(tester);
      await app.go(citizenRightsPath);
      expect(medal, findsNothing);
      // The language stands at the edge of the page.
      expect(
        tester.getTopRight(find.text('اردو')).dx,
        greaterThan(390 - 20 - 24),
      );
    });
  }

  testWidgets('goes down when it is pressed', (tester) async {
    final app = await pumpApp(tester);
    phone(tester);
    await app.go(citizenRightsPath);
    final top = tester.getTopLeft(medal).dy;
    final press = await tester.startGesture(tester.getCenter(button));
    await tester.pump(const Duration(milliseconds: 200));
    await tester.pump(const Duration(milliseconds: 200));
    expect(tester.getTopLeft(medal).dy, top + 3);
    await press.cancel();
    await tester.pump(const Duration(milliseconds: 200));
    await tester.pump(const Duration(milliseconds: 200));
    expect(tester.getTopLeft(medal).dy, top);
  });
}
