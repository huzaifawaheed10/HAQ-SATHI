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
    'rating_count': 0,
    'rating_average': null,
    'cases_handled': 3,
    'office_latitude': null,
    'office_longitude': null,
    'office_pin_shared_at': null,
    'lawyer_languages': [
      {'language_code': 'en'},
    ],
    'lawyer_courts': [
      {'court_name': 'Synthetic court'},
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

  test('reads every listed profile, and nothing about the citizen', () async {
    rows = [
      row('other')..addAll({
        'available': false,
        'rating_count': 4,
        'rating_average': 4.25,
        'office_latitude': 34.01,
        'office_longitude': 71.5,
        'office_pin_shared_at': '2026-12-20T00:00:00Z',
      }),
      row('second'),
    ];
    final directory = await repo.load('test-user');
    final first = directory.lawyers.first;
    expect(first.feePaisa, 125050);
    expect(first.categories.single.nameUr, 'خاندانی');
    expect(first.courts, ['Synthetic court']);
    expect(first.available, isFalse);
    expect((first.ratingCount, first.ratingAverage), (4, 4.25));
    expect(first.casesHandled, 3);
    expect(first.officePin, (latitude: 34.01, longitude: 71.5));
    expect(directory.lawyers.last.ratingAverage, isNull);
    expect(directory.lawyers.last.officePin, isNull);
    expect(directory.categories.single.id, 1);

    final query = requests
        .singleWhere((uri) => uri.path.endsWith('/lawyer_public_profiles'))
        .queryParameters;
    // No filter, no city and no place is sent.
    expect(query.keys.toSet(), {
      'select',
      'is_listed',
      'user_id',
      'order',
      'offset',
      'limit',
    });
    expect(query['is_listed'], 'eq.true');
    expect(query['user_id'], 'neq.test-user');
    expect(query['select'], isNot(contains('phone')));
  });

  test('goes on until the server has no more', () async {
    before = (request) {
      final offset = int.parse(request.uri.queryParameters['offset']!);
      rows = [
        for (var i = offset; i < 1001 && i < offset + 1000; i++) row('l$i'),
      ];
    };
    final directory = await repo.load('test-user');
    expect(directory.lawyers, hasLength(1001));
    expect(directory.lawyers.map((one) => one.id).toSet(), hasLength(1001));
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

    final page = await repo.load('test-user');

    const aToZ = ['Bail', 'Family', 'Tax'];
    expect([for (final area in page.categories) area.nameEn], aToZ);
    expect([
      for (final area in page.lawyers.single.categories) area.nameEn,
    ], aToZ);
  });

  test('refuses rows that cannot be right, and another session', () async {
    for (final wrong in [
      row('test-user'),
      row('other')..['is_listed'] = false,
      row('other')..['experience_years'] = -1,
      row('other')..['rating_average'] = 4.0,
      row('other')..addAll({'rating_count': 2, 'rating_average': 6}),
      row('other')..['rating_count'] = 2,
    ]) {
      rows = [wrong];
      await expectLater(repo.load('test-user'), throwsA(anything));
    }
    final before = requests.length;
    await expectLater(repo.load('wrong-owner'), throwsStateError);
    expect(requests.length, before);
  });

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
      expect(portfolio?.summary.courts.single, 'Synthetic court');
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
