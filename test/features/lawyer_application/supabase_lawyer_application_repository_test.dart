import 'dart:convert';
import 'dart:io';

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
  setUp(() async {
    response = [];
    method = null;
    query = null;
    server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    server.listen((request) async {
      method = request.method;
      query = request.uri.queryParameters;
      path = request.uri.path;
      body = await utf8.decodeStream(request);
      request.response.headers.contentType = ContentType.json;
      request.response.write(jsonEncode(response));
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
  test('the name, licence and council go in one call', () async {
    response = null;
    await repository.submit(
      'test-user',
      fullName: 'عائشہ خان',
      license: 'L-1',
      barCouncil: 'Council',
    );
    expect(path, '/rest/v1/rpc/submit_lawyer_application');
    expect(jsonDecode(body!), {
      'p_full_name': 'عائشہ خان',
      'p_submitted_license': 'L-1',
      'p_bar_council': 'Council',
    });
  });
  test('the saved name is read from the own profile', () async {
    response = [
      {'display_name': 'Synthetic Applicant'},
    ];
    expect(await repository.savedName('test-user'), 'Synthetic Applicant');
    expect(path, '/rest/v1/profiles');
    expect(query, containsPair('user_id', 'eq.test-user'));
    response = [
      {'display_name': null},
    ];
    expect(await repository.savedName('test-user'), isNull);
    for (final wrong in [
      <Object>[],
      [
        {'display_name': 5},
      ],
    ]) {
      response = wrong;
      await expectLater(
        repository.savedName('test-user'),
        throwsFormatException,
      );
    }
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
