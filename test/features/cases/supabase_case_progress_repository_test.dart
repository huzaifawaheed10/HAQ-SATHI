import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:haqsathi/features/cases/data/case_progress_repository.dart';
import 'package:haqsathi/features/cases/domain/case_progress.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// One request the local server received.
typedef _Sent = ({
  String method,
  String path,
  Map<String, String> query,
  String? auth,
  String body,
});

const _movePath = '/rest/v1/rpc/advance_case_stage';
const _casesPath = '/rest/v1/rpc/get_my_cases';
const _postPath = '/rest/v1/rpc/post_case_update';
const _updatesPath = '/rest/v1/case_updates';
const _paidPath = '/rest/v1/rpc/mark_case_paid';

const _text = 'Synthetic update text';
const _update = CaseUpdate(
  caseId: 'case-1',
  body: _text,
  earlier: {'update-1', 'update-2'},
);

Matcher _fails(CaseActionProblem problem) => throwsA(
  isA<CaseActionFailure>().having((f) => f.problem, 'problem', problem),
);

void main() {
  late HttpServer server;
  late SupabaseClient client;
  late SupabaseCaseProgressRepository repository;
  late List<_Sent> sent;

  /// How the server answers each path; each test sets its own.
  late Map<String, Future<void> Function(HttpRequest request)> answers;

  Future<void> reply(
    HttpRequest request,
    int status,
    Object? body, {
    ContentType? type,
  }) async {
    request.response.statusCode = status;
    request.response.headers.contentType = type ?? ContentType.json;
    request.response.write(type == null ? jsonEncode(body) : body);
    await request.response.close();
  }

  Future<void> Function(HttpRequest) json(Object? body) =>
      (request) => reply(request, 200, body);

  Future<void> Function(HttpRequest) stage(String name) => json([
    {'stage': name},
  ]);

  Future<void> Function(HttpRequest) refusal(int status, String code) =>
      (request) => reply(request, status, {
        'code': code,
        'message': 'Synthetic refusal',
        'details': null,
        'hint': null,
      });

  Future<void> badGateway(HttpRequest request) =>
      reply(request, 502, '<html>Bad gateway</html>', type: ContentType.html);

  Future<void> dropped(HttpRequest request) async {
    final socket = await request.response.detachSocket(writeHeaders: false);
    socket.destroy();
  }

  Future<void> signIn(SupabaseClient client, String userId) =>
      client.auth.recoverSession(
        jsonEncode({
          'access_token': 'synthetic',
          'token_type': 'bearer',
          'user': {'id': userId},
        }),
      );

  Future<SupabaseClient> localClient({bool signedIn = true}) async {
    final local = SupabaseClient(
      'http://127.0.0.1:${server.port}',
      'synthetic',
      authOptions: const AuthClientOptions(autoRefreshToken: false),
    );
    addTearDown(local.dispose);
    if (signedIn) await signIn(local, 'owner');
    return local;
  }

  setUp(() async {
    server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    addTearDown(() => server.close(force: true));
    sent = [];
    answers = {};
    server.listen((request) async {
      sent.add((
        method: request.method,
        path: request.uri.path,
        query: request.uri.queryParameters,
        auth: request.headers.value(HttpHeaders.authorizationHeader),
        body: await utf8.decoder.bind(request).join(),
      ));
      final answer = answers[request.uri.path];
      await (answer ?? (r) => reply(r, 404, {'code': 'TEST'}))(request);
    });
    client = await localClient();
    repository = SupabaseCaseProgressRepository(client);
  });

  group('moveToNextStage', () {
    Future<void> move([CaseStage from = CaseStage.filed]) =>
        repository.moveToNextStage('owner', 'case-1', from);

    test('sends the case and its next stage', () async {
      for (final from in CaseStage.values.where((s) => s.next != null)) {
        answers[_movePath] = json(from.next!.name);

        await move(from);

        final request = sent.last;
        expect(request.method, 'POST');
        expect(request.path, _movePath);
        expect(request.auth, 'Bearer synthetic');
        expect(jsonDecode(request.body), {
          'p_case_id': 'case-1',
          'p_next_stage': from.next!.name,
        });
      }
      expect(sent, hasLength(5));
    });

    test('a closed case has no next stage, so nothing is sent', () async {
      await expectLater(
        move(CaseStage.closed),
        _fails(CaseActionProblem.notDone),
      );
      expect(sent, isEmpty);
    });

    test('a refusal with the case where it was is not done', () async {
      answers[_casesPath] = stage('filed');
      for (final (status, code) in const [
        (403, '42501'), // not a verified active lawyer, or not their case
        (400, '22023'), // not the next stage
        (404, 'PGRST202'), // the function is not found
      ]) {
        answers[_movePath] = refusal(status, code);

        await expectLater(
          move(),
          _fails(CaseActionProblem.notDone),
          reason: code,
        );
      }
    });

    test('a refusal stands when the case cannot be read', () async {
      answers[_movePath] = refusal(400, '22023');
      for (final answer in [badGateway, json(const <Object>[])]) {
        answers[_casesPath] = answer;

        await expectLater(move(), _fails(CaseActionProblem.notDone));
      }
    });

    test('a refusal for a case that has moved on is outdated', () async {
      answers[_movePath] = refusal(400, '22023');
      for (final name in const ['hearing', 'closed']) {
        answers[_casesPath] = stage(name);

        await expectLater(
          move(),
          _fails(CaseActionProblem.outdated),
          reason: name,
        );
      }
    });

    test('no clear answer leaves the move unconfirmed', () async {
      for (final (name, answer)
          in <(String, Future<void> Function(HttpRequest))>[
            ('gateway error', badGateway),
            ('a dropped connection', dropped),
            ('nothing', json(null)),
            ('another stage', json('evidence')),
            (
              'a page instead of an answer',
              (r) => reply(r, 200, '<html></html>', type: ContentType.html),
            ),
          ]) {
        answers[_movePath] = answer;

        await expectLater(
          move(),
          _fails(CaseActionProblem.unconfirmed),
          reason: name,
        );
      }
      // Sent once each: an action is never repeated on its own.
      expect(sent, hasLength(5));
    });

    test('a changed session leaves the move unconfirmed', () async {
      answers[_movePath] = (request) async {
        await signIn(client, 'someone-else');
        await reply(request, 200, 'hearing');
      };

      await expectLater(move(), _fails(CaseActionProblem.unconfirmed));
    });
  });

  group('stageOf', () {
    test('reads only the stage of that case', () async {
      answers[_casesPath] = stage('evidence');

      expect(await repository.stageOf('owner', 'case-1'), CaseStage.evidence);

      final request = sent.single;
      expect(request.method, 'GET');
      expect(request.auth, 'Bearer synthetic');
      expect(request.query, {'case_id': 'eq.case-1', 'select': 'stage'});
    });

    test('cannot tell without a readable stage', () async {
      for (final answer in [
        badGateway,
        json(const <Object>[]),
        stage('appeal'),
      ]) {
        answers[_casesPath] = answer;

        await expectLater(
          repository.stageOf('owner', 'case-1'),
          _fails(CaseActionProblem.unconfirmed),
        );
      }
    });
  });

  group('prepareUpdate', () {
    test('notes the updates that are already there, and saves none', () async {
      answers[_updatesPath] = json([
        {'id': 'update-2'},
        {'id': 'update-1'},
      ]);

      final update = await repository.prepareUpdate(
        'owner',
        'case-1',
        '  $_text\n',
      );

      expect(update.caseId, 'case-1');
      expect(update.body, _text);
      expect(update.earlier, {'update-1', 'update-2'});
      final request = sent.single;
      expect(request.method, 'GET');
      expect(request.path, _updatesPath);
      expect(request.auth, 'Bearer synthetic');
      expect(request.query, {
        'select': 'id',
        'case_id': 'eq.case-1',
        'order': 'posted_at.desc.nullslast',
        'limit': '20',
      });
    });

    test('when they cannot be read, the update is not done', () async {
      answers[_updatesPath] = badGateway;

      await expectLater(
        repository.prepareUpdate('owner', 'case-1', _text),
        _fails(CaseActionProblem.notDone),
      );
    });
  });

  group('postUpdate', () {
    test('sends the text as an update only the lawyer sees', () async {
      answers[_postPath] = json('update-3');

      await repository.postUpdate('owner', _update);

      final request = sent.single;
      expect(request.method, 'POST');
      expect(request.path, _postPath);
      expect(request.auth, 'Bearer synthetic');
      expect(jsonDecode(request.body), {
        'p_case_id': 'case-1',
        'p_body': _text,
        'p_visible_to_client': false,
      });
    });

    test('a refusal across a block says so', () async {
      answers[_postPath] = refusal(400, 'PT403');
      await expectLater(
        repository.postUpdate('owner', _update),
        _fails(CaseActionProblem.blocked),
      );
    });

    test('a refusal while the case is open is not done', () async {
      answers[_casesPath] = stage('hearing');
      for (final (status, code) in const [
        (400, '22023'), // invalid text
        (403, '42501'), // not a verified active lawyer
      ]) {
        answers[_postPath] = refusal(status, code);

        await expectLater(
          repository.postUpdate('owner', _update),
          _fails(CaseActionProblem.notDone),
          reason: code,
        );
      }

      // The refusal stands even when the case cannot be read.
      answers[_casesPath] = badGateway;
      await expectLater(
        repository.postUpdate('owner', _update),
        _fails(CaseActionProblem.notDone),
      );
    });

    test('a refusal because the case is closed is outdated', () async {
      answers[_postPath] = refusal(403, '42501');
      answers[_casesPath] = stage('closed');

      await expectLater(
        repository.postUpdate('owner', _update),
        _fails(CaseActionProblem.outdated),
      );
    });

    test('no clear answer leaves the update unconfirmed', () async {
      for (final (name, answer)
          in <(String, Future<void> Function(HttpRequest))>[
            ('gateway error', badGateway),
            ('a dropped connection', dropped),
            ('nothing', json(null)),
            ('an empty id', json('')),
          ]) {
        answers[_postPath] = answer;

        await expectLater(
          repository.postUpdate('owner', _update),
          _fails(CaseActionProblem.unconfirmed),
          reason: name,
        );
      }
      expect(sent, hasLength(4));
    });
  });

  group('isPosted', () {
    test('finds a new update with the same text', () async {
      answers[_updatesPath] = json([
        {'id': 'update-3', 'body': _text},
        {'id': 'update-2', 'body': 'Another text'},
      ]);

      expect(await repository.isPosted('owner', _update), isTrue);
      expect(sent.single.query, {
        'select': 'id,body',
        'case_id': 'eq.case-1',
        'order': 'posted_at.desc.nullslast',
        'limit': '20',
      });
    });

    test('an older update with the same text is not this one', () async {
      answers[_updatesPath] = json([
        {'id': 'update-3', 'body': 'Another text'},
        {'id': 'update-2', 'body': _text},
      ]);
      expect(await repository.isPosted('owner', _update), isFalse);

      answers[_updatesPath] = json(const <Object>[]);
      expect(await repository.isPosted('owner', _update), isFalse);
    });

    test('cannot tell when the updates do not load', () async {
      answers[_updatesPath] = badGateway;

      await expectLater(
        repository.isPosted('owner', _update),
        _fails(CaseActionProblem.unconfirmed),
      );
    });
  });

  test('an update for the client is sent as one', () async {
    answers = {
      _updatesPath: json(const <Object>[]),
      _postPath: json('update-3'),
    };
    final update = await repository.prepareUpdate(
      'owner',
      'case-1',
      _text,
      visible: true,
    );
    await repository.postUpdate('owner', update);

    expect(
      jsonDecode(sent.last.body),
      containsPair('p_visible_to_client', true),
    );
  });

  group('sharing', () {
    test('stops with one call and needs its answer', () async {
      const path = '/rest/v1/rpc/withdraw_case_sharing';
      answers[path] = json('2026-12-24T05:00:00+00:00');
      await repository.stopSharing('owner', 'case-1');
      expect(jsonDecode(sent.single.body), {'p_case_id': 'case-1'});
      expect(sent.single.auth, 'Bearer synthetic');

      for (final answer in [json(null), badGateway]) {
        answers[path] = answer;
        await expectLater(
          repository.stopSharing('owner', 'case-1'),
          _fails(CaseActionProblem.unconfirmed),
        );
      }
    });

    test('is over once the share has an end', () async {
      const path = '/rest/v1/case_shares';
      for (final (end, shared) in const [
        (null, true),
        ('2026-12-24T05:00:00+00:00', false),
      ]) {
        answers[path] = json([
          {'withdrawn_at': end},
        ]);
        expect(await repository.isShared('owner', 'case-1'), shared);
      }
      expect(sent.last.query, {
        'select': 'withdrawn_at',
        'lawyer_user_id': 'eq.owner',
        'case_id': 'eq.case-1',
      });
      answers[path] = json(const <Object>[]);
      await expectLater(
        repository.isShared('owner', 'case-1'),
        _fails(CaseActionProblem.unconfirmed),
      );
    });
  });

  group('setReminder', () {
    const path = '/rest/v1/rpc/update_case';
    const saved = {
      'title': 'Synthetic case',
      'client_name': 'Synthetic client',
      'court': 'Synthetic court',
      'case_type': 'civil',
      'hearing_at': '2099-01-02T05:00:00+00:00',
      'private_notes': 'Synthetic notes',
      'fee_amount_paisa': 500000,
    };

    test('changes the reminder and keeps every other detail', () async {
      answers
        ..[_casesPath] = json([saved])
        ..[path] = json(null);
      for (final minutes in [1440, null]) {
        await repository.setReminder('owner', 'case-1', minutes);
        expect(jsonDecode(sent.last.body), {
          'p_case_id': 'case-1',
          for (final MapEntry(:key, :value) in saved.entries) 'p_$key': value,
          'p_reminder_minutes': minutes,
        });
      }
    });

    test('without the other details nothing is sent', () async {
      for (final answer in [json(const <Object>[]), badGateway]) {
        answers[_casesPath] = answer;
        await expectLater(
          repository.setReminder('owner', 'case-1', 1440),
          _fails(CaseActionProblem.notDone),
        );
      }
      expect(sent.map((s) => s.path), isNot(contains(path)));
    });
  });

  group('savedUpdates', () {
    const saved = {
      'body': _text,
      'posted_at': '2026-12-23T12:52:00+00:00',
      'visible_to_client': false,
    };

    Future<List<SavedCaseUpdate>> read() =>
        repository.savedUpdates('owner', 'case-1');

    test('reads the newest updates of that case', () async {
      answers[_updatesPath] = json([
        saved,
        {
          'body': 'Earlier text',
          'posted_at': '2026-12-22T09:00:00.12+00:00',
          'visible_to_client': true,
        },
      ]);

      final updates = await read();

      expect(
        [for (final update in updates) update.body],
        [_text, 'Earlier text'],
      );
      expect(updates.first.postedAt, DateTime.utc(2026, 12, 23, 12, 52));
      expect([for (final u in updates) u.visible], [false, true]);
      final request = sent.single;
      expect(request.method, 'GET');
      expect(request.path, _updatesPath);
      expect(request.auth, 'Bearer synthetic');
      expect(request.query, {
        'select': 'body,posted_at,visible_to_client',
        'case_id': 'eq.case-1',
        'order': 'posted_at.desc.nullslast',
        'limit': '100',
      });
    });

    test('no updates counts only while the case can be read', () async {
      answers[_updatesPath] = json(const <Object>[]);
      answers[_casesPath] = stage('closed');
      expect(await read(), isEmpty);

      // A lawyer who has lost access gets no updates and no error either.
      for (final answer in [json(const <Object>[]), badGateway]) {
        answers[_casesPath] = answer;

        await expectLater(read(), _fails(CaseActionProblem.unconfirmed));
      }
    });

    test('one unreadable update fails the list', () async {
      for (final unreadable in [
        {...saved, 'posted_at': null},
        {...saved, 'posted_at': 'yesterday'},
        {...saved, 'body': null},
      ]) {
        answers[_updatesPath] = json([saved, unreadable]);

        await expectLater(
          read(),
          _fails(CaseActionProblem.unconfirmed),
          reason: '$unreadable',
        );
      }
    });

    test('fails when the updates do not load', () async {
      for (final answer in [badGateway, dropped, refusal(403, '42501')]) {
        answers[_updatesPath] = answer;

        await expectLater(read(), _fails(CaseActionProblem.unconfirmed));
      }
      expect(sent, hasLength(3));
    });

    test('an answer after the account has changed is dropped', () async {
      answers[_updatesPath] = (request) async {
        await signIn(client, 'someone-else');
        await reply(request, 200, [saved]);
      };

      await expectLater(read(), _fails(CaseActionProblem.unconfirmed));
    });
  });

  group('markPaid', () {
    Future<void> pay() => repository.markPaid('owner', 'case-1');
    Future<void> Function(HttpRequest) payment(String status) => json([
      {'payment_status': status},
    ]);

    test('sends the case once and accepts the time it was recorded', () async {
      answers[_paidPath] = json('2026-12-23T12:00:00.123+00:00');

      await pay();

      final request = sent.single;
      expect(request.method, 'POST');
      expect(request.auth, 'Bearer synthetic');
      expect(jsonDecode(request.body), {'p_case_id': 'case-1'});
    });

    test('a refusal is not done while the fee is not paid', () async {
      for (final (status, code) in const [(403, '42501'), (400, '55000')]) {
        answers[_paidPath] = refusal(status, code);
        for (final now in [payment('unpaid'), badGateway]) {
          answers[_casesPath] = now;

          await expectLater(pay(), _fails(CaseActionProblem.notDone));
        }
      }
    });

    test('a refusal because it is already paid is outdated', () async {
      answers[_paidPath] = refusal(400, '55000');
      answers[_casesPath] = payment('paid');

      await expectLater(pay(), _fails(CaseActionProblem.outdated));
    });

    test('no clear answer leaves the payment unconfirmed', () async {
      for (final answer in [badGateway, dropped, json(null), json('soon')]) {
        answers[_paidPath] = answer;

        await expectLater(pay(), _fails(CaseActionProblem.unconfirmed));
      }
      // Sent once each: a payment is never repeated on its own.
      expect(sent, hasLength(4));

      answers[_paidPath] = (request) async {
        await signIn(client, 'someone-else');
        await reply(request, 200, '2026-12-23T12:00:00+00:00');
      };
      await expectLater(pay(), _fails(CaseActionProblem.unconfirmed));
    });

    test('isPaid reads the payment of that case, or cannot tell', () async {
      for (final (status, paid) in const [('paid', true), ('unpaid', false)]) {
        answers[_casesPath] = payment(status);

        expect(await repository.isPaid('owner', 'case-1'), paid);
      }
      expect(sent.first.query, {
        'case_id': 'eq.case-1',
        'select': 'payment_status',
      });
      for (final answer in [
        json(const <Object>[]),
        payment('refunded'),
        badGateway,
      ]) {
        answers[_casesPath] = answer;

        await expectLater(
          repository.isPaid('owner', 'case-1'),
          _fails(CaseActionProblem.unconfirmed),
        );
      }
    });
  });

  test('without a matching session nothing is sent', () async {
    final signedOut = SupabaseCaseProgressRepository(
      await localClient(signedIn: false),
    );
    for (final (repo, lawyerId) in [
      (signedOut, 'owner'),
      (repository, 'someone-else'),
    ]) {
      await expectLater(
        repo.moveToNextStage(lawyerId, 'case-1', CaseStage.filed),
        _fails(CaseActionProblem.notDone),
      );
      await expectLater(
        repo.prepareUpdate(lawyerId, 'case-1', _text),
        _fails(CaseActionProblem.notDone),
      );
      await expectLater(
        repo.postUpdate(lawyerId, _update),
        _fails(CaseActionProblem.notDone),
      );
      await expectLater(
        repo.stageOf(lawyerId, 'case-1'),
        _fails(CaseActionProblem.unconfirmed),
      );
      await expectLater(
        repo.isPosted(lawyerId, _update),
        _fails(CaseActionProblem.unconfirmed),
      );
      await expectLater(
        repo.savedUpdates(lawyerId, 'case-1'),
        _fails(CaseActionProblem.unconfirmed),
      );
      await expectLater(
        repo.markPaid(lawyerId, 'case-1'),
        _fails(CaseActionProblem.notDone),
      );
      await expectLater(
        repo.isPaid(lawyerId, 'case-1'),
        _fails(CaseActionProblem.unconfirmed),
      );
    }

    expect(sent, isEmpty);
  });

  test('the update text is never printed or put in a URL', () async {
    final printed = <String>[];
    final failures = <Object>[];
    answers = {_updatesPath: badGateway, _postPath: badGateway};
    await runZoned(
      () async {
        for (final call in <Future<Object?> Function()>[
          () => repository.prepareUpdate('owner', 'case-1', _text),
          () => repository.postUpdate('owner', _update),
          () => repository.isPosted('owner', _update),
          () {
            answers[_updatesPath] = json([
              {'body': _text, 'posted_at': 'Synthetic date'},
            ]);
            return repository.savedUpdates('owner', 'case-1');
          },
        ]) {
          try {
            await call();
          } catch (error) {
            failures.add(error);
          }
        }
      },
      zoneSpecification: ZoneSpecification(
        print: (_, _, _, line) => printed.add(line),
      ),
    );

    expect(failures, hasLength(4));
    expect(printed, isEmpty);
    for (final text in [
      ...failures.map((error) => '$error'),
      for (final request in sent) ...[request.path, '${request.query}'],
    ]) {
      expect(text, isNot(contains('Synthetic')));
    }
  });
}
