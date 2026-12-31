import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:haqsathi/app/router/route_access.dart';
import 'package:haqsathi/core/platform/external_app.dart';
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
  });

  test('the privacy policy says what the app stores and reads now', () {
    final policy = _asset('privacy_policy.json');
    final (en, ur) = (_words(policy, 'en'), _words(policy, 'ur'));
    for (final (fact, urdu) in [
      ('we also save the questions you ask', 'پوچھے گئے سوال بھی محفوظ'),
      ('We count for each day how many questions', 'ہر دن کتنے سوال'),
      ('rate the lawyer once', 'ایک بار ریٹنگ'),
      ('does not show who rated', 'کس نے ریٹنگ دی'),
      ('photo of the bar card', 'بار کارڈ کی تصویر'),
      ('voice note of up to one minute', 'ایک منٹ تک کا صوتی پیغام'),
      ('who reviewed a legal text and when', 'جائزہ کس نے'),
      ('Your location is read only after you tap', 'صرف آپ کے دبانے پر'),
      ('It stays on the phone and is not saved', 'فون پر رہتا ہے'),
      ('Microphone: only while a lawyer records', 'مائیکروفون: صرف'),
      ('the speech app of your phone', 'فون کی آواز پہچاننے والی ایپ'),
      ('keeps no copy', 'کوئی نقل نہیں رکھتی'),
      ('the filters you used last', 'آخری فلٹر'),
      (
        'You sign in with Google, with Facebook or with your phone number',
        'آپ گوگل، فیس بک یا اپنے فون نمبر سے سائن ان کرتے ہیں',
      ),
      ('it sends a code by SMS', 'ایس ایم ایس سے ایک کوڈ بھیجتی ہے'),
      ('also when the code was never typed', 'کوڈ کبھی نہ لکھا گیا ہو'),
      ('Nobody else in the app sees this number', 'کسی اور کو نظر نہیں آتا'),
      ('an SMS company gets your number', 'ایس ایم ایس کمپنی کو ملتا ہے'),
    ]) {
      expect(en, contains(fact), reason: fact);
      expect(ur, contains(urdu), reason: fact);
    }
    for (final text in [en, ur]) {
      expect(text, isNot(contains('CONTACT EMAIL')));
      expect(text, contains('(https://github.com/huzaifawaheed10/HAQ-SATHI)'));
    }
    // What is no longer true.
    expect(en, isNot(contains('article is opened')));
    expect(en, isNot(contains('are not saved. We do not store')));
  });

  testWidgets('the contact in the privacy policy opens the project page', (
    tester,
  ) async {
    final opened = <Uri>[];
    var works = true;
    final app = await pumpApp(
      tester,
      signedIn: false,
      overrides: [
        externalAppProvider.overrideWithValue((uri) async {
          opened.add(uri);
          return works;
        }),
      ],
    );
    await app.go(privacyPolicyPath);
    const page = 'https://github.com/huzaifawaheed10/HAQ-SATHI';
    // The address itself is not part of the text.
    expect(find.textContaining('github.com'), findsNothing);
    await tester.scrollUntilVisible(
      find.textContaining('the GitHub page of the project'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    await app.tapLink('the GitHub page of the project');
    expect(opened, [Uri.parse(page)]);

    // Without a browser it can be read.
    works = false;
    await app.tapLink('the GitHub page of the project');
    expect(find.text(page), findsOneWidget);
  });

  test('the privacy policy says what is kept to recognise somebody again', () {
    final policy = _asset('privacy_policy.json');
    final (en, ur) = (_words(policy, 'en'), _words(policy, 'ur'));
    for (final fact in [
      'suspended citizen deletes the account',
      'had blocked the deleted account',
      'a mark made from the sign-in for 2 years',
      'the number that Google or Facebook gives your account',
      'the phone number you signed in with',
      'never from your email address',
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
      'نشان 2 سال تک',
      'گوگل یا فیس بک آپ کے اکاؤنٹ کو دیتا ہے',
      'اس فون نمبر سے جس سے آپ نے سائن ان کیا',
      'ای میل پتے سے کبھی نہیں',
      'خفیہ کلید',
      'معطل ہی شروع ہوتا ہے',
      'وجہ نہیں بتاتے',
    ]) {
      expect(ur, contains(fact), reason: fact);
    }
    expect((policy['ur']! as List).length, (policy['en']! as List).length);
  });

  testWidgets('the sign-up page opens the terms, which say the age', (
    tester,
  ) async {
    final app = await pumpApp(tester, signedIn: false);
    await app.go('/auth');
    await app.tapLink('terms');
    expect(app.path, termsPath);
    expect(find.text(_age), findsOneWidget);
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
      // Only the terms are asked for, and the page opens them.
      expect(find.textContaining('privacy text'), findsNothing);
      await app.tapLink('terms of use');
      expect(find.text('What is not allowed'), findsOneWidget);
      await app.back();

      recorded.onAccepted = () =>
          app.session.status = _account(consent: true, terms: true);
      await app.tapText('I Understand & Enter');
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
    expect(
      find.text(
        'By entering you accept the full privacy text and the terms of use.',
        findRichText: true,
      ),
      findsOneWidget,
    );
    recorded.onAccepted = () {
      if (recorded.versions.length == 2) {
        app.session.status = _account(consent: true, terms: true);
      }
    };
    await app.tapText('I Understand & Enter');
    await app.wait(const Duration(seconds: 1));
    expect(recorded.versions, [
      reviewedDevelopmentConsentVersion,
      reviewedTermsVersion,
    ]);
    expect(app.path, lawyerDirectoryPath);
  });
}
