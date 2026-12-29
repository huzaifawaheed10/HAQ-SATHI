import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:haqsathi/features/cases/data/lawyer_case_repository.dart';
import 'package:haqsathi/features/cases/domain/lawyer_case_draft.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// One request the local server received.
typedef _Sent = ({String method, String path, String? auth, String body});

/// Synthetic case details, as the New Case form passes them.
NewCaseDraft _draft({
  CasePayment payment = CasePayment.unpaid,
  int feePaisa = 1500000,
  int? reminderMinutes = caseReminderOneDayBefore,
  String notes = 'Synthetic note',
  String? requestId,
  bool share = false,
}) => NewCaseDraft(
  title: 'State vs Khan',
  clientName: 'Hamza Tariq',
  caseType: CaseType.criminal,
  court: 'Peshawar District Court',
  hearingAt: DateTime(2027, 1, 15, 10),
  reminderMinutes: reminderMinutes,
  feePaisa: feePaisa,
  payment: payment,
  notes: notes,
  requestId: requestId,
  share: share,
);

/// A get_my_cases row for [draft], in the shape the function returns, with
/// [change] applied on top.
Map<String, Object?> _row(
  NewCaseDraft draft, [
  Map<String, Object?> change = const {},
]) => {
  'case_id': 'case-1',
  'title': draft.title,
  'court': draft.court,
  'case_type': draft.caseType.name,
  'stage': 'filed',
  'progress_percent': 0,
  // PostgreSQL writes timestamptz with an offset, not Z.
  'hearing_at': draft.hearingAt.toUtc().toIso8601String().replaceFirst(
    '.000Z',
    '+00:00',
  ),
  'client_name': draft.clientName,
  'private_notes': draft.notes.isEmpty ? null : draft.notes,
  'reminder_minutes': draft.reminderMinutes,
  'fee_amount_paisa': draft.feePaisa,
  'payment_status': draft.payment.name,
  'paid_at': null,
  'created_at': '2026-12-23T10:00:00+00:00',
  ...change,
};

Matcher _fails(CaseSaveProblem problem) => throwsA(
  isA<CaseSaveFailure>().having((f) => f.problem, 'problem', problem),
);

void main() {
  late HttpServer server;
  late SupabaseClient client;
  late SupabaseLawyerCaseRepository repository;
  late List<_Sent> sent;

  /// How the server answers; each test sets its own.
  late Future<void> Function(HttpRequest request) answer;

  Future<void> reply(
    HttpRequest request,
    int status,
    String body, {
    ContentType? type,
  }) async {
    request.response.statusCode = status;
    request.response.headers.contentType = type ?? ContentType.json;
    request.response.write(body);
    await request.response.close();
  }

  /// A client on the local server, signed in as 'owner' when [signedIn].
  Future<SupabaseClient> localClient({bool signedIn = true}) async {
    final local = SupabaseClient(
      'http://127.0.0.1:${server.port}',
      'synthetic',
      authOptions: const AuthClientOptions(autoRefreshToken: false),
    );
    addTearDown(local.dispose);
    if (signedIn) {
      await local.auth.recoverSession(
        jsonEncode({
          'access_token': 'synthetic',
          'token_type': 'bearer',
          'user': {'id': 'owner'},
        }),
      );
    }
    return local;
  }

  setUp(() async {
    server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    addTearDown(() => server.close(force: true));
    sent = [];
    answer = (request) => reply(request, 200, '"case-1"');
    server.listen((request) async {
      sent.add((
        method: request.method,
        path: request.uri.path,
        auth: request.headers.value(HttpHeaders.authorizationHeader),
        body: await utf8.decoder.bind(request).join(),
      ));
      await answer(request);
    });
    client = await localClient();
    repository = SupabaseLawyerCaseRepository(client);
  });

  group('create', () {
    test('sends the form details to create_case as a private case', () async {
      final draft = _draft();

      expect(await repository.create('owner', draft), 'case-1');

      final request = sent.single;
      expect(request.method, 'POST');
      expect(request.path, '/rest/v1/rpc/create_case');
      expect(request.auth, 'Bearer synthetic');
      final body = jsonDecode(request.body) as Map<String, dynamic>;
      final hearing = body.remove('p_hearing_at') as String;
      expect(body, {
        'p_accepted_request_id': null,
        'p_title': 'State vs Khan',
        'p_client_name': 'Hamza Tariq',
        'p_court': 'Peshawar District Court',
        'p_case_type': 'criminal',
        'p_reminder_minutes': 1440,
        'p_private_notes': 'Synthetic note',
        'p_fee_amount_paisa': 1500000,
        'p_payment_status': 'unpaid',
        'p_share_with_client': false,
      });
      // The hearing is sent in UTC, at the moment the lawyer picked.
      expect(hearing, endsWith('Z'));
      expect(DateTime.parse(hearing).isAtSameMomentAs(draft.hearingAt), isTrue);
    });

    test('a shared case names its request', () async {
      await repository.create('owner', _draft(requestId: 'r1', share: true));

      final body = jsonDecode(sent.single.body) as Map<String, dynamic>;
      expect(body['p_accepted_request_id'], 'r1');
      expect(body['p_share_with_client'], true);
    });

    test(
      'a free case with no reminder or notes sends zero, free and nulls',
      () async {
        await repository.create(
          'owner',
          _draft(
            payment: CasePayment.free,
            feePaisa: 0,
            reminderMinutes: null,
            notes: '',
          ),
        );

        final body = jsonDecode(sent.single.body) as Map<String, dynamic>;
        expect(body['p_fee_amount_paisa'], 0);
        expect(body['p_payment_status'], 'free');
        expect(body, containsPair('p_reminder_minutes', null));
        expect(body, containsPair('p_private_notes', null));
      },
    );

    test('a refusal from the database or PostgREST is not saved', () async {
      // The codes create_case raises, and one from PostgREST itself.
      for (final (status, code) in const [
        (400, '22023'), // invalid case details
        (403, '42501'), // not a verified active lawyer
        (401, '28000'), // not signed in
        (404, 'PGRST202'), // the function is not found
      ]) {
        answer = (request) => reply(
          request,
          status,
          jsonEncode({
            'code': code,
            'message': 'Synthetic refusal',
            'details': null,
            'hint': null,
          }),
        );

        await expectLater(
          repository.create('owner', _draft()),
          _fails(CaseSaveProblem.notSaved),
          reason: code,
        );
      }
      expect(sent, hasLength(4));
    });

    test('a refusal across a block says so', () async {
      answer = (request) => reply(
        request,
        400,
        jsonEncode({'code': 'PT403', 'message': 'Synthetic'}),
      );
      await expectLater(
        repository.create('owner', _draft()),
        _fails(CaseSaveProblem.blocked),
      );
    });

    test('a gateway error leaves the save unconfirmed', () async {
      answer = (request) => reply(
        request,
        502,
        '<html>Bad gateway</html>',
        type: ContentType.html,
      );

      await expectLater(
        repository.create('owner', _draft()),
        _fails(CaseSaveProblem.unconfirmed),
      );
    });

    test('a dropped connection leaves the save unconfirmed', () async {
      answer = (request) async {
        final socket = await request.response.detachSocket(writeHeaders: false);
        socket.destroy();
      };

      await expectLater(
        repository.create('owner', _draft()),
        _fails(CaseSaveProblem.unconfirmed),
      );
      expect(sent, hasLength(1));
    });

    test(
      'an answer that is not a case id leaves the save unconfirmed',
      () async {
        for (final body in const ['null', '""', '{"case_id":"case-1"}', '{']) {
          answer = (request) => reply(request, 200, body);

          await expectLater(
            repository.create('owner', _draft()),
            _fails(CaseSaveProblem.unconfirmed),
            reason: body,
          );
        }
      },
    );

    test('without a matching session nothing is sent or saved', () async {
      await expectLater(
        repository.create('someone-else', _draft()),
        _fails(CaseSaveProblem.notSaved),
      );
      final signedOut = SupabaseLawyerCaseRepository(
        await localClient(signedIn: false),
      );
      await expectLater(
        signedOut.create('owner', _draft()),
        _fails(CaseSaveProblem.notSaved),
      );

      expect(sent, isEmpty);
    });
  });

  group('findSaved', () {
    test('finds a case with exactly the same details', () async {
      final draft = _draft();
      answer = (request) => reply(
        request,
        200,
        jsonEncode([
          _row(draft, {'case_id': 'case-0', 'title': 'Another case'}),
          _row(draft),
        ]),
      );

      expect(await repository.findSaved('owner', draft), 'case-1');

      final request = sent.single;
      expect(request.method, 'GET');
      expect(request.path, '/rest/v1/rpc/get_my_cases');
      expect(request.auth, 'Bearer synthetic');
    });

    test('a free case with no reminder or notes matches its nulls', () async {
      final draft = _draft(
        payment: CasePayment.free,
        feePaisa: 0,
        reminderMinutes: null,
        notes: '',
      );
      answer = (request) => reply(request, 200, jsonEncode([_row(draft)]));

      expect(await repository.findSaved('owner', draft), 'case-1');
    });

    test('a case that differs in any detail is not the same case', () async {
      final draft = _draft();
      final hourLater = draft.hearingAt.add(const Duration(hours: 1));
      for (final change in <Map<String, Object?>>[
        {'title': 'State vs Khan (2)'},
        {'client_name': 'Another Client'},
        {'court': 'Another Court'},
        {'case_type': 'civil'},
        {'hearing_at': hourLater.toUtc().toIso8601String()},
        {'reminder_minutes': null},
        {'fee_amount_paisa': 1500001},
        {'payment_status': 'free'},
        {'private_notes': null},
      ]) {
        answer = (request) =>
            reply(request, 200, jsonEncode([_row(draft, change)]));

        expect(
          await repository.findSaved('owner', draft),
          isNull,
          reason: '$change',
        );
      }
    });

    test('no cases means not saved', () async {
      answer = (request) => reply(request, 200, '[]');

      expect(await repository.findSaved('owner', _draft()), isNull);
    });

    test('when the list does not load it cannot tell', () async {
      answer = (request) => reply(
        request,
        502,
        '<html>Bad gateway</html>',
        type: ContentType.html,
      );
      await expectLater(
        repository.findSaved('owner', _draft()),
        _fails(CaseSaveProblem.unconfirmed),
      );

      answer = (request) async {
        final socket = await request.response.detachSocket(writeHeaders: false);
        socket.destroy();
      };
      await expectLater(
        repository.findSaved('owner', _draft()),
        _fails(CaseSaveProblem.unconfirmed),
      );
    });

    test(
      'without a matching session it cannot tell and sends nothing',
      () async {
        await expectLater(
          repository.findSaved('someone-else', _draft()),
          _fails(CaseSaveProblem.unconfirmed),
        );

        expect(sent, isEmpty);
      },
    );
  });
}
