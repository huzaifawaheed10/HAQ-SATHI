import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:haqsathi/features/admin/data/supabase_verified_lawyers_repository.dart';
import 'package:haqsathi/features/admin/data/supabase_suspended_lawyers_repository.dart';
import 'package:haqsathi/features/cases/data/phone_hearing_reminders.dart';
import 'package:haqsathi/features/account/data/supabase_consent_repository.dart';
import 'package:haqsathi/features/account/domain/account_status.dart';
import 'package:haqsathi/features/account/domain/consent_repository.dart';
import 'package:haqsathi/features/admin/data/former_suspensions_repository.dart';
import 'package:haqsathi/features/admin/data/report_moderation_repository.dart';
import 'package:haqsathi/features/admin/data/supabase_admin_activity_repository.dart';
import 'package:haqsathi/features/admin/data/supabase_admin_review_repository.dart';
import 'package:haqsathi/features/admin/domain/admin_activity.dart';
import 'package:haqsathi/features/admin/domain/admin_review.dart';
import 'package:haqsathi/features/admin/domain/report_moderation.dart';
import 'package:haqsathi/features/cases/data/case_progress_repository.dart';
import 'package:haqsathi/features/cases/data/lawyer_case_repository.dart';
import 'package:haqsathi/features/cases/domain/case_fee.dart';
import 'package:haqsathi/features/cases/domain/case_progress.dart';
import 'package:haqsathi/features/cases/domain/lawyer_case_draft.dart';
import 'package:haqsathi/features/discovery/data/consultation_repository.dart';
import 'package:haqsathi/features/discovery/data/report_repository.dart';
import 'package:haqsathi/features/earnings/data/earnings_repository.dart';
import 'package:haqsathi/features/earnings/domain/earnings.dart';
import 'package:haqsathi/features/lawyer_profile/data/lawyer_work_repository.dart';
import 'package:haqsathi/features/phone_sharing/data/supabase_phone_sharing_repository.dart';
import 'package:haqsathi/features/phone_sharing/domain/phone_sharing.dart';
import 'package:haqsathi/features/profile/data/citizen_history_repository.dart'
    hide CaseUpdate;
import 'package:haqsathi/features/profile/data/citizen_history_repository.dart'
    as history
    show CaseUpdate;

import 'fake_hearing_reminders.dart';
import 'nobody_suspended.dart';
import 'nobody_verified.dart';
import 'profile_fakes.dart';

final class FakeRequest {
  FakeRequest(this.purpose, this.text);
  final String purpose;
  final String text;
  String status = 'sent';

  /// Who shares their own phone number on it.
  final sharing = <AccountRole>{};
}

final class FakeCase {
  FakeCase(this.draft);
  final NewCaseDraft draft;
  CaseStage stage = CaseStage.filed;
  bool paid = false;
  late CaseSharing sharing = draft.share
      ? CaseSharing.shared
      : CaseSharing.private;
  final updates = <SavedCaseUpdate>[];
}

/// Keeps what one screen saves and gives it to the next, so that a test can
/// follow a whole journey. It stands for the database; nothing is sent.
final class FakeServer {
  /// The app that is running. Set it once the app runs, for the steps that
  /// depend on who is signed in: the consent and phone sharing.
  late FakeCitizenSession session;

  /// The position in each list is the id.
  final requests = <FakeRequest>[];
  final cases = <FakeCase>[];
  final applications = <PendingApplication>[];
  final reports = <ModerationReport>[];
  final audit = <AuditEvent>[];

  late final overrides = <Override>[
    consentRepositoryProvider.overrideWithValue(_Consent(this)),
    consultationRepositoryProvider.overrideWithValue(_Consultations(this)),
    reportRepositoryProvider.overrideWithValue(_Reports(this)),
    reportAttemptStoreProvider.overrideWithValue(_ReportAttempts()),
    citizenHistoryRepositoryProvider.overrideWithValue(_History(this)),
    lawyerWorkRepositoryProvider.overrideWithValue(_Work(this)),
    lawyerCaseRepositoryProvider.overrideWithValue(_NewCases(this)),
    caseProgressRepositoryProvider.overrideWithValue(_Progress(this)),
    earningsRepositoryProvider.overrideWithValue(_Earnings(this)),
    adminReviewRepositoryProvider.overrideWithValue(_Review(this)),
    suspendedLawyersRepositoryProvider.overrideWithValue(NobodySuspended()),
    formerSuspensionsRepositoryProvider.overrideWithValue(
      NobodySuspendedBefore(),
    ),
    verifiedLawyersRepositoryProvider.overrideWithValue(NobodyVerified()),
    hearingRemindersProvider.overrideWithValue(FakeHearingReminders()),
    adminActivityRepositoryProvider.overrideWithValue(_Activity(this)),
    reportModerationRepositoryProvider.overrideWithValue(_Moderation(this)),
    phoneSharingRepositoryProvider.overrideWithValue(_PhoneSharing(this)),
  ];

  void _log(String action, String target, String? reason) => audit.insert(
    0,
    AuditEvent(
      id: 'e${audit.length}',
      action: action,
      targetType: target,
      occurredAt: DateTime.now(),
      reason: reason,
    ),
  );
}

/// The base of each repository: what a journey does not use stays an error.
abstract class _Part {
  _Part(this.server);
  final FakeServer server;

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnimplementedError('${invocation.memberName}');
}

final class _Consent extends _Part implements ConsentRepository {
  _Consent(super.server);

  @override
  Future<void> accept(String version) async {
    final account = server.session.status;
    server.session.status = AccountStatus(
      role: account.role,
      isActive: account.isActive,
      lawyerStatus: account.lawyerStatus,
      requiredConsentVersion: version,
      hasCurrentConsent: true,
    );
  }
}

class _Consultations extends _Part implements ConsultationRepository {
  _Consultations(super.server);

  @override
  Future<String?> attempt(String owner, String lawyer) async => null;

  @override
  Future<RequestOutcome> submit(
    String owner,
    String lawyer,
    String purpose,
    String description, {
    List<String> articles = const [],
    bool sharePhone = false,
  }) async {
    server.requests.add(FakeRequest(purpose, description));
    return RequestOutcome.sent;
  }
}

final class _Reports extends _Part implements ReportRepository {
  _Reports(super.server);

  @override
  Future<int> count(String owner, String lawyer) async => server.reports.length;

  @override
  Future<bool> hasOpen(String owner, String lawyer) async =>
      server.reports.any((report) => report.status == ReportStatus.open);

  @override
  Future<void> submit(
    String owner,
    String lawyer,
    String reason,
    String? details,
  ) async => server.reports.add(
    ModerationReport(
      id: '${server.reports.length}',
      lawyerName: 'Adv. Synthetic Mahmood Khan',
      reason: reason,
      details: details,
      status: ReportStatus.open,
      reportedAt: DateTime.now(),
    ),
  );
}

class _ReportAttempts extends ReportAttemptStore {
  final _states = <String, String>{};

  @override
  Future<String?> read(String owner, String lawyer) async =>
      _states['$owner/$lawyer'];

  @override
  Future<void> write(String owner, String lawyer, String state) async =>
      _states['$owner/$lawyer'] = state;
}

class _History extends _Part implements CitizenHistoryRepository {
  _History(super.server);

  @override
  Future<CitizenHistory> load(String owner) async => CitizenHistory(
    [
      for (final (id, request) in server.requests.indexed.toList().reversed)
        SentRequest(
          request.text,
          request.status,
          id: '$id',
          purpose: request.purpose,
          sentAt: DateTime.now(),
        ),
    ],
    [
      for (final item in server.cases)
        if (item.sharing != CaseSharing.private)
          SharedCase(
            title: item.draft.title,
            court: item.draft.court,
            stage: item.stage.name,
            progressPercent: 0,
            withdrawn: item.sharing == CaseSharing.stopped,
            updates: [
              for (final update in item.updates)
                if (update.visible)
                  history.CaseUpdate(update.body, postedAt: update.postedAt),
            ],
          ),
    ],
  );
}

class _Work extends _Part implements LawyerWorkRepository {
  _Work(super.server);

  @override
  Future<void> decide(String owner, String requestId, bool accept) async =>
      server.requests[int.parse(requestId)].status = accept
      ? 'accepted'
      : 'declined';

  @override
  Future<List<LawyerWorkItem>> load(
    String owner, {
    required bool cases,
  }) async => cases
      ? [
          for (final (id, item) in server.cases.indexed)
            LawyerWorkItem(
              id: '$id',
              title: item.draft.title,
              status: item.stage.name,
              clientName: item.draft.clientName,
              court: item.draft.court,
              hearingAt: item.draft.hearingAt,
              feePaisa: item.draft.feePaisa,
              feeStatus: item.paid ? FeeStatus.paid : FeeStatus.unpaid,
              sharing: item.sharing,
              reminderMinutes: item.draft.reminderMinutes,
            ),
        ]
      : [
          for (final (id, request) in server.requests.indexed)
            LawyerWorkItem(
              id: '$id',
              title: request.purpose,
              status: request.status,
              body: request.text,
              createdAt: DateTime.now(),
            ),
        ];
}

class _PhoneSharing extends _Part implements PhoneSharingRepository {
  _PhoneSharing(super.server);

  static const _phones = {
    AccountRole.citizen: '+000000321',
    AccountRole.lawyer: '+000000323',
  };

  AccountRole get _me => server.session.status.role;
  AccountRole get _other => _phones.keys.firstWhere((role) => role != _me);

  @override
  Future<PhoneSharing> load(String userId, String requestId) async {
    final request = server.requests[int.parse(requestId)];
    return PhoneSharing(
      canShare: request.status == 'accepted',
      hasPhone: true,
      sharesPhone: request.sharing.contains(_me),
      otherPhone: request.sharing.contains(_other) ? _phones[_other] : null,
      canEnd: request.status == 'accepted',
    );
  }

  @override
  Future<void> end(String userId, String requestId) async {
    server.requests[int.parse(requestId)]
      ..status = 'cancelled'
      ..sharing.clear();
  }

  @override
  Future<void> setSharing(
    String userId,
    String requestId, {
    required bool share,
  }) async {
    final sharing = server.requests[int.parse(requestId)].sharing;
    share ? sharing.add(_me) : sharing.remove(_me);
  }
}

class _NewCases extends _Part implements LawyerCaseRepository {
  _NewCases(super.server);

  @override
  Future<String> create(String lawyerId, NewCaseDraft draft) async {
    server.cases.add(FakeCase(draft));
    return '${server.cases.length - 1}';
  }
}

class _Progress extends _Part implements CaseProgressRepository {
  _Progress(super.server);

  FakeCase _case(String id) => server.cases[int.parse(id)];

  @override
  Future<void> moveToNextStage(
    String lawyerId,
    String caseId,
    CaseStage from,
  ) async => _case(caseId).stage = from.next!;

  @override
  Future<CaseUpdate> prepareUpdate(
    String lawyerId,
    String caseId,
    String body, {
    bool visible = false,
  }) async => CaseUpdate(
    caseId: caseId,
    body: body.trim(),
    earlier: const {},
    visible: visible,
  );

  @override
  Future<void> postUpdate(String lawyerId, CaseUpdate update) async =>
      _case(update.caseId).updates.insert(
        0,
        SavedCaseUpdate(
          body: update.body,
          postedAt: DateTime.now(),
          visible: update.visible,
        ),
      );

  @override
  Future<List<SavedCaseUpdate>> savedUpdates(
    String lawyerId,
    String caseId,
  ) async => _case(caseId).updates;

  @override
  Future<void> markPaid(String lawyerId, String caseId) async =>
      _case(caseId).paid = true;

  @override
  Future<void> stopSharing(String lawyerId, String caseId) async =>
      _case(caseId).sharing = CaseSharing.stopped;
}

class _Earnings extends _Part implements EarningsRepository {
  _Earnings(super.server);

  @override
  Future<EarningsSummary> summary(
    String lawyerId,
    EarningsPeriod period,
  ) async => EarningsSummary(
    entries: [
      for (final (id, item) in server.cases.indexed)
        FeeEntry(
          caseId: '$id',
          title: item.draft.title,
          clientName: item.draft.clientName,
          amountPaisa: item.draft.feePaisa,
          status: item.paid ? FeeStatus.paid : FeeStatus.unpaid,
        ),
    ],
  );
}

final class _Review extends _Part implements AdminReviewRepository {
  _Review(super.server);

  @override
  Future<List<PastDecision>> decisions(String userId, {int most = 5}) async =>
      const [];

  @override
  Future<List<PendingApplication>> pending(String userId) async => [
    ...server.applications,
  ];

  @override
  Future<void> decide(
    String userId,
    PendingApplication application, {
    required bool approve,
    String? reason,
  }) async {
    server
      ..applications.removeWhere((item) => item.id == application.id)
      .._log(
        'lawyer_application_${approve ? 'approve' : 'reject'}',
        'lawyer',
        reason,
      );
  }
}

final class _Activity extends _Part implements AdminActivityRepository {
  _Activity(super.server);

  @override
  Future<List<AuditEvent>> recent(String adminId) async => [...server.audit];

  @override
  Future<LogSummary> summary(String adminId) async =>
      (approvalsToday: 0, rejectionsToday: 0, suspensionsThisWeek: 0);
}

final class _Moderation extends _Part implements ReportModerationRepository {
  _Moderation(super.server);

  @override
  Future<List<ModerationReport>> reports(String adminId) async => [
    ...server.reports,
  ];

  @override
  Future<void> resolve(
    String adminId,
    ModerationReport report, {
    required ReportDecision decision,
    required String reason,
  }) async {
    final index = server.reports.indexWhere((item) => item.id == report.id);
    server
      ..reports[index] = ModerationReport(
        id: report.id,
        lawyerName: report.lawyerName,
        reason: report.reason,
        details: report.details,
        status: decision == ReportDecision.dismiss
            ? ReportStatus.dismissed
            : ReportStatus.actionTaken,
        reportedAt: report.reportedAt,
      )
      .._log('report_dismissed', 'report', reason);
  }
}
