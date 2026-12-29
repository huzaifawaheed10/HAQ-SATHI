import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:haqsathi/features/admin/data/supabase_verified_lawyers_repository.dart';
import 'package:haqsathi/features/account/data/supabase_account_status_repository.dart';
import 'package:haqsathi/features/account/data/suspension_reason_repository.dart';
import 'package:haqsathi/features/account/data/supabase_consent_repository.dart';
import 'package:haqsathi/features/admin/data/report_moderation_repository.dart';
import 'package:haqsathi/features/admin/data/supabase_admin_activity_repository.dart';
import 'package:haqsathi/features/admin/data/supabase_admin_content_repository.dart';
import 'package:haqsathi/features/admin/data/supabase_admin_overview_repository.dart';
import 'package:haqsathi/features/admin/data/supabase_admin_review_repository.dart';
import 'package:haqsathi/features/admin/domain/admin_review.dart';
import 'package:haqsathi/features/admin/domain/report_moderation.dart';
import 'package:haqsathi/features/auth/data/supabase_authentication_repository.dart';
import 'package:haqsathi/features/cases/data/case_progress_repository.dart';
import 'package:haqsathi/features/cases/data/lawyer_case_repository.dart';
import 'package:haqsathi/features/cases/domain/case_progress.dart';
import 'package:haqsathi/features/cases/domain/lawyer_case_draft.dart';
import 'package:haqsathi/features/discovery/data/consultation_repository.dart';
import 'package:haqsathi/features/discovery/data/report_repository.dart';
import 'package:haqsathi/features/discovery/data/request_follow_up_repository.dart';
import 'package:haqsathi/features/discovery/data/supabase_lawyer_directory_repository.dart';
import 'package:haqsathi/features/earnings/data/earnings_repository.dart';
import 'package:haqsathi/features/earnings/domain/earnings.dart';
import 'package:haqsathi/features/lawyer_application/data/supabase_lawyer_application_repository.dart';
import 'package:haqsathi/features/lawyer_application/domain/lawyer_application.dart';
import 'package:haqsathi/features/lawyer_profile/data/lawyer_work_repository.dart';
import 'package:haqsathi/features/lawyer_profile/data/supabase_lawyer_profile_repository.dart';
import 'package:haqsathi/features/lawyer_profile/domain/lawyer_profile.dart';
import 'package:haqsathi/features/notices/data/supabase_notices_repository.dart';
import 'package:haqsathi/features/phone_sharing/data/supabase_phone_sharing_repository.dart';
import 'package:haqsathi/features/profile/data/citizen_history_repository.dart'
    show CitizenHistoryRepository;
import 'package:haqsathi/features/profile/data/supabase_citizen_profile_repository.dart';
import 'package:haqsathi/features/emergency/data/helpline_repository.dart';
import 'package:haqsathi/features/rights/data/article_review_repository.dart';
import 'package:haqsathi/features/rights/data/question_repository.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../support/memory_preferences.dart';

const _user = 'u1';

/// A server that takes a request and never answers it.
final class _Silent implements HttpClient {
  @override
  Future<HttpClientRequest> openUrl(String method, Uri url) async =>
      _SilentRequest();

  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

final class _SilentRequest implements HttpClientRequest {
  final _answer = Completer<HttpClientResponse>();

  @override
  final HttpHeaders headers = _Headers();

  @override
  Future<void> addStream(Stream<List<int>> stream) => stream.drain<void>();

  @override
  Future<HttpClientResponse> close() => _answer.future;

  @override
  void abort([Object? exception, StackTrace? stackTrace]) =>
      _answer.completeError(exception!);

  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

final class _Headers implements HttpHeaders {
  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

final class _SilentServer extends HttpOverrides {
  @override
  HttpClient createHttpClient(SecurityContext? context) => _Silent();
}

final _application = PendingApplication(
  id: 'l1',
  license: 'L-1',
  council: 'Council',
  submittedAt: DateTime.utc(2026),
);
final _report = ModerationReport(
  id: 'p1',
  lawyerName: null,
  reason: 'Other',
  status: ReportStatus.open,
  reportedAt: DateTime.utc(2026),
);
final _newCase = NewCaseDraft(
  title: 'Case',
  clientName: 'Client',
  caseType: CaseType.civil,
  court: 'Court',
  hearingAt: DateTime.utc(2030),
  reminderMinutes: null,
  feePaisa: 0,
  payment: CasePayment.free,
  notes: '',
);
const _update = CaseUpdate(caseId: 'c1', body: 'Update', earlier: {});
const _lawyer = LawyerProfile(
  displayName: null,
  verifiedLicense: 'L-1',
  barCouncil: 'Council',
  available: true,
  acceptsProBono: false,
  experienceYears: 1,
  consultationFeePaisa: 0,
  city: null,
  bio: null,
  officeAddress: null,
  officeHours: null,
  phone: null,
  emergencyPhone: null,
  officePinSharedAt: null,
  languages: [],
  courts: [],
  practiceAreaIds: [],
  practiceAreas: [],
  education: null,
  caseHighlights: null,
);

/// The key of an earlier request, or none.
final class _Attempt extends RequestAttemptStore {
  _Attempt(this.key);
  final String? key;

  @override
  Future<String?> read(String owner, String lawyer) async => key;

  @override
  Future<void> write(String owner, String lawyer, String key) async {}
}

/// Every call the app makes to the server.
final _calls = <String, Future<Object?> Function(SupabaseClient client)>{
  'the account check': (c) =>
      SupabaseAccountStatusRepository(c).getMyAccountStatus(),
  'the consent': (c) => SupabaseConsentRepository(c).accept('v1'),
  'the lawyers': (c) => SupabaseLawyerDirectoryRepository(c).load(_user),
  'a portfolio': (c) =>
      SupabaseLawyerDirectoryRepository(c).loadPortfolio(_user, 'l1'),
  'a request': (c) => ConsultationRepository(
    c,
    attempts: _Attempt(null),
  ).submit(_user, 'l1', 'question', 'x'),
  'the check of an earlier request': (c) => ConsultationRepository(
    c,
    attempts: _Attempt('00000000-0000-4000-8000-000000000001'),
  ).reconcile(_user, 'l1'),
  'a report': (c) => SupabaseReportRepository(c).submit(_user, 'l1', 'x', null),
  'the reports sent before': (c) =>
      SupabaseReportRepository(c).count(_user, 'l1'),
  'whether a report is open': (c) =>
      SupabaseReportRepository(c).hasOpen(_user, 'l1'),
  'the history': (c) => CitizenHistoryRepository(c).load(_user),
  'the notices': (c) => SupabaseNoticesRepository(c).load(_user),
  'marking notices as read': (c) =>
      SupabaseNoticesRepository(c).markRead(_user, ['n1']),
  'the citizen profile': (c) => SupabaseCitizenProfileRepository(c).load(_user),
  'saving the citizen details': (c) =>
      SupabaseCitizenProfileRepository(c)
          .updateDetails(_user, displayName: 'x', city: null),
  'saving the citizen contacts': (c) =>
      SupabaseCitizenProfileRepository(c)
          .updateContacts(_user, phone: null, emergencyPhone: null),
  'the application': (c) => SupabaseLawyerApplicationRepository(c).load(_user),
  'the details for the application': (c) =>
      SupabaseLawyerApplicationRepository(c).applicant(_user),
  'sending the application': (c) =>
      SupabaseLawyerApplicationRepository(c).submit(
        _user,
        ApplicationEntries(
          fullName: 'Name',
          city: 'Peshawar',
          license: 'L-1',
          barCouncil: 'Council',
          practiceAreaId: 1,
          education: 'LLB',
        ),
      ),
  'the lawyer profile': (c) => SupabaseLawyerProfileRepository(c).load(_user),
  'saving the lawyer profile': (c) =>
      SupabaseLawyerProfileRepository(c).updateProfile(
        _user,
        city: null,
        bio: null,
        officeAddress: null,
        officeHours: null,
        experienceYears: 1,
        consultationFeePaisa: 0,
        available: true,
        acceptsProBono: false,
        education: null,
        caseHighlights: null,
      ),
  'saving the languages': (c) => SupabaseLawyerProfileRepository(c)
      .updateRelationships(
        _user,
        original: _lawyer,
        languages: ['ur'],
        courts: [],
        practiceAreaIds: [],
      ),
  'saving the lawyer contacts': (c) =>
      SupabaseLawyerProfileRepository(c)
          .updateContacts(_user, phone: null, emergencyPhone: null),
  'the office pin': (c) =>
      SupabaseLawyerProfileRepository(c).setOfficePin(_user, share: false),
  'the requests': (c) => LawyerWorkRepository(c).load(_user, cases: false),
  'the cases': (c) => LawyerWorkRepository(c).load(_user, cases: true),
  'a decision on a request': (c) =>
      LawyerWorkRepository(c).decide(_user, 'r1', true),
  'a new case': (c) => SupabaseLawyerCaseRepository(c).create(_user, _newCase),
  'the check of a new case': (c) =>
      SupabaseLawyerCaseRepository(c).findSaved(_user, _newCase),
  'the next stage': (c) =>
      SupabaseCaseProgressRepository(c)
          .moveToNextStage(_user, 'c1', CaseStage.filed),
  'the check of a stage': (c) =>
      SupabaseCaseProgressRepository(c).stageOf(_user, 'c1'),
  'preparing an update': (c) =>
      SupabaseCaseProgressRepository(c).prepareUpdate(_user, 'c1', 'Update'),
  'an update': (c) =>
      SupabaseCaseProgressRepository(c).postUpdate(_user, _update),
  'the check of an update': (c) =>
      SupabaseCaseProgressRepository(c).isPosted(_user, _update),
  'the saved updates': (c) =>
      SupabaseCaseProgressRepository(c).savedUpdates(_user, 'c1'),
  'a payment': (c) => SupabaseCaseProgressRepository(c).markPaid(_user, 'c1'),
  'the check of a payment': (c) =>
      SupabaseCaseProgressRepository(c).isPaid(_user, 'c1'),
  'the end of sharing': (c) =>
      SupabaseCaseProgressRepository(c).stopSharing(_user, 'c1'),
  'the check of sharing': (c) =>
      SupabaseCaseProgressRepository(c).isShared(_user, 'c1'),
  'a reminder': (c) =>
      SupabaseCaseProgressRepository(c).setReminder(_user, 'c1', 1440),
  'the suspension reason': (c) =>
      SupabaseSuspensionReasonRepository(c).reason(_user),
  'whether a request is open': (c) =>
      SupabaseRequestFollowUpRepository(c).hasOpenRequest(_user, 'l1'),
  'cancelling a request': (c) =>
      SupabaseRequestFollowUpRepository(c).cancel(_user, 'r1'),
  'the end of a request': (c) =>
      SupabasePhoneSharingRepository(c).end(_user, 'r1'),
  'the searched articles': (c) =>
      SupabaseAdminOverviewRepository(c).searchedArticles(_user),
  'the questions': (c) =>
      SupabaseQuestionRepository(() => c, MemoryPreferences()).load(_user),
  'deleting the questions': (c) =>
      SupabaseQuestionRepository(() => c, MemoryPreferences()).deleteAll(_user),
  'the helplines': (c) =>
      SupabaseHelplineRepository(() => c, MemoryPreferences()).load(),
  'the reviews of the articles': (c) =>
      SupabaseArticleReviewRepository(() => c, MemoryPreferences()).load(),
  'the earnings': (c) =>
      SupabaseEarningsRepository(c).summary(_user, EarningsPeriod.allTime),
  'the admin figures': (c) => SupabaseAdminOverviewRepository(c).counts(_user),
  'the activity log': (c) => SupabaseAdminActivityRepository(c).recent(_user),
  'the applications': (c) => SupabaseAdminReviewRepository(c).pending(_user),
  'the past decisions': (c) =>
      SupabaseAdminReviewRepository(c).decisions(_user),
  'the summary of the log': (c) =>
      SupabaseAdminActivityRepository(c).summary(_user),
  'removing a helpline': (c) =>
      SupabaseAdminContentRepository(c).removeHelpline(_user, 'h1'),
  'a licence decision': (c) =>
      SupabaseAdminReviewRepository(c)
          .decide(_user, _application, approve: true),
  'the reports': (c) => SupabaseReportModerationRepository(c).reports(_user),
  'a report decision': (c) => SupabaseReportModerationRepository(c)
      .resolve(_user, _report, decision: ReportDecision.dismiss, reason: 'x'),
  'the check of a report decision': (c) =>
      SupabaseReportModerationRepository(c)
          .check(_user, _report, decision: ReportDecision.dismiss, reason: 'x'),
  'the verified lawyers': (c) =>
      SupabaseVerifiedLawyersRepository(c).verified(_user),
  'a suspension': (c) =>
      SupabaseVerifiedLawyersRepository(c).suspend(_user, 'l1', reason: 'x'),
  'the phone sharing': (c) =>
      SupabasePhoneSharingRepository(c).load(_user, 'r1'),
  'switching the phone sharing': (c) =>
      SupabasePhoneSharingRepository(c).setSharing(_user, 'r1', share: true),
};

String _session({String token = 'synthetic'}) => jsonEncode({
  'access_token': token,
  'refresh_token': 'synthetic',
  'token_type': 'bearer',
  'user': {'id': _user},
});

/// A token that ran out long ago.
final _oldToken = [
  for (final part in ['{"alg":"HS256"}', '{"exp":1}', 'x'])
    base64Url.encode(utf8.encode(part)).replaceAll('=', ''),
].join('.');

void main() {
  late SupabaseClient client;

  setUp(() {
    final before = HttpOverrides.current;
    HttpOverrides.global = _SilentServer();
    addTearDown(() => HttpOverrides.global = before);
    client = SupabaseClient(
      'http://127.0.0.1:9',
      'synthetic',
      authOptions: const AuthClientOptions(autoRefreshToken: false),
    );
  });
  tearDown(() => client.dispose());

  /// Without an answer, [call] must end after 15 seconds, and not before: an
  /// earlier end would mean that it never reached the connection.
  Future<void> expectTheLimit(
    WidgetTester tester,
    Future<Object?> Function(SupabaseClient client) call,
  ) async {
    Object? problem;
    unawaited(
      call(client).then<void>(
        (_) => problem = 'an answer',
        onError: (Object error) => problem = error,
      ),
    );
    await tester.pump(const Duration(seconds: 14));
    expect(problem, isNull, reason: 'It did not wait for the server.');
    await tester.pump(const Duration(seconds: 1));
    await tester.pump();
    expect(problem, isNotNull, reason: 'It would wait for ever.');
    expect(problem, isNot('an answer'));
  }

  for (final MapEntry(key: name, value: call) in _calls.entries) {
    testWidgets('$name: no answer is a failure after 15 seconds', (
      tester,
    ) async {
      await client.auth.recoverSession(_session());
      await expectTheLimit(tester, call);
    });
  }

  testWidgets('renewing the session: no answer is a failure after 15 seconds', (
    tester,
  ) async {
    await client.auth.setInitialSession(_session(token: _oldToken));
    expect(client.auth.currentSession!.isExpired, isTrue);
    await expectTheLimit(
      tester,
      (client) => SupabaseAuthenticationRepository(client).restoreSession(),
    );
  });
}
