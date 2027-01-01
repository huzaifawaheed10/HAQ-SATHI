import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:haqsathi/core/errors/app_exception.dart';
import 'package:haqsathi/core/l10n_context.dart';
import 'package:haqsathi/core/platform/device_services.dart';
import 'package:haqsathi/core/widgets/haq_widgets.dart';
import 'package:haqsathi/features/admin/domain/admin.dart';
import 'package:haqsathi/features/cases/domain/legal_case.dart';
import 'package:haqsathi/features/discovery/domain/lawyer.dart';
import 'package:haqsathi/features/emergency/domain/family_alert.dart';
import 'package:haqsathi/features/requests/presentation/send_request_screen.dart';
import 'package:haqsathi/features/rights/data/legal_content_repository.dart';
import 'package:haqsathi/features/rights/domain/article_matcher.dart';
import 'package:haqsathi/features/rights/domain/legal_content.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../support/fakes.dart' as sample;

void main() {
  group('rights matcher', () {
    const articles = [sample.article25a, sample.article10];
    List<String> match(String text) => [
      for (final article in matchArticles(text, articles)) article.number,
    ];

    test('matches English and Urdu, including word forms', () {
      expect(match('The POLICE arrested my brother!'), ['10']);
      expect(match('پولیس نے میرے بھائی کو گرفتار کیا'), ['10']);
      expect(match('held for more than 24 hours'), ['10']);
      expect(match('what does article 25A say'), ['25A']);
    });

    test('reads Arabic letter forms typed on other keyboards', () {
      // Arabic yeh and kaf instead of the Urdu letters.
      expect(match('پوليس'), ['10']);
    });

    test('unrelated or empty text gives no answer', () {
      expect(match('my phone screen is broken'), isEmpty);
      expect(match('  !?  '), isEmpty);
    });
  });

  group('published content', () {
    Map<String, Object?> row(String? reviewer) => {
      'article_no': '10',
      'version': 1,
      'title': 'T',
      'official_text': 'O',
      'summary_en': 'E',
      'summary_ur': 'U',
      'reviewer_name': reviewer,
    };
    String source(String? reviewer) => jsonEncode({
      'articles': [row(reviewer)],
      'guide': null,
      'helplines': <Object>[],
    });

    test('never shows an article without a named reviewer', () {
      expect(parseLegalContent(source(null)).articles, isEmpty);
      expect(parseLegalContent(source('  ')).articles, isEmpty);
      expect(parseLegalContent(source('Name')).articles, hasLength(1));
    });

    test('the bundled file is valid', () {
      final bundled = File('assets/content/published.json').readAsStringSync();
      expect(() => parseLegalContent(bundled), returnsNormally);
      expect(bundled, isNot(contains('UNREVIEWED')));
    });

    test('article numbers sort as in the Constitution', () {
      final numbers = ['25A', '9', '10A', '8', '25', '10', '9A']
        ..sort(compareArticleNumbers);
      expect(numbers, ['8', '9', '9A', '10', '10A', '25', '25A']);
    });
  });

  group('money', () {
    test('parses typed rupees to paisa', () {
      expect(parseRupees('2,500'), 250000);
      expect(parseRupees('0.5'), 50);
      expect(parseRupees('10.05'), 1005);
      for (final bad in ['', '-5', '1.234', 'abc', '1e5', '99999999999']) {
        expect(parseRupees(bad), isNull, reason: bad);
      }
    });
    test('formats paisa', () {
      expect(formatRupees(250000), '2,500');
      expect(formatRupees(1005), '10.05');
    });
  });

  group('lawyer search', () {
    const lawyers = [sample.otherLawyer, sample.lawyer];
    List<String> find(
      LawyerFilter filter, {
      ({double latitude, double longitude})? origin,
    }) => [
      for (final item in rankLawyers(lawyers, filter, origin: origin))
        item.lawyer.id,
    ];

    test('filters by city, area, fee, language, text and free cases', () {
      expect(find(const LawyerFilter(city: 'peshawar')), ['lawyer-1']);
      expect(find(const LawyerFilter(areaIds: {1})), ['lawyer-1']);
      expect(find(const LawyerFilter(maxFeePaisa: 100000)), ['lawyer-2']);
      expect(find(const LawyerFilter(languages: {'ps'})), ['lawyer-1']);
      expect(find(const LawyerFilter(query: 'high court')), ['lawyer-1']);
      expect(find(const LawyerFilter(freeOnly: true)), ['lawyer-2']);
      expect(find(const LawyerFilter(experience: {ExperienceBand.from5})), [
        'lawyer-1',
      ]);
    });

    test('sorts by distance and applies the distance limit', () {
      const origin = (latitude: 34.01, longitude: 71.52);
      expect(find(const LawyerFilter(), origin: origin), [
        'lawyer-1',
        'lawyer-2',
      ]);
      expect(find(const LawyerFilter(maxDistanceKm: 25), origin: origin), [
        'lawyer-1',
      ]);
    });

    test('Peshawar to Lahore is about 380 km', () {
      expect(
        distanceKm(cityCentres['peshawar']!, cityCentres['lahore']!),
        closeTo(380, 15),
      );
      for (final city in cityNames) {
        expect(cityCentres, contains(city.toLowerCase()));
      }
    });
  });

  group('family alert', () {
    test('adds the location only when given', () {
      expect(familyAlertText('Help', locationLabel: 'Here'), 'Help');
      expect(
        familyAlertText(
          'Help',
          locationLabel: 'Here',
          location: (latitude: 34.0123456, longitude: 71.5),
        ),
        'Help\nHere: https://maps.google.com/?q=34.01235,71.50000',
      );
    });
    test('accepts usual phone formats only', () {
      expect(isPlausiblePhone('0300-1234567'), isTrue);
      expect(isPlausiblePhone('+92 300 1234567'), isTrue);
      expect(isPlausiblePhone('call me'), isFalse);
      expect(isPlausiblePhone('12'), isFalse);
    });
    test('WhatsApp links use the country code', () {
      expect(ExternalApps.internationalDigits('0300-1234567'), '923001234567');
      expect(
        ExternalApps.internationalDigits('+92 300 1234567'),
        '923001234567',
      );
      expect(ExternalApps.internationalDigits('0092300123'), '92300123');
    });
  });

  group('cases', () {
    test('stages move one step and stop at closed', () {
      var stage = CaseStage.filed;
      final seen = [stage];
      while (stage.next != null) {
        stage = stage.next!;
        seen.add(stage);
      }
      expect(seen, CaseStage.values);
      expect(CaseStage.closed.percent, 100);
    });
    test('the reminder is set before the hearing', () {
      final item = sample.legalCase;
      expect(item.hearingAt!.difference(item.reminderAt!).inMinutes, 1440);
    });
  });

  test('guide text converts both ways and rejects a broken layout', () {
    const text = '# One\na\nb\n# Two\nc';
    expect(guideToText(guideFromText(text)!), text);
    for (final bad in ['', 'no heading', '# only heading', '#\na']) {
      expect(guideFromText(bad), isNull, reason: bad);
    }
  });

  test('request keys are valid random UUIDs', () {
    final format = RegExp(
      r'^[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$',
    );
    final keys = {for (var i = 0; i < 200; i++) randomUuid()};
    expect(keys, hasLength(200));
    expect(keys.every(format.hasMatch), isTrue);
  });

  test('server errors become plain kinds without server details', () {
    AppErrorKind kind(String code) =>
        classifyError(PostgrestException(message: 'secret', code: code));
    expect(kind('42501'), AppErrorKind.permission);
    expect(kind('22023'), AppErrorKind.invalid);
    expect(kind('55000'), AppErrorKind.conflict);
    expect(classifyError(const SocketException('x')), AppErrorKind.offline);
    expect('${AppException(kind('42501'))}', isNot(contains('secret')));
  });

  test('initials skip the Adv. title', () {
    expect(initialsOf('Adv. Sample Lawyer'), 'SL');
    expect(initialsOf(''), '?');
  });

  test('both languages have the same keys', () {
    Set<String> keys(String code) =>
        (jsonDecode(File('lib/l10n/app_$code.arb').readAsStringSync())
                as Map<String, dynamic>)
            .keys
            .where((key) => !key.startsWith('@'))
            .toSet();
    expect(keys('ur'), keys('en'));
  });
}
