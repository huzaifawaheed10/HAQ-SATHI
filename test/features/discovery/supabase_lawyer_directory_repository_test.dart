import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:haqsathi/features/discovery/data/supabase_lawyer_directory_repository.dart';
import 'package:haqsathi/features/discovery/domain/lawyer_directory.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../support/requested_order.dart';

void main() {
  test('fee filter converts whole rupees in English and Urdu digits', () {
    expect(directoryFeePaisa('0'), 0);
    expect(directoryFeePaisa('۱۵۰۰'), 150000);
    expect(directoryFeePaisa('١٥٠٠'), 150000);
    expect(directoryFeePaisa('-1'), isNull);
    expect(directoryFeePaisa('1.5'), isNull);
    expect(directoryFeePaisa('1000000000'), isNull);
  });
  late HttpServer server;
  late SupabaseClient client;
  late SupabaseLawyerDirectoryRepository repo;
  late List<Map<String, dynamic>> rows;
  late List<Uri> requests;

  /// Can set [rows] for a request before it is answered.
  void Function(HttpRequest request)? before;
  final category = {'id': 1, 'name_en': 'Family', 'name_ur': 'خاندانی'};

  /// Every practice area, as the table holds them.
  late List<Map<String, dynamic>> areas;
  Map<String, dynamic> row(String id) => {
    'user_id': id,
    'display_name': 'Synthetic',
    'city': 'Test City',
    'experience_years': 5,
    'consultation_fee_paisa': 125050,
    'accepts_pro_bono': false,
    'is_listed': true,
    'available': true,
    'lawyer_practice_areas': [
      {'practice_area_id': 1, 'practice_areas': category},
    ],
    'lawyer_languages': [
      {'language_code': 'en'},
    ],
  };

  setUp(() async {
    rows = [row('other')];
    areas = [category];
    requests = [];
    before = null;
    server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    server.listen((request) async {
      requests.add(request.uri);
      expect(request.method, 'GET');
      if (!request.uri.path.endsWith('/practice_areas')) before?.call(request);
      request.response.headers.contentType = ContentType.json;
      request.response.write(
        jsonEncode(
          request.uri.path.endsWith('/practice_areas')
              ? inRequestedOrder(request.uri, areas)
              : rows,
        ),
      );
      await request.response.close();
    });
    client = SupabaseClient(
      'http://127.0.0.1:${server.port}',
      'synthetic',
      authOptions: const AuthClientOptions(autoRefreshToken: false),
    );
    await client.auth.recoverSession(
      jsonEncode({
        'access_token': 'synthetic',
        'token_type': 'bearer',
        'user': {'id': 'test-user'},
      }),
    );
    repo = SupabaseLawyerDirectoryRepository(client);
  });
  tearDown(() async {
    await client.dispose();
    await server.close(force: true);
  });

  test('a city of the list is found under both of its names', () async {
    await repo.search('test-user', (
      name: '',
      city: 'Peshawar',
      categoryId: null,
      maximumFeePaisa: null,
      experienceMask: 0,
      languageMask: 0,
      freeOnly: false,
      offset: 0,
    ));
    expect(
      requests.last.queryParameters['city'],
      'ilike(any).{Peshawar,پشاور}',
    );
  });

  test('reads only listed available public profiles with scoped category, city, name and fee filters', () async {
    final page = await repo.search('test-user', (
      name: 'Syn',
      city: 'Test City',
      categoryId: 1,
      maximumFeePaisa: 150000,
      experienceMask: 0,
      languageMask: 0,
      freeOnly: false,
      offset: 20,
    ));
    expect(page.lawyers.single.feePaisa, 125050);
    expect(page.lawyers.single.categories.single.nameUr, 'خاندانی');
    expect(page.categories.single.id, 1);
    final query = requests.last.queryParameters;
    expect(requests.last.path, endsWith('/lawyer_public_profiles'));
    expect(query['is_listed'], 'eq.true');
    expect(query['available'], 'eq.true');
    expect(query['user_id'], 'neq.test-user');
    expect(query['display_name'], 'ilike.%Syn%');
    expect(query['city'], 'ilike.Test City');
    expect(query['consultation_fee_paisa'], 'lte.150000');
    expect(query['lawyer_practice_areas.practice_area_id'], 'eq.1');
    expect(query['select'], contains('lawyer_practice_areas!inner'));
    expect(query['select'], isNot(contains('phone')));
    expect(query['offset'], '20');
    expect(query['limit'], '21');
  });

  test('practice areas run from A to Z by their English names', () async {
    areas = [
      {'id': 1, 'name_en': 'Family', 'name_ur': 'خاندانی'},
      {'id': 2, 'name_en': 'Tax', 'name_ur': 'ٹیکس'},
      {'id': 3, 'name_en': 'Bail', 'name_ur': 'ضمانت'},
    ];
    rows.single['lawyer_practice_areas'] = [
      for (final area in areas)
        {'practice_area_id': area['id'], 'practice_areas': area},
    ];

    final page = await repo.search('test-user', initialDirectoryQuery);

    const aToZ = ['Bail', 'Family', 'Tax'];
    expect([for (final area in page.categories) area.nameEn], aToZ);
    expect([
      for (final area in page.lawyers.single.categories) area.nameEn,
    ], aToZ);
  });

  test(
    'applies experience, any-language and pro bono predicates before paging',
    () async {
      rows.single['lawyer_languages'] = [
        {'language_code': 'en'},
        {'language_code': 'ps'},
      ];
      final page = await repo.search('test-user', (
        name: '',
        city: '',
        categoryId: null,
        maximumFeePaisa: null,
        experienceMask:
            ExperienceRange.underOne.bit |
            ExperienceRange.fiveToNine.bit |
            ExperienceRange.twentyPlus.bit,
        languageMask: DirectoryLanguage.urdu.bit | DirectoryLanguage.pashto.bit,
        freeOnly: true,
        offset: 20,
      ));
      final q = requests.last.queryParameters;
      expect(
        q['or'],
        '(and(experience_years.gte.0,experience_years.lte.0),and(experience_years.gte.5,experience_years.lte.9),experience_years.gte.20)',
      );
      expect(q['language_match.language_code'], 'in.("ur","ps")');
      expect(
        q['select'],
        contains('language_match:lawyer_languages!inner(language_code)'),
      );
      expect(q['select'], contains('lawyer_languages(language_code)'));
      expect(q['accepts_pro_bono'], 'eq.true');
      expect(q['offset'], '20');
      expect(q['limit'], '21');
      expect(page.lawyers.single.languages, ['en', 'ps']);
    },
  );

  test('each experience interval uses its approved inclusive bounds', () async {
    const expected = [
      '(and(experience_years.gte.0,experience_years.lte.0))',
      '(and(experience_years.gte.1,experience_years.lte.4))',
      '(and(experience_years.gte.5,experience_years.lte.9))',
      '(and(experience_years.gte.10,experience_years.lte.14))',
      '(and(experience_years.gte.15,experience_years.lte.19))',
      '(experience_years.gte.20)',
    ];
    for (final range in ExperienceRange.values) {
      await repo.search('test-user', (
        name: '',
        city: '',
        categoryId: null,
        maximumFeePaisa: null,
        experienceMask: range.bit,
        languageMask: 0,
        freeOnly: false,
        offset: 0,
      ));
      expect(requests.last.queryParameters['or'], expected[range.index]);
      expect(
        requests.last.queryParameters.containsKey('accepts_pro_bono'),
        isFalse,
      );
      expect(
        requests.last.queryParameters.containsKey(
          'language_match.language_code',
        ),
        isFalse,
      );
    }
  });

  test('invalid filter masks fail before issuing requests', () async {
    await expectLater(
      repo.search('test-user', (
        name: '',
        city: '',
        categoryId: null,
        maximumFeePaisa: null,
        experienceMask: 64,
        languageMask: 0,
        freeOnly: false,
        offset: 0,
      )),
      throwsArgumentError,
    );
    expect(requests, isEmpty);
  });

  group('with a home city', () {
    late List<({String id, String? city})> all;

    /// Answers like the database: the short list of every match, then the
    /// full rows of the ids that were asked for, in an order of its own.
    void serve(HttpRequest request) {
      final query = request.uri.queryParameters;
      final ids = query['user_id'] ?? '';
      if (ids.startsWith('in.')) {
        rows = [
          for (final item in all.reversed)
            if (ids.contains('"${item.id}"'))
              row(item.id)..['city'] = item.city,
        ];
      } else {
        final offset = int.parse(query['offset'] ?? '0');
        final limit = int.parse(query['limit']!);
        rows = [
          for (final item in all.skip(offset).take(limit))
            {'user_id': item.id, 'city': item.city},
        ];
      }
    }

    setUp(() => before = serve);

    test('its lawyers come first and those without a city last', () async {
      all = [
        (id: 'none', city: null),
        (id: 'a', city: 'Lahore'),
        (id: 'b', city: ' peshawar '),
        (id: 'blank', city: '  '),
        (id: 'c', city: 'Karachi'),
        (id: 'd', city: 'Peshawar'),
      ];

      final page = await repo.search(
        'test-user',
        initialDirectoryQuery,
        homeCity: 'Peshawar',
      );

      expect(
        [for (final lawyer in page.lawyers) lawyer.id],
        ['b', 'd', 'a', 'c', 'none', 'blank'],
      );
      expect(page.hasMore, isFalse);
      // The short list keeps the order there was before.
      final list = requests[1].queryParameters;
      expect(list['order'], 'display_name.asc.nullslast,user_id.asc.nullslast');
      expect(list['select'], isNot(contains('display_name')));
      final details = requests[2].queryParameters;
      expect(details['is_listed'], 'eq.true');
      expect(details['available'], 'eq.true');
      expect(requests, hasLength(3));
    });

    test('every page follows that order', () async {
      all = [
        for (var i = 0; i < 30; i++)
          (id: 'far-${'$i'.padLeft(2, '0')}', city: 'Lahore'),
        for (var i = 0; i < 15; i++)
          (id: 'home-${'$i'.padLeft(2, '0')}', city: 'Peshawar'),
      ];
      final seen = <String>[];
      for (final offset in [0, 20, 40]) {
        final page = await repo.search('test-user', (
          name: '',
          city: '',
          categoryId: null,
          maximumFeePaisa: null,
          experienceMask: 0,
          languageMask: 0,
          freeOnly: false,
          offset: offset,
        ), homeCity: 'Peshawar');
        seen.addAll(page.lawyers.map((lawyer) => lawyer.id));
        expect(page.hasMore, offset < 40);
      }
      expect(seen, [
        for (final item in all.skip(30)) item.id,
        for (final item in all.take(30)) item.id,
      ]);
    });

    test('the filters hold, and the short list has no upper limit', () async {
      all = [
        for (var i = 0; i < 1000; i++) (id: 'far-$i', city: 'Lahore'),
        (id: 'home', city: 'Peshawar'),
      ];
      final page = await repo.search('test-user', (
        name: 'Syn',
        city: '',
        categoryId: 1,
        maximumFeePaisa: 150000,
        experienceMask: ExperienceRange.twentyPlus.bit,
        languageMask: DirectoryLanguage.urdu.bit,
        freeOnly: true,
        offset: 0,
      ), homeCity: 'Peshawar');

      expect(page.lawyers.first.id, 'home');
      expect(page.hasMore, isTrue);
      for (final request in requests.sublist(1, 3)) {
        final query = request.queryParameters;
        expect(query['is_listed'], 'eq.true');
        expect(query['available'], 'eq.true');
        expect(query['user_id'], 'neq.test-user');
        expect(query['display_name'], 'ilike.%Syn%');
        expect(query['lawyer_practice_areas.practice_area_id'], 'eq.1');
        expect(query['consultation_fee_paisa'], 'lte.150000');
        expect(query['accepts_pro_bono'], 'eq.true');
        expect(query['or'], '(experience_years.gte.20)');
        expect(query['language_match.language_code'], 'in.("ur")');
        expect(query['select'], contains('lawyer_practice_areas!inner'));
        expect(query['select'], contains('lawyer_languages!inner'));
      }
    });

    test('nobody found needs no second read', () async {
      all = [];
      final page = await repo.search(
        'test-user',
        initialDirectoryQuery,
        homeCity: 'Peshawar',
      );
      expect(page.lawyers, isEmpty);
      expect(page.hasMore, isFalse);
      expect(requests, hasLength(2));
    });
  });

  test(
    'without a home city, or with a city filter, one read is enough',
    () async {
      for (final (home, city) in [
        (null, ''),
        ('  ', ''),
        ('Peshawar', 'Lahore'),
      ]) {
        requests.clear();
        await repo.search('test-user', (
          name: '',
          city: city,
          categoryId: null,
          maximumFeePaisa: null,
          experienceMask: 0,
          languageMask: 0,
          freeOnly: false,
          offset: 0,
        ), homeCity: home);
        expect(requests, hasLength(2), reason: '$home, $city');
        expect(
          requests.last.queryParameters['order'],
          'display_name.asc.nullslast,user_id.asc.nullslast',
        );
        expect(requests.last.queryParameters['limit'], '21');
      }
    },
  );

  test('lookahead indicates another page without exposing extra row', () async {
    rows = List.generate(21, (index) => row('other-$index'));
    final page = await repo.search('test-user', initialDirectoryQuery);
    expect(page.lawyers.length, 20);
    expect(page.hasMore, isTrue);
  });

  test(
    'rejects own draft or unavailable rows and mismatched sessions',
    () async {
      rows = [row('test-user')];
      await expectLater(
        repo.search('test-user', initialDirectoryQuery),
        throwsFormatException,
      );
      rows = [row('other')..['available'] = false];
      await expectLater(
        repo.search('test-user', initialDirectoryQuery),
        throwsFormatException,
      );
      final before = requests.length;
      await expectLater(
        repo.search('wrong-owner', initialDirectoryQuery),
        throwsStateError,
      );
      expect(requests.length, before);
    },
  );
  test(
    'portfolio loads only the requested listed public row and consented pin',
    () async {
      rows = [
        row('other')..addAll({
          'available': false,
          'bio': 'Synthetic biography',
          'education': 'Education',
          'office_address': 'Office',
          'office_hours': '10-5',
          'case_highlights': 'Public highlights',
          'office_latitude': 1.25,
          'office_longitude': 2.5,
          'office_pin_shared_at': '2026-12-20T00:00:00Z',
          'lawyer_courts': [
            {'court_name': 'Synthetic court'},
          ],
        }),
      ];
      final portfolio = await repo.loadPortfolio('test-user', 'other');
      expect(portfolio?.summary.available, isFalse);
      expect(portfolio?.courts.single, 'Synthetic court');
      expect(portfolio?.directionsUri?.toString(), 'geo:1.25,2.5?q=1.25,2.5');
      expect(requests.last.queryParameters['user_id'], 'eq.other');
      expect(requests.last.queryParameters['is_listed'], 'eq.true');
      expect(requests.last.queryParameters['select'], isNot(contains('phone')));
      rows.single['office_pin_shared_at'] = null;
      expect(
        (await repo.loadPortfolio('test-user', 'other'))?.directionsUri,
        isNull,
      );
      rows.single['office_pin_shared_at'] = '2026-12-20T00:00:00Z';
      rows.single['office_latitude'] = 91;
      expect(
        (await repo.loadPortfolio('test-user', 'other'))?.directionsUri,
        isNull,
      );
    },
  );
  test(
    'portfolio handles disappearance, rejects wrong identities and own draft',
    () async {
      rows = [];
      expect(await repo.loadPortfolio('test-user', 'other'), isNull);
      rows = [row('wrong')];
      await expectLater(
        repo.loadPortfolio('test-user', 'other'),
        throwsFormatException,
      );
      final count = requests.length;
      expect(await repo.loadPortfolio('test-user', 'test-user'), isNull);
      expect(requests.length, count);
    },
  );
}
