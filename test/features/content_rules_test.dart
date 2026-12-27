import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:haqsathi/app/router/route_access.dart';
import 'package:haqsathi/core/platform/external_app.dart';
import 'package:material_ui/material_ui.dart';

import '../support/app_harness.dart';

const _constitution =
    'https://www.pakp.gov.pk/wp-content/uploads/2024/07/CoP27thA.pdf';
const _line =
    'HaqSathi is not a government app. It gives legal information, not legal advice.';

void main() {
  Future<(RunningApp, List<Uri>)> start(
    WidgetTester tester,
    String path, {
    bool signedIn = false,
  }) async {
    final opened = <Uri>[];
    final app = await pumpApp(
      tester,
      signedIn: signedIn,
      overrides: [
        externalAppProvider.overrideWithValue((uri) async {
          opened.add(uri);
          return true;
        }),
      ],
    );
    await app.go(path);
    return (app, opened);
  }

  Future<void> find_(WidgetTester tester, Finder finder) =>
      tester.scrollUntilVisible(
        finder,
        300,
        scrollable: find.byType(Scrollable).first,
      );

  for (final (name, path) in [
    ('the start page', '/'),
    ('Ask Rights', citizenRightsPath),
    ('the Emergency Guide', citizenEmergencyPath),
  ]) {
    testWidgets('$name says it is not a government app, with sources', (
      tester,
    ) async {
      final (app, opened) = await start(tester, path);
      await find_(tester, find.text(_line));
      expect(find.text(_line), findsOneWidget);

      await find_(tester, find.text('Official Constitution (PDF)'));
      await app.tapText('Official Constitution (PDF)');
      expect(opened.single.toString(), _constitution);

      await find_(tester, find.text('Helpline sources'));
      await app.tapText('Helpline sources');
      await app.tapText('Islamabad Police');
      expect(opened.last.host, 'www.islamabadpolice.gov.pk');
      expect(find.text('Ministry of Human Rights'), findsOneWidget);
    });
  }

  testWidgets('the sign-up page links the privacy policy, marked as a draft', (
    tester,
  ) async {
    final (app, _) = await start(tester, '/auth');
    await find_(tester, find.text('Privacy policy'));
    await app.tapText('Privacy policy');
    expect(app.path, privacyPolicyPath);
    expect(find.textContaining('Draft for legal review'), findsOneWidget);
    expect(find.text('What HaqSathi is'), findsOneWidget);

    await app.back();
    expect(app.path, isNot(privacyPolicyPath));
  });

  testWidgets('the profile links it too', (tester) async {
    final (app, _) = await start(tester, citizenProfilePath, signedIn: true);
    await find_(tester, find.text('Privacy policy'));
    await app.tapText('Privacy policy');
    expect(app.path, privacyPolicyPath);
  });

  group('the web pages', () {
    String page(String name) => File('docs/web/$name').readAsStringSync();

    test('the privacy page holds the text the app shows', () {
      final policy = jsonDecode(
        File('assets/content/privacy_policy.json').readAsStringSync(),
      ) as Map<String, Object?>;
      final html = page('privacy.html');
      for (final language in ['en', 'ur']) {
        for (final part in policy[language]! as List) {
          final section = part as Map<String, Object?>;
          for (final text in [
            section['title'] as String,
            ...(section['paragraphs'] as List).cast<String>(),
          ]) {
            expect(html, contains(const HtmlEscape().convert(text)));
          }
        }
      }
    });

    test('deletion and contact use the placeholder, never an address', () {
      for (final name in [
        'privacy.html',
        'delete-account.html',
        'contact.html',
      ]) {
        expect(page(name), contains('[CONTACT EMAIL]'), reason: name);
        expect(page(name), isNot(contains('@gmail')), reason: name);
      }
    });
  });
}
