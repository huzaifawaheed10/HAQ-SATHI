import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:haqsathi/features/rights/data/question_repository.dart';
import 'package:haqsathi/features/rights/domain/asked_question.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../support/memory_preferences.dart';

/// The table of questions, as far as the app uses it.
final class _Table {
  final rows = <Map<String, Object?>>[];
  final calls = <String>[];

  /// Answers every insert with this code of the database.
  String? refusal;

  /// Saves the row, and then no answer arrives.
  bool loseAnswers = false;
  bool offline = false;

  late HttpServer server;

  Future<void> start() async {
    server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    server.listen((request) async {
      if (offline) {
        return request.response.detachSocket().then((s) => s.destroy());
      }
      final body = await utf8.decodeStream(request);
      calls.add('${request.method} ${request.uri}');
      final response = request.response;
      response.headers.contentType = ContentType.json;
      switch (request.method) {
        case 'POST':
          final row = (jsonDecode(body) as Map).cast<String, Object?>();
          final known = rows.any((other) => other['id'] == row['id']);
          if (refusal ?? (known ? '23505' : null) case final code?) {
            response.statusCode = 409;
            response.write(jsonEncode({'code': code, 'message': 'refused'}));
          } else {
            rows.add(row);
            if (loseAnswers) {
              return response.detachSocket().then((s) => s.destroy());
            }
            response.statusCode = 201;
          }
        case 'DELETE':
          rows.clear();
          response.statusCode = 204;
        default:
          final newest = [...rows]
            ..sort(
              (a, b) => (b['created_at']! as String).compareTo(
                a['created_at']! as String,
              ),
            );
          response.write(jsonEncode(newest));
      }
      await response.close();
    });
  }
}

void main() {
  late _Table table;
  late MemoryPreferences phone;
  late SupabaseClient client;
  final noon = DateTime.utc(2027, 1, 5, 12);

  Future<void> signIn(String id) => client.auth.recoverSession(
    jsonEncode({
      'access_token': 'synthetic',
      'token_type': 'bearer',
      'user': {'id': id},
    }),
  );

  setUp(() async {
    table = _Table();
    await table.start();
    phone = MemoryPreferences();
    client = SupabaseClient(
      'http://127.0.0.1:${table.server.port}',
      'synthetic',
      authOptions: const AuthClientOptions(autoRefreshToken: false),
    );
    await signIn('c1');
  });
  tearDown(() async {
    await client.dispose();
    await table.server.close(force: true);
  });

  QuestionRepository questions() =>
      SupabaseQuestionRepository(() => client, phone);

  Future<List<String>> texts(String owner) async => [
    for (final question in await questions().load(owner))
      '${question.text}${question.waits ? ' (waits)' : ''}',
  ];

  test('a question is saved with its articles and its time', () async {
    await questions().save('c1', '  Police took my brother ', [
      '10',
      '9',
    ], askedAt: noon);

    final row = table.rows.single;
    expect(row['citizen_id'], 'c1');
    expect(row['question'], 'Police took my brother');
    expect(row['matched_article_nos'], ['10', '9']);
    expect(row['created_at'], '2027-01-05T12:00:00.000Z');
    // The words are never in the address: servers keep those in their logs.
    expect(table.calls.join(), isNot(contains('brother')));
    expect(await texts('c1'), ['Police took my brother']);
  });

  test('without internet it stays on the phone and is sent later', () async {
    table.offline = true;
    await questions().save('c1', 'First', ['10'], askedAt: noon);
    await questions().save('c1', 'Second', [], askedAt: noon.add(_minute));
    expect(await texts('c1'), ['Second (waits)', 'First (waits)']);

    table.offline = false;
    await questions().sendWaiting('c1');
    expect(table.rows.map((row) => row['question']), ['First', 'Second']);
    expect(table.rows.first['created_at'], '2027-01-05T12:00:00.000Z');
    expect(await texts('c1'), ['Second', 'First']);
  });

  test('an answer that got lost does not save a question twice', () async {
    table.loseAnswers = true;
    await questions().save('c1', 'Once', ['10'], askedAt: noon);
    table.loseAnswers = false;
    await questions().sendWaiting('c1');

    expect(table.rows, hasLength(1));
    expect(await texts('c1'), ['Once']);
  });

  test('two saves at the same moment are both kept', () async {
    final repository = questions();
    await Future.wait([
      repository.save('c1', 'One', [], askedAt: noon),
      repository.save('c1', 'Two', [], askedAt: noon.add(_minute)),
    ]);
    expect(await texts('c1'), ['Two', 'One']);
  });

  test('what the server refuses for good does not wait for ever', () async {
    table.refusal = '42501';
    await questions().save('c1', 'Refused', [], askedAt: noon);
    table.refusal = null;
    await questions().sendWaiting('c1');
    expect(table.rows, isEmpty);
    expect(await texts('c1'), isEmpty);
  });

  test('after a hundred questions in a day the rest waits', () async {
    table.refusal = 'PT429';
    await questions().save('c1', 'Later', [], askedAt: noon);
    table.refusal = null;
    await questions().sendWaiting('c1');
    expect(await texts('c1'), ['Later']);
  });

  test('the server is asked for the newest ones of this person', () async {
    await texts('c1');
    final asked = Uri.parse(table.calls.single.split(' ').last);
    expect(asked.queryParameters['citizen_id'], 'eq.c1');
    expect(asked.queryParameters['order'], 'created_at.desc.nullslast');
    expect(asked.queryParameters['limit'], '50');
  });

  test('deleting removes them on the server and on the phone', () async {
    await questions().save('c1', 'Gone soon', [], askedAt: noon);
    await questions().deleteAll('c1');
    expect(table.rows, isEmpty);
    expect(await texts('c1'), isEmpty);
    expect(phone.values.values.join(), isNot(contains('Gone soon')));
  });

  test('when deleting fails, nothing is lost and it is said', () async {
    await questions().save('c1', 'Stays', [], askedAt: noon);
    table.offline = true;
    await expectLater(questions().deleteAll('c1'), throwsA(anything));
    expect(await texts('c1'), ['Stays']);
  });

  test('another person does not see what is on the phone', () async {
    table.offline = true;
    await questions().save('c1', 'Of the first', [], askedAt: noon);
    expect(await questions().ownerOnPhone(), 'c1');
    await signIn('c2');
    await expectLater(questions().load('c2'), throwsA(anything));

    table.offline = false;
    await questions().save('c2', 'Of the second', [], askedAt: noon);
    expect(await texts('c2'), isNot(contains('Of the first (waits)')));
    expect(phone.values.values.join(), isNot(contains('Of the first')));
  });

  test('a question is not sent in the name of somebody else', () async {
    await signIn('c2');
    await questions().save('c1', 'Of the first', [], askedAt: noon);
    expect(table.calls, isEmpty);
    expect(await questions().ownerOnPhone(), 'c1');
  });

  test('signing out takes them off the phone only', () async {
    await questions().save('c1', 'On the server', [], askedAt: noon);
    await questions().forgetOnPhone();
    expect(phone.values, isEmpty);
    expect(await questions().ownerOnPhone(), isNull);
    expect(table.rows, hasLength(1));
  });

  test('a phone that cannot store anything still sends', () async {
    phone.fail = true;
    await questions().save('c1', 'Sent anyway', [], askedAt: noon);
    expect(table.rows.single['question'], 'Sent anyway');
  });

  test('a copy that cannot be read is no copy', () async {
    await questions().save('c1', 'x', [], askedAt: noon);
    phone.values.updateAll((_, _) => '{broken');
    expect(await questions().ownerOnPhone(), isNull);
    expect(await texts('c1'), ['x']);
  });
}

const _minute = Duration(minutes: 1);
