import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:haqsathi/features/admin/data/report_moderation_repository.dart';
import 'package:haqsathi/features/admin/domain/report_moderation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// One request the local server received.
typedef _Sent = ({
  String method,
  String path,
  Map<String, String> query,
  String? auth,
  String body,
});

const _reportsPath = '/rest/v1/reports';
const _lawyersPath = '/rest/v1/rpc/admin_get_lawyer_applications';
const _flaggedPath = '/rest/v1/rpc/admin_get_flagged_lawyers';
const _resolvePath = '/rest/v1/rpc/admin_resolve_report';

const _reason = 'Synthetic decision reason';

/// A reports row in the shape the table returns, with [change] on top.
Map<String, Object?> _row([Map<String, Object?> change = const {}]) => {
  'id': 'report-1',
  'lawyer_id': 'lawyer-1',
  'reason': 'Synthetic fee dispute',
  'details': 'Synthetic details',
  'status': 'open',
  'created_at': '2026-12-20T10:00:00+00:00',
  ...change,
};

final _report = ModerationReport(
  id: 'report-1',
  lawyerName: 'Synthetic Lawyer A',
  reason: 'Synthetic fee dispute',
  status: ReportStatus.open,
  reportedAt: DateTime.utc(2026, 12, 20),
);

Matcher _fails(ReportActionProblem problem) => throwsA(
  isA<ReportActionFailure>().having((f) => f.problem, 'problem', problem),
);

void main() {
  late HttpServer server;
  late SupabaseClient client;
  late SupabaseReportModerationRepository repository;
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
    if (body != null) {
      request.response.headers.contentType = type ?? ContentType.json;
      request.response.write(type == null ? jsonEncode(body) : body);
    }
    await request.response.close();
  }

  Future<void> Function(HttpRequest) rows(List<Map<String, Object?>> rows) =>
      (request) => reply(request, 200, rows);

  Future<void> Function(HttpRequest) refusal(int status, String code) =>
      (request) => reply(request, status, {
        'code': code,
        'message': 'Synthetic refusal',
        'details': null,
        'hint': null,
      });

  Future<void> badGateway(HttpRequest request) =>
      reply(request, 502, '<html>Bad gateway</html>', type: ContentType.html);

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
    if (signedIn) await signIn(local, 'admin');
    return local;
  }

  setUp(() async {
    server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    addTearDown(() => server.close(force: true));
    sent = [];
    answers = {_flaggedPath: rows(const [])};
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
    repository = SupabaseReportModerationRepository(client);
  });

  group('reports', () {
    test('reads the reports with the reported lawyers\' names', () async {
      answers[_reportsPath] = rows([
        _row(),
        _row({
          'id': 'report-2',
          'lawyer_id': 'lawyer-2',
          'details': null,
          'status': 'action_taken',
        }),
        _row({'id': 'report-3', 'status': 'dismissed'}),
      ]);
      answers[_lawyersPath] = rows([
        {
          'lawyer_user_id': 'lawyer-2',
          'display_name': 'Synthetic Lawyer B',
          'status': 'suspended',
        },
        {
          'lawyer_user_id': 'lawyer-1',
          'display_name': 'Synthetic Lawyer A',
          'status': 'verified',
        },
      ]);

      final reports = await repository.reports('admin');

      expect(
        [for (final r in reports) (r.id, r.lawyerName, r.lawyerSuspended)],
        [
          ('report-1', 'Synthetic Lawyer A', false),
          ('report-2', 'Synthetic Lawyer B', true),
          ('report-3', 'Synthetic Lawyer A', false),
        ],
      );
      expect(
        [for (final r in reports) r.status],
        [ReportStatus.open, ReportStatus.actionTaken, ReportStatus.dismissed],
      );
      expect(reports.first.reason, 'Synthetic fee dispute');
      expect(reports.first.details, 'Synthetic details');
      expect(reports.first.reportedAt, DateTime.utc(2026, 12, 20, 10));
      expect(reports[1].details, isNull);
    });

    test('asks for open reports first and only the columns shown', () async {
      answers[_reportsPath] = rows([_row()]);
      answers[_lawyersPath] = rows([
        {
          'lawyer_user_id': 'lawyer-1',
          'display_name': 'Synthetic Lawyer A',
          'status': 'verified',
        },
      ]);

      await repository.reports('admin');

      final [reports, ...others] = sent;
      final lawyers = others.singleWhere((one) => one.path == _lawyersPath);
      expect(others.map((one) => one.path), contains(_flaggedPath));
      expect(reports.method, 'GET');
      expect(reports.path, _reportsPath);
      expect(reports.auth, 'Bearer synthetic');
      expect(
        reports.query['select'],
        'id,lawyer_id,reason,details,status,created_at',
      );
      expect(
        reports.query['order'],
        'status.asc.nullslast,created_at.desc.nullslast',
      );
      // Names come from the admin review function, for the reported lawyers
      // only: a suspended lawyer's public profile is not readable.
      expect(lawyers.method, 'GET');
      expect(lawyers.path, _lawyersPath);
      expect(lawyers.auth, 'Bearer synthetic');
      expect(lawyers.query, {
        'p_status': 'all',
        'lawyer_user_id': 'in.("lawyer-1")',
        'select': 'lawyer_user_id,display_name,status',
      });
    });

    test('with no reports the list is empty and no names are read', () async {
      answers[_reportsPath] = rows([]);

      expect(await repository.reports('admin'), isEmpty);
      expect(sent, hasLength(1));
    });

    test('a lawyer with no name, or not found, has no name', () async {
      answers[_reportsPath] = rows([
        _row(),
        _row({'id': 'report-2', 'lawyer_id': 'lawyer-2'}),
        _row({'id': 'report-3', 'lawyer_id': 'lawyer-3'}),
      ]);
      answers[_lawyersPath] = rows([
        {
          'lawyer_user_id': 'lawyer-1',
          'display_name': null,
          'status': 'verified',
        },
        {
          'lawyer_user_id': 'lawyer-2',
          'display_name': '  ',
          'status': 'verified',
        },
      ]);

      final reports = await repository.reports('admin');

      expect([for (final r in reports) r.lawyerName], [null, null, null]);
      expect(reports.last.lawyerSuspended, isFalse);
    });

    test('one unreadable row fails the whole list', () async {
      answers[_lawyersPath] = rows([]);
      for (final change in <Map<String, Object?>>[
        {'status': 'something_new'},
        {'created_at': 'not a date'},
        {'reason': null},
        {'id': 7},
      ]) {
        answers[_reportsPath] = rows([_row(change)]);

        await expectLater(
          repository.reports('admin'),
          throwsFormatException,
          reason: '$change',
        );
      }
    });

    test('when the names do not load, no report is shown without', () async {
      answers[_reportsPath] = rows([_row()]);
      answers[_lawyersPath] = badGateway;

      await expectLater(repository.reports('admin'), throwsA(anything));
      expect(sent, hasLength(3));
    });

    test('a lawyer reported by three people is marked', () async {
      answers[_reportsPath] = rows([
        _row(),
        _row({'id': 'report-2', 'lawyer_id': 'lawyer-2'}),
      ]);
      answers[_lawyersPath] = rows([]);
      answers[_flaggedPath] = rows([
        {'lawyer_id': 'lawyer-2', 'reporters': 4},
      ]);

      expect(
        [for (final r in await repository.reports('admin')) r.reporters],
        [0, 4],
      );

      answers[_flaggedPath] = badGateway;
      await expectLater(repository.reports('admin'), throwsA(anything));
    });

    test('without a matching session nothing is sent', () async {
      await expectLater(repository.reports('someone-else'), throwsStateError);
      final signedOut = SupabaseReportModerationRepository(
        await localClient(signedIn: false),
      );
      await expectLater(signedOut.reports('admin'), throwsStateError);

      expect(sent, isEmpty);
    });
  });

  group('resolve', () {
    test('sends the report, the decision and the trimmed reason', () async {
      // A function that returns nothing answers 204 with no body.
      answers[_resolvePath] = (request) => reply(request, 204, null);

      for (final decision in ReportDecision.values) {
        await repository.resolve(
          'admin',
          _report,
          decision: decision,
          reason: '  $_reason\n',
        );
      }

      expect([for (final r in sent) r.method], ['POST', 'POST']);
      expect({for (final r in sent) r.path}, {_resolvePath});
      expect({for (final r in sent) r.auth}, {'Bearer synthetic'});
      expect(
        [for (final r in sent) jsonDecode(r.body)],
        [
          {
            'p_report_id': 'report-1',
            'p_decision': 'dismiss',
            'p_resolution_reason': _reason,
          },
          {
            'p_report_id': 'report-1',
            'p_decision': 'suspend',
            'p_resolution_reason': _reason,
          },
        ],
      );
    });

    Future<void> dismiss() => repository.resolve(
      'admin',
      _report,
      decision: ReportDecision.dismiss,
      reason: _reason,
    );

    test('a refusal is not done, and the report is not read again', () async {
      for (final (status, code) in const [
        (403, '42501'), // not an active admin with current consent
        (400, '22023'), // invalid decision or reason
        (404, 'PGRST202'), // the function is not found
      ]) {
        answers[_resolvePath] = refusal(status, code);

        await expectLater(
          dismiss(),
          _fails(ReportActionProblem.notDone),
          reason: code,
        );
      }
      expect(sent, hasLength(3));
    });

    test('refused for a closed or missing report: already resolved', () async {
      answers[_resolvePath] = refusal(400, '55000');
      for (final state in <List<Map<String, Object?>>>[
        [
          {'status': 'dismissed'},
        ],
        [
          {'status': 'action_taken'},
        ],
        [],
      ]) {
        answers[_reportsPath] = rows(state);

        await expectLater(
          dismiss(),
          _fails(ReportActionProblem.alreadyResolved),
          reason: '$state',
        );
      }
      expect(sent.last.query['id'], 'eq.report-1');
    });

    test('refused while the report is still open: not done', () async {
      // The server raises the same code for a lawyer it cannot suspend.
      answers[_resolvePath] = refusal(400, '55000');
      answers[_reportsPath] = rows([
        {'status': 'open'},
      ]);
      await expectLater(dismiss(), _fails(ReportActionProblem.notDone));

      // The refusal stands even when the report cannot be read.
      answers[_reportsPath] = badGateway;
      await expectLater(dismiss(), _fails(ReportActionProblem.notDone));
    });

    test('no clear answer leaves the action unconfirmed', () async {
      for (final (name, answer)
          in <(String, Future<void> Function(HttpRequest))>[
            ('gateway error', badGateway),
            (
              'a page instead of an answer',
              (r) => reply(r, 200, '<html></html>', type: ContentType.html),
            ),
            ('an answer the function never gives', (r) => reply(r, 200, 'ok')),
            (
              'a dropped connection',
              (request) async {
                final socket = await request.response.detachSocket(
                  writeHeaders: false,
                );
                socket.destroy();
              },
            ),
          ]) {
        answers[_resolvePath] = answer;

        await expectLater(
          dismiss(),
          _fails(ReportActionProblem.unconfirmed),
          reason: name,
        );
      }
      // Sent once each: an action is never repeated on its own.
      expect(sent, hasLength(4));
    });

    test('a changed session leaves the action unconfirmed', () async {
      answers[_resolvePath] = (request) async {
        await signIn(client, 'someone-else');
        await reply(request, 204, null);
      };

      await expectLater(dismiss(), _fails(ReportActionProblem.unconfirmed));
    });

    test('without a matching session nothing is sent or done', () async {
      final signedOut = SupabaseReportModerationRepository(
        await localClient(signedIn: false),
      );
      await expectLater(
        signedOut.resolve(
          'admin',
          _report,
          decision: ReportDecision.suspend,
          reason: _reason,
        ),
        _fails(ReportActionProblem.notDone),
      );
      await expectLater(
        repository.resolve(
          'someone-else',
          _report,
          decision: ReportDecision.suspend,
          reason: _reason,
        ),
        _fails(ReportActionProblem.notDone),
      );

      expect(sent, isEmpty);
    });
  });

  group('check', () {
    Future<ReportCheck> check(ReportDecision decision) => repository.check(
      'admin',
      _report,
      decision: decision,
      reason: '  $_reason ',
    );

    Map<String, Object?> closed(
      String status, {
      String by = 'admin',
      String reason = _reason,
    }) => {'status': status, 'reviewed_by': by, 'resolution_reason': reason};

    test('the same decision, reason and admin means done', () async {
      answers[_reportsPath] = rows([closed('dismissed')]);
      expect(await check(ReportDecision.dismiss), ReportCheck.done);

      answers[_reportsPath] = rows([closed('action_taken')]);
      expect(await check(ReportDecision.suspend), ReportCheck.done);

      final request = sent.first;
      expect(request.method, 'GET');
      expect(request.auth, 'Bearer synthetic');
      expect(request.query, {
        'id': 'eq.report-1',
        'select': 'status,reviewed_by,resolution_reason',
      });
    });

    test('an open report was not acted on', () async {
      answers[_reportsPath] = rows([
        {'status': 'open', 'reviewed_by': null, 'resolution_reason': null},
      ]);

      expect(await check(ReportDecision.dismiss), ReportCheck.stillOpen);
    });

    test('any other closed state, or no report, is another action', () async {
      for (final state in <List<Map<String, Object?>>>[
        [closed('action_taken')],
        [closed('dismissed', by: 'another-admin')],
        [closed('dismissed', reason: 'Another reason')],
        [],
      ]) {
        answers[_reportsPath] = rows(state);

        expect(
          await check(ReportDecision.dismiss),
          ReportCheck.resolvedOtherwise,
          reason: '$state',
        );
      }
    });

    test('a report that cannot be read stays unconfirmed', () async {
      answers[_reportsPath] = badGateway;
      await expectLater(
        check(ReportDecision.dismiss),
        _fails(ReportActionProblem.unconfirmed),
      );

      final before = sent.length;
      await expectLater(
        repository.check(
          'someone-else',
          _report,
          decision: ReportDecision.dismiss,
          reason: _reason,
        ),
        _fails(ReportActionProblem.unconfirmed),
      );
      expect(sent, hasLength(before));
    });
  });

  test('report text and reasons are never printed or put in a URL', () async {
    final printed = <String>[];
    final failures = <Object>[];
    await runZoned(
      () async {
        answers[_reportsPath] = rows([_row()]);
        answers[_lawyersPath] = badGateway;
        answers[_resolvePath] = badGateway;
        for (final call in <Future<Object?> Function()>[
          () => repository.reports('admin'),
          () => repository.resolve(
            'admin',
            _report,
            decision: ReportDecision.suspend,
            reason: _reason,
          ),
          () => repository.check(
            'admin',
            _report,
            decision: ReportDecision.suspend,
            reason: _reason,
          ),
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

    expect(failures, hasLength(2));
    expect(printed, isEmpty);
    for (final text in [
      ...failures.map((error) => '$error'),
      for (final request in sent) ...[request.path, '${request.query}'],
    ]) {
      expect(text, isNot(contains('Synthetic')));
    }
  });
}
