import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:haqsathi/features/admin/data/supabase_admin_content_repository.dart';
import 'package:haqsathi/features/admin/data/supabase_admin_review_repository.dart';
import 'package:haqsathi/features/admin/domain/admin_content.dart';
import 'package:haqsathi/features/emergency/domain/helpline.dart';
import 'package:haqsathi/features/rights/domain/article_review.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

const _line = Helpline(
  id: 'h1',
  nameEn: 'Synthetic line',
  nameUr: 'مصنوعی لائن',
  phone: '1099',
  area: 'Pakistan',
  source: 'https://example.org/line',
);

Matcher _fails(ContentProblem problem) =>
    throwsA(isA<ContentFailure>().having((f) => f.problem, 'problem', problem));

/// What the administrator sends about helplines, reviews and applications.
void main() {
  late SupabaseClient client;
  late SupabaseAdminContentRepository content;
  late (int, Object?) answer;
  final sent = <(String path, Object? body)>[];

  setUp(() async {
    sent.clear();
    answer = (200, null);
    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    addTearDown(() => server.close(force: true));
    server.listen((request) async {
      final body = await utf8.decoder.bind(request).join();
      sent.add((
        request.uri.toString(),
        body.isEmpty ? null : jsonDecode(body),
      ));
      request.response
        ..statusCode = answer.$1
        ..headers.contentType = ContentType.json
        ..write(jsonEncode(answer.$2));
      await request.response.close();
    });
    client = SupabaseClient(
      'http://127.0.0.1:${server.port}',
      'synthetic',
      authOptions: const AuthClientOptions(autoRefreshToken: false),
    );
    addTearDown(client.dispose);
    await client.auth.recoverSession(
      jsonEncode({
        'access_token': 'synthetic',
        'token_type': 'bearer',
        'user': {'id': 'admin'},
      }),
    );
    content = SupabaseAdminContentRepository(client);
  });

  test('a new helpline goes without an id, a changed one with it', () async {
    await content.saveHelpline('admin', _line, isNew: true);
    await content.saveHelpline('admin', _line, isNew: false);
    await content.removeHelpline('admin', 'h1');

    expect(
      [for (final (path, _) in sent) path],
      [
        '/rest/v1/rpc/admin_save_helpline',
        '/rest/v1/rpc/admin_save_helpline',
        '/rest/v1/rpc/admin_remove_helpline',
      ],
    );
    expect(sent[0].$2, {
      'p_id': null,
      'p_name_en': 'Synthetic line',
      'p_name_ur': 'مصنوعی لائن',
      'p_phone': '1099',
      'p_jurisdiction': 'Pakistan',
      'p_source_url': 'https://example.org/line',
      'p_note_en': null,
      'p_note_ur': null,
    });
    expect((sent[1].$2! as Map)['p_id'], 'h1');
    expect(sent[2].$2, {'p_id': 'h1'});
  });

  test('a review goes with its day and the mark of the text', () async {
    await content.saveReview(
      'admin',
      ArticleReview(
        articleNo: '10A',
        reviewer: 'Synthetic Reviewer',
        reviewedOn: DateTime(2026, 9, 4, 23, 30),
        textHash: 'a' * 64,
      ),
    );
    await content.removeReview('admin', '10A');

    expect(sent[0].$1, '/rest/v1/rpc/admin_save_article_review');
    expect(sent[0].$2, {
      'p_article_no': '10A',
      'p_reviewer_name': 'Synthetic Reviewer',
      'p_reviewed_on': '2026-09-04',
      'p_text_hash': 'a' * 64,
    });
    expect(sent[1].$2, {'p_article_no': '10A'});
  });

  test('a refused value is told apart from every other failure', () async {
    for (final (status, code, problem) in const [
      (400, '22023', ContentProblem.invalid),
      (403, '42501', ContentProblem.notDone),
      (503, 'x', ContentProblem.notDone),
    ]) {
      answer = (status, {'code': code, 'message': 'Synthetic'});
      await expectLater(
        content.removeHelpline('admin', 'h1'),
        _fails(problem),
        reason: code,
      );
    }
  });

  test('without the session of the administrator nothing is sent', () async {
    await expectLater(
      content.removeHelpline('someone-else', 'h1'),
      _fails(ContentProblem.notDone),
    );
    expect(sent, isEmpty);
  });

  group('applications', () {
    Map<String, Object?> row(Map<String, Object?> change) => {
      'lawyer_user_id': 'l1',
      'display_name': 'Synthetic Lawyer',
      'city': 'Peshawar',
      'submitted_license': 'S-1',
      'bar_council': 'Synthetic Council',
      'submitted_at': '2026-12-01T10:00:00Z',
      'status': 'pending',
      'rejection_reason': null,
      'reviewed_at': null,
      'education': 'LLB, Synthetic University, 2012',
      'areas_en': ['Criminal'],
      'areas_ur': ['فوجداری'],
      'courts': ['High Court'],
      'bar_card_path': 'l1/photo.jpg',
      ...change,
    };

    test('a waiting application has its education and photo', () async {
      answer = (200, [row(const {})]);
      final item = (await SupabaseAdminReviewRepository(
        client,
      ).pending('admin')).single;
      expect(sent.single.$1, endsWith('?p_status=pending'));
      expect(item.education, 'LLB, Synthetic University, 2012');
      expect(item.barCardPath, 'l1/photo.jpg');
      expect(item.areas(ur: false), ['Criminal']);
      expect(item.areas(ur: true), ['فوجداری']);
    });

    test('the newest decisions come first, without waiting ones', () async {
      answer = (
        200,
        [
          row(const {}),
          row(const {
            'status': 'rejected',
            'display_name': 'B',
            'rejection_reason': 'Synthetic reason',
            'reviewed_at': '2026-12-02T10:00:00Z',
          }),
          row(const {
            'status': 'verified',
            'display_name': 'C',
            'reviewed_at': '2026-12-03T10:00:00Z',
          }),
          // Approved once, suspended later.
          row(const {
            'status': 'suspended',
            'display_name': 'D',
            'reviewed_at': '2026-11-03T10:00:00Z',
          }),
        ],
      );
      final reviews = SupabaseAdminReviewRepository(client);
      expect(
        [
          for (final decision in await reviews.decisions('admin'))
            (decision.name, decision.approved, decision.reason),
        ],
        [
          ('C', true, null),
          ('B', false, 'Synthetic reason'),
          ('D', true, null),
        ],
      );
      expect(await reviews.decisions('admin', most: 1), hasLength(1));
    });
  });
}
