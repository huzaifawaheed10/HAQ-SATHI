import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/errors/app_exception.dart';
import '../../auth/domain/session.dart';
import '../../rights/data/legal_content_repository.dart';
import '../../rights/domain/legal_content.dart';
import '../domain/admin.dart';

typedef _Json = Map<String, dynamic>;

final class SupabaseAdminRepository implements AdminRepository {
  const SupabaseAdminRepository(this._client);

  final SupabaseClient _client;

  Future<List<_Json>> _rows(String function, [_Json? params]) => guardRemote(
    () async => (await _client.rpc<List<dynamic>>(
      function,
      params: params,
    )).cast<_Json>(),
  );

  Future<void> _call(String function, _Json params) =>
      guardRemote(() => _client.rpc<dynamic>(function, params: params));

  @override
  Future<AdminOverview> overview() => guardRemote(() async {
    final json = await _client.rpc<_Json>('admin_get_overview');
    Map<String, int> counts(String key) => (json[key] as _Json).cast();
    return AdminOverview(
      lawyersByStatus: counts('lawyers_by_status'),
      openReports: json['open_reports'] as int,
      requestsByStatus: counts('requests_by_status'),
      savedQuestions: json['saved_questions'] as int,
      questionsThisWeek: json['saved_questions_last_7_days'] as int,
      lawyersByCity: {
        for (final row
            in (json['verified_lawyers_by_city'] as List<dynamic>)
                .cast<_Json>())
          row['city'] as String? ?? '': row['lawyers'] as int,
      },
      topArticles: {
        for (final row
            in (json['most_matched_articles'] as List<dynamic>).cast<_Json>())
          row['article_no'] as String: row['questions'] as int,
      },
    );
  });

  static ApplicationSummary _summary(_Json row) => ApplicationSummary(
    userId: row['lawyer_user_id'] as String,
    name: row['display_name'] as String? ?? '',
    city: row['city'] as String? ?? '',
    license: row['submitted_license'] as String,
    barCouncil: row['bar_council'] as String,
    status: LawyerStatus.values.byName(row['status'] as String),
    submittedAt: DateTime.parse(row['submitted_at'] as String),
  );

  @override
  Future<List<ApplicationSummary>> applications(LawyerStatus status) async => [
    for (final row in await _rows('admin_get_lawyer_applications', {
      'p_status': status.name,
    }))
      _summary(row),
  ];

  @override
  Future<ApplicationDetail> application(String userId) async {
    final row = await guardRemote(
      () => _client.rpc<_Json>(
        'admin_get_lawyer_application_detail',
        params: {'p_lawyer_user_id': userId},
      ),
    );
    final closures = await _rows('admin_get_prior_closures', {
      'p_lawyer_user_id': userId,
    });
    List<String> list(String key) => (row[key] as List<dynamic>).cast();
    return ApplicationDetail(
      summary: _summary(row),
      experienceYears: row['experience_years'] as int,
      areas: list('practice_areas'),
      courts: list('courts'),
      languages: list('languages'),
      bio: row['bio'] as String?,
      education: row['education'] as String?,
      officeAddress: row['office_address'] as String?,
      caseHighlights: row['case_highlights'] as String?,
      rejectionReason: row['rejection_reason'] as String?,
      suspensionReason: row['suspension_reason'] as String?,
      priorClosures: [
        for (final closure in closures)
          (
            closedAt: DateTime.parse(closure['closed_at'] as String),
            wasSuspended: closure['was_suspended'] as bool,
            reports: closure['undismissed_reports'] as int,
          ),
      ],
    );
  }

  @override
  Future<void> approve(String userId, String license) =>
      _call('review_lawyer_application', {
        'p_lawyer_user_id': userId,
        'p_decision': 'approve',
        'p_verified_license': license,
      });

  @override
  Future<void> reject(String userId, String reason) =>
      _call('review_lawyer_application', {
        'p_lawyer_user_id': userId,
        'p_decision': 'reject',
        'p_rejection_reason': reason,
      });

  @override
  Future<void> suspend(String userId, String reason) => _call(
    'admin_suspend_lawyer',
    {'p_lawyer_user_id': userId, 'p_reason': reason},
  );

  @override
  Future<void> reinstate(String userId, String reason, {required bool list}) =>
      _call('admin_reinstate_lawyer', {
        'p_lawyer_user_id': userId,
        'p_reason': reason,
        'p_list_after_reinstatement': list,
      });

  @override
  Future<List<LawyerReport>> reports(ReportStatus status) async => [
    for (final row in await _rows('admin_get_reports', {
      'p_status': status.wire,
      'p_limit': 100,
    }))
      LawyerReport(
        id: row['report_id'] as String,
        lawyerName: row['lawyer_name'] as String? ?? '',
        reportCount: row['lawyer_undismissed_reports'] as int,
        reason: row['reason'] as String,
        status: ReportStatus.values.firstWhere(
          (status) => status.wire == row['status'],
        ),
        createdAt: DateTime.parse(row['created_at'] as String),
        details: row['details'] as String?,
        resolution: row['resolution_reason'] as String?,
      ),
  ];

  @override
  Future<void> resolveReport(
    String id,
    String reason, {
    required bool suspend,
  }) => _call('admin_resolve_report', {
    'p_report_id': id,
    'p_decision': suspend ? 'suspend' : 'dismiss',
    'p_resolution_reason': reason,
  });

  @override
  Future<List<AuditEvent>> audit() async => [
    for (final row in await _rows('admin_get_audit_events', {'p_limit': 100}))
      (
        action: row['action'] as String,
        targetType: row['target_type'] as String,
        targetId: row['target_id'] as String? ?? '',
        occurredAt: DateTime.parse(row['occurred_at'] as String),
        reason: row['reason'] as String?,
      ),
  ];

  @override
  Future<List<ArticleVersion>> articles() => guardRemote(() async {
    final rows = await _client.from('article_versions').select(articleColumns);
    return [
      for (final row in rows)
        ArticleVersion(
          article: parseArticle(row),
          status: _status(row['status']),
        ),
    ]..sort((a, b) {
      final byNumber = compareArticleNumbers(
        a.article.number,
        b.article.number,
      );
      return byNumber != 0 ? byNumber : b.article.version - a.article.version;
    });
  });

  @override
  Future<void> reviseArticle(
    Article base, {
    required String summaryEn,
    required String summaryUr,
    required List<String> keywordsEn,
    required List<String> keywordsUr,
  }) => _call('admin_revise_article_summary', {
    'p_article_no': base.number,
    'p_base_version': base.version,
    'p_summary_en': summaryEn,
    'p_summary_ur': summaryUr,
    'p_keywords_en': keywordsEn,
    'p_keywords_ur': keywordsUr,
  });

  @override
  Future<void> publishArticle(Article article, String reviewer, DateTime day) =>
      _call('admin_publish_article_version', {
        'p_article_no': article.number,
        'p_version': article.version,
        'p_reviewer_name': reviewer,
        'p_reviewed_on': _day(day),
      });

  @override
  Future<void> withdrawArticle(String number, String reason) => _call(
    'admin_withdraw_article',
    {'p_article_no': number, 'p_reason': reason},
  );

  @override
  Future<List<GuideVersion>> guides() => guardRemote(() async {
    final rows = await _client
        .from('guide_versions')
        .select('version, status, content_en, content_ur, reviewer_name')
        .eq('guide_key', 'arrest')
        .order('version', ascending: false);
    return [
      for (final row in rows)
        GuideVersion(
          version: row['version'] as int,
          status: _status(row['status']),
          english: parseGuideSections(row['content_en']),
          urdu: parseGuideSections(row['content_ur']),
          reviewer: row['reviewer_name'] as String?,
        ),
    ];
  });

  @override
  Future<void> saveGuide(List<GuideSection> english, List<GuideSection> urdu) {
    _Json encode(List<GuideSection> sections) => {
      'sections': [
        for (final section in sections)
          {'title': section.title, 'items': section.items},
      ],
    };
    return _call('admin_save_guide', {
      'p_guide_key': 'arrest',
      'p_content_en': encode(english),
      'p_content_ur': encode(urdu),
    });
  }

  @override
  Future<void> publishGuide(int version, String reviewer, DateTime day) =>
      _call('admin_publish_guide', {
        'p_guide_key': 'arrest',
        'p_version': version,
        'p_reviewer_name': reviewer,
        'p_reviewed_on': _day(day),
      });

  @override
  Future<List<HelplineRecord>> helplines() => guardRemote(() async {
    final rows = await _client.from('helplines').select().order('name_en');
    return [
      for (final row in rows)
        HelplineRecord(
          id: row['id'] as String,
          nameEn: row['name_en'] as String,
          nameUr: row['name_ur'] as String,
          phone: row['phone'] as String,
          jurisdiction: row['jurisdiction'] as String,
          sourceUrl: row['source_url'] as String,
          verified: row['verified_at'] != null,
          active: row['active'] as bool,
        ),
    ];
  });

  @override
  Future<void> saveHelpline(HelplineRecord helpline) =>
      _call('admin_save_helpline', {
        'p_helpline_id': helpline.id,
        'p_name_en': helpline.nameEn,
        'p_name_ur': helpline.nameUr,
        'p_phone': helpline.phone,
        'p_jurisdiction': helpline.jurisdiction,
        'p_source_url': helpline.sourceUrl,
        'p_verified': helpline.verified,
        'p_active': helpline.active,
      });
}

/// Calendar date without a time zone shift.
String _day(DateTime day) =>
    '${day.year}-${'${day.month}'.padLeft(2, '0')}-'
    '${'${day.day}'.padLeft(2, '0')}';

ContentStatus _status(Object? value) =>
    ContentStatus.values.asNameMap()[value] ?? ContentStatus.withdrawn;
