import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:haqsathi/app/router/route_access.dart';
import 'package:haqsathi/features/account/data/supabase_consent_repository.dart';
import 'package:haqsathi/features/account/data/supabase_terms_repository.dart';
import 'package:haqsathi/features/account/domain/account_status.dart';
import 'package:haqsathi/features/account/domain/consent_repository.dart';
import 'package:haqsathi/features/account/domain/terms_repository.dart';
import 'package:material_ui/material_ui.dart';

import '../support/app_harness.dart';

const _age =
    'An account is for people aged 18 or older. Anyone may read Ask Rights '
    'and the Emergency Guide.';
const _ageUr =
    'اکاؤنٹ 18 سال یا اس سے زیادہ عمر کے لوگوں کے لیے ہے۔ حقوق کے سوال اور '
    'ہنگامی رہنمائی ہر کوئی پڑھ سکتا ہے۔';

Map<String, Object?> _asset(String name) =>
    jsonDecode(File('assets/content/$name').readAsStringSync())
        as Map<String, Object?>;

String _words(Map<String, Object?> document, String language) => [
  for (final part in document[language]! as List) ...[
    (part as Map)['title'] as String,
    ...(part['paragraphs'] as List).cast<String>(),
  ],
].join('\n');

AccountStatus _account({required bool consent, required bool terms}) =>
    AccountStatus(
      role: AccountRole.citizen,
      isActive: true,
      lawyerStatus: null,
      requiredConsentVersion: reviewedDevelopmentConsentVersion,
      hasCurrentConsent: consent,
      hasAcceptedTerms: terms,
    );

/// What was recorded, in order.
final class _Recorded implements ConsentRepository, TermsRepository {
  final versions = <String>[];
  void Function()? onAccepted;

  @override
  Future<void> accept(String version) async {
    versions.add(version);
    onAccepted?.call();
  }
}

Future<void> _show(WidgetTester tester, Finder finder) => tester
    .scrollUntilVisible(finder, 300, scrollable: find.byType(Scrollable).first);

void main() {
  test('the terms name what is not allowed, in both languages', () {
    final terms = _asset('terms.json');
    expect(terms['version'], reviewedTermsVersion);
    final en = _words(terms, 'en').toLowerCase();
    for (final word in [
      'threats',
      'harassment',
      'hate',
      'sexual',
      'spam',
      'false report',
      'false licence',
      'aged 18 or older',
      'own advice',
      'suspend',
      'block',
    ]) {
      expect(en, contains(word), reason: word);
    }
    expect((terms['ur']! as List).length, (terms['en']! as List).length);
    expect(_words(terms, 'ur'), contains('18'));
  });

  test('the privacy policy says who may have an account, blocks and terms', () {
    final policy = _asset('privacy_policy.json');
    expect(_words(policy, 'en'), contains(_age));
    expect(_words(policy, 'ur'), contains(_ageUr));
    for (final word in ['terms of use', 'block', 'report a citizen']) {
      expect(_words(policy, 'en').toLowerCase(), contains(word), reason: word);
    }
    expect(_words(policy, 'en'), contains('Developer: HaqSathi.'));
    expect(_words(policy, 'en'), contains('[CONTACT EMAIL]'));
  });

  test('the privacy policy says what is kept to recognise somebody again', () {
    final policy = _asset('privacy_policy.json');
    final (en, ur) = (_words(policy, 'en'), _words(policy, 'ur'));
    for (final fact in [
      'suspended citizen deletes the account',
      'had blocked the deleted account',
      'a code of the Google sign-in for 2 years',
      'not from your email address',
      'a secret key that exists only in our database',
      'the reason and the date of the suspension',
      'starts as suspended',
      'an administrator can reinstate',
      'Blocks are put back',
      'a daily task erases',
      'We do not tell them why',
    ]) {
      expect(en, contains(fact), reason: fact);
    }
    for (final fact in [
      'کوڈ 2 سال تک',
      'ای میل پتے سے نہیں',
      'خفیہ کلید',
      'معطل ہی شروع ہوتا ہے',
      'وجہ نہیں بتاتے',
    ]) {
      expect(ur, contains(fact), reason: fact);
    }
    expect((policy['ur']! as List).length, (policy['en']! as List).length);
  });

  testWidgets('the sign-up page says the age and opens the terms', (
    tester,
  ) async {
    final app = await pumpApp(tester, signedIn: false);
    await app.go('/auth');
    expect(find.text(_age), findsOneWidget);
    await _show(tester, find.text('Terms of use'));
    await app.tapText('Terms of use');
    expect(app.path, termsPath);
    expect(find.textContaining('Not yet reviewed by a lawyer'), findsOneWidget);
    expect(find.text('What is not allowed'), findsOneWidget);
  });

  testWidgets(
    'somebody without accepted terms is asked, and they are recorded',
    (tester) async {
      final recorded = _Recorded();
      final app = await pumpApp(
        tester,
        account: _account(consent: true, terms: false),
        overrides: [
          consentRepositoryProvider.overrideWithValue(recorded),
          termsRepositoryProvider.overrideWithValue(recorded),
        ],
      );
      expect(app.path, '/consent');
      await app.go(lawyerDirectoryPath);
      expect(app.path, '/consent');
      expect(find.text('What is not allowed'), findsOneWidget);
      expect(find.text('Privacy & Safety — HaqSathi'), findsNothing);

      recorded.onAccepted = () =>
          app.session.status = _account(consent: true, terms: true);
      await _show(tester, find.text('Accept the terms of use'));
      await app.tapText('Accept the terms of use');
      await app.wait(const Duration(seconds: 1));
      expect(recorded.versions, [reviewedTermsVersion]);
      expect(app.path, lawyerDirectoryPath);
    },
  );

  testWidgets('a new account accepts the privacy text and the terms at once', (
    tester,
  ) async {
    final recorded = _Recorded();
    final app = await pumpApp(
      tester,
      account: _account(consent: false, terms: false),
      overrides: [
        consentRepositoryProvider.overrideWithValue(recorded),
        termsRepositoryProvider.overrideWithValue(recorded),
      ],
    );
    expect(app.path, '/consent');
    expect(find.text('Privacy & Safety — HaqSathi'), findsOneWidget);
    expect(
      find.textContaining('also accepts the terms of use'),
      findsOneWidget,
    );

    await _show(tester, find.text('What is not allowed'));
    recorded.onAccepted = () {
      if (recorded.versions.length == 2) {
        app.session.status = _account(consent: true, terms: true);
      }
    };
    await _show(tester, find.text('Accept and continue'));
    await app.tapText('Accept and continue');
    await app.wait(const Duration(seconds: 1));
    expect(recorded.versions, [
      reviewedDevelopmentConsentVersion,
      reviewedTermsVersion,
    ]);
    expect(app.path, lawyerDirectoryPath);
  });
}
