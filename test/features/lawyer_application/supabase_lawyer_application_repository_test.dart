import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:haqsathi/features/lawyer_application/data/supabase_lawyer_application_repository.dart';
import 'package:haqsathi/features/lawyer_application/domain/lawyer_application.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

void main() {
  late SupabaseClient client;
  late SupabaseLawyerApplicationRepository repository;
  late HttpServer server;
  Object? response = [];
  String? method;
  String? path;
  String? body;
  Map<String, String>? query;

  /// Every call in order, by its method and path.
  late List<String> calls;
  late List<String> bodies;
  late List<Map<String, String>> queries;

  /// What the server answers to a call that holds this, in place of
  /// [response].
  late Map<String, (int, Object?)> answers;
  setUp(() async {
    response = [];
    method = null;
    query = null;
    calls = [];
    bodies = [];
    queries = [];
    answers = {};
    server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    server.listen((request) async {
      method = request.method;
      query = request.uri.queryParameters;
      path = request.uri.path;
      final sent = await request.fold(<int>[], (all, part) => all + part);
      body = utf8.decode(sent, allowMalformed: true);
      final call = '$method $path';
      calls.add(call);
      bodies.add(body!);
      queries.add(query!);
      final (status, answer) = answers.entries
          .firstWhere(
            (entry) => call.contains(entry.key),
            orElse: () => MapEntry('', (200, response)),
          )
          .value;
      request.response.statusCode = status;
      request.response.headers.contentType = ContentType.json;
      request.response.write(jsonEncode(answer));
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
    repository = SupabaseLawyerApplicationRepository(client);
  });
  tearDown(() async {
    await client.dispose();
    await server.close(force: true);
  });

  test(
    'zero application rows return null through the SDK list response',
    () async {
      expect(await repository.load('test-user'), isNull);
      expect(method, 'GET');
      expect(query?['limit'], '2');
    },
  );
  ApplicationEntries entries({String? barCardPath, Uint8List? photo}) =>
      ApplicationEntries(
        fullName: 'عائشہ خان',
        city: 'Peshawar',
        license: 'L-1',
        barCouncil: 'Council',
        practiceAreaId: 3,
        education: 'LLB, Synthetic University',
        barCardPath: barCardPath,
        photo: photo,
      );
  final photo = Uint8List.fromList([1, 2, 3]);

  test('the whole application goes in one call', () async {
    response = null;
    await repository.submit('test-user', entries());
    expect(calls, ['POST /rest/v1/rpc/submit_lawyer_application']);
    expect(jsonDecode(body!), {
      'p_full_name': 'عائشہ خان',
      'p_submitted_license': 'L-1',
      'p_bar_council': 'Council',
      'p_education': 'LLB, Synthetic University',
      'p_bar_card_path': null,
      'p_city': 'Peshawar',
      'p_practice_area_id': 3,
    });
  });

  group('with a photo of the bar card', () {
    const list = 'POST /storage/v1/object/list/bar-cards';
    const send = 'POST /rest/v1/rpc/submit_lawyer_application';
    const delete = 'DELETE /storage/v1/object/bar-cards';
    final upload = matches(
      RegExp(
        r'^POST /storage/v1/object/bar-cards/test-user/[0-9a-f-]{36}\.jpg$',
      ),
    );

    /// A file as the storage lists it.
    Map<String, Object?> file(String name) => {
      'name': name,
      'id': 'id-$name',
      'updated_at': '2099-01-02T12:00:00Z',
      'created_at': '2099-01-02T12:00:00Z',
      'last_accessed_at': '2099-01-02T12:00:00Z',
      'metadata': <String, Object?>{},
    };
    String named() =>
        (jsonDecode(bodies[calls.indexOf(send)])
                as Map<String, dynamic>)['p_bar_card_path']
            as String;

    setUp(() {
      answers = {
        'object/list': (200, <Object>[]),
        'DELETE': (200, <Object>[]),
        'submit_lawyer_application': (200, null),
        'object/bar-cards/test-user': (200, {'Key': 'synthetic'}),
      };
    });

    test('it goes to the private storage first, and is then named', () async {
      await repository.submit('test-user', entries(photo: photo));
      expect(calls, [list, upload, send, list]);
      expect(calls[1], endsWith('/${named()}'));
      expect(bodies[1], contains('image/jpeg'));
      expect(jsonDecode(bodies.first), containsPair('prefix', 'test-user'));
    });

    test('the one before is deleted once the new one is named', () async {
      answers['object/list'] = (200, [file('old.jpg')]);
      await repository.submit(
        'test-user',
        entries(photo: photo),
        before: 'test-user/old.jpg',
      );
      // Not before the server took the application.
      expect(calls, [list, upload, send, list, delete]);
      expect(jsonDecode(body!), {
        'prefixes': ['test-user/old.jpg'],
      });
    });

    test('one from a try that did not arrive makes room first', () async {
      answers['object/list'] = (200, [file('old.jpg'), file('lost.jpg')]);
      await repository.submit(
        'test-user',
        entries(photo: photo),
        before: 'test-user/old.jpg',
      );
      expect(calls.take(3), [list, delete, upload]);
      expect(jsonDecode(bodies[1]), {
        'prefixes': ['test-user/lost.jpg'],
      });
    });

    test('the one before stays when it is sent again', () async {
      await repository.submit(
        'test-user',
        entries(barCardPath: 'test-user/old.jpg'),
        before: 'test-user/old.jpg',
      );
      expect(calls, [send]);
      expect(named(), 'test-user/old.jpg');
    });

    test('a removed one is deleted after the application', () async {
      answers['object/list'] = (200, [file('old.jpg')]);
      await repository.submit(
        'test-user',
        entries(),
        before: 'test-user/old.jpg',
      );
      expect(calls, [send, list, delete]);
    });

    test('nothing is sent when it does not arrive', () async {
      answers['object/bar-cards/test-user'] = (400, {'message': 'refused'});
      await expectLater(
        repository.submit('test-user', entries(photo: photo)),
        throwsA(isA<BarCardNotSent>()),
      );
      expect(calls, isNot(contains(send)));
    });

    test('a refused application leaves the photo before as it is', () async {
      answers['submit_lawyer_application'] = (
        400,
        {'code': '22023', 'message': 'refused'},
      );
      answers['object/list'] = (200, [file('old.jpg'), file('new.jpg')]);
      await expectLater(
        repository.submit(
          'test-user',
          entries(photo: photo),
          before: 'test-user/old.jpg',
        ),
        throwsA(isA<PostgrestException>()),
      );
      expect(calls.last, delete);
      expect(jsonDecode(body!), {
        'prefixes': ['test-user/new.jpg'],
      });
    });

    test('without a clear answer both photos stay', () async {
      answers['submit_lawyer_application'] = (502, 'gateway');
      await expectLater(
        repository.submit(
          'test-user',
          entries(photo: photo),
          before: 'test-user/old.jpg',
        ),
        throwsA(isA<PostgrestException>()),
      );
      expect(calls, [list, upload, send]);
    });

    test('a photo that cannot be deleted changes nothing', () async {
      answers['object/list'] = (500, {'message': 'broken'});
      await repository.submit('test-user', entries(photo: photo));
      expect(calls, contains(send));
    });
  });

  test('the profile and the areas on offer are read for the form', () async {
    answers = {
      'practice_areas': (
        200,
        [
          {'id': 3, 'name_en': 'Family', 'name_ur': 'خاندانی'},
        ],
      ),
    };
    response = [
      {'display_name': 'Synthetic Applicant', 'city': 'Peshawar'},
    ];
    final applicant = await repository.applicant('test-user');
    expect(applicant.name, 'Synthetic Applicant');
    expect(applicant.city, 'Peshawar');
    expect(applicant.areas.single.id, 3);
    expect(applicant.areas.single.english, 'Family');
    expect(applicant.areas.single.urdu, 'خاندانی');
    expect(
      queries[calls.indexOf('GET /rest/v1/profiles')],
      containsPair('user_id', 'eq.test-user'),
    );
    expect(
      queries[calls.indexOf('GET /rest/v1/practice_areas')],
      containsPair('is_active', 'eq.true'),
    );

    response = [
      {'display_name': null, 'city': null},
    ];
    final empty = await repository.applicant('test-user');
    expect((empty.name, empty.city), (null, null));
    for (final wrong in [
      <Object>[],
      [
        {'display_name': 5, 'city': null},
      ],
    ]) {
      response = wrong;
      await expectLater(
        repository.applicant('test-user'),
        throwsFormatException,
      );
    }
  });

  test('education, area and photo are read with the application', () async {
    final row = <String, Object?>{
      'status': 'rejected',
      'submitted_license': 'test',
      'bar_council': 'test',
      'rejection_reason': 'Correct details',
      'education': 'LLB, Synthetic University',
      'practice_area_id': 3,
      'bar_card_path': 'test-user/old.jpg',
    };
    response = [row];
    final result = await repository.load('test-user');
    expect(result?.education, 'LLB, Synthetic University');
    expect(result?.practiceAreaId, 3);
    expect(result?.barCardPath, 'test-user/old.jpg');
    response = [
      {...row, 'practice_area_id': 'three'},
    ];
    await expectLater(repository.load('test-user'), throwsFormatException);
  });
  test('one rejected row preserves reason and submitted credentials', () async {
    response = [
      {
        'status': 'rejected',
        'submitted_license': 'test',
        'bar_council': 'test',
        'rejection_reason': 'Correct details',
      },
    ];
    final result = await repository.load('test-user');
    expect(result?.status, ApplicationStatus.rejected);
    expect(result?.rejectionReason, 'Correct details');
  });
  test('the submission time is read from the same response', () async {
    response = [
      {
        'status': 'pending',
        'submitted_license': 'test',
        'bar_council': 'test',
        'rejection_reason': null,
        'submitted_at': '2099-01-02T12:00:00+00:00',
      },
    ];
    final result = await repository.load('test-user');
    expect(result?.submittedAt, DateTime.utc(2099, 1, 2, 12));
    expect(result?.submittedAt?.isUtc, isTrue);
    response = [
      {
        'status': 'pending',
        'submitted_license': 'test',
        'bar_council': 'test',
        'rejection_reason': null,
        'submitted_at': 'not a time',
      },
    ];
    await expectLater(repository.load('test-user'), throwsFormatException);
  });
  test('the review time is read when the server sends one', () async {
    Map<String, dynamic> rejected(Object? reviewedAt) => {
      'status': 'rejected',
      'submitted_license': 'test',
      'bar_council': 'test',
      'rejection_reason': 'Correct details',
      'submitted_at': '2099-01-02T12:00:00+00:00',
      'reviewed_at': reviewedAt,
    };
    response = [rejected('2099-01-05T08:30:00+00:00')];
    final result = await repository.load('test-user');
    expect(result?.reviewedAt, DateTime.utc(2099, 1, 5, 8, 30));
    expect(result?.reviewedAt?.isUtc, isTrue);
    response = [rejected(null)];
    expect((await repository.load('test-user'))?.reviewedAt, isNull);
    response = [rejected('not a time')];
    await expectLater(repository.load('test-user'), throwsFormatException);
  });
  test('multiple rows and malformed records fail closed', () async {
    response = [<String, Object?>{}, <String, Object?>{}];
    await expectLater(repository.load('test-user'), throwsFormatException);
    response = [
      {
        'status': 'rejected',
        'submitted_license': 'test',
        'bar_council': 'test',
        'rejection_reason': null,
      },
    ];
    await expectLater(repository.load('test-user'), throwsFormatException);
  });
}
