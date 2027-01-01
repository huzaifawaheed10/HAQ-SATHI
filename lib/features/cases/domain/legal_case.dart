enum CaseStage {
  filed(0),
  hearing(20),
  evidence(40),
  arguments(60),
  judgment(80),
  closed(100);

  const CaseStage(this.percent);

  /// Workflow position only. It does not predict an outcome.
  final int percent;

  CaseStage? get next => this == closed ? null : values[index + 1];
}

enum PaymentStatus { unpaid, paid, free }

/// A lawyer's private case record.
final class LegalCase {
  const LegalCase({
    required this.id,
    required this.title,
    required this.court,
    required this.caseType,
    required this.stage,
    required this.clientName,
    required this.feePaisa,
    required this.payment,
    required this.createdAt,
    this.hearingAt,
    this.privateNotes,
    this.reminderMinutes,
    this.sharedWithName,
    this.sharedAt,
    this.shareWithdrawnAt,
  });

  final String id;
  final String title;
  final String court;
  final String caseType;
  final CaseStage stage;
  final String clientName;
  final int feePaisa;
  final PaymentStatus payment;
  final DateTime createdAt;
  final DateTime? hearingAt;
  final String? privateNotes;
  final int? reminderMinutes;
  final String? sharedWithName;
  final DateTime? sharedAt;
  final DateTime? shareWithdrawnAt;

  bool get isShared => sharedAt != null && shareWithdrawnAt == null;

  DateTime? get reminderAt =>
      stage == CaseStage.closed || hearingAt == null || reminderMinutes == null
      ? null
      : hearingAt!.subtract(Duration(minutes: reminderMinutes!));
}

/// What a client sees. It has no fee, note, reminder or client-name field.
final class SharedCase {
  const SharedCase({
    required this.id,
    required this.lawyerName,
    required this.title,
    required this.court,
    required this.stage,
    required this.sharedAt,
    this.hearingAt,
    this.withdrawnAt,
    this.latestUpdate,
  });

  final String id;
  final String lawyerName;
  final String title;
  final String court;
  final CaseStage stage;
  final DateTime sharedAt;
  final DateTime? hearingAt;
  final DateTime? withdrawnAt;
  final String? latestUpdate;
}

final class CaseUpdate {
  const CaseUpdate({
    required this.body,
    required this.visibleToClient,
    required this.postedAt,
  });

  final String body;
  final bool visibleToClient;
  final DateTime postedAt;
}

final class CaseDraft {
  const CaseDraft({
    required this.title,
    required this.clientName,
    required this.court,
    required this.caseType,
    required this.feePaisa,
    this.hearingAt,
    this.reminderMinutes,
    this.privateNotes,
  });

  final String title;
  final String clientName;
  final String court;
  final String caseType;
  final int feePaisa;
  final DateTime? hearingAt;
  final int? reminderMinutes;
  final String? privateNotes;
}

enum SharingKind { phone, legalCase }

final class ActiveSharing {
  const ActiveSharing({
    required this.kind,
    required this.relatedId,
    required this.name,
    required this.since,
  });

  final SharingKind kind;
  final String relatedId;
  final String name;
  final DateTime since;
}

abstract interface class CaseRepository {
  Future<List<LegalCase>> mine();
  Future<List<SharedCase>> sharedWithMe();
  Future<List<CaseUpdate>> updates(String caseId);

  /// [requestId] links an accepted request; [share] is a separate choice.
  Future<void> create(
    CaseDraft draft, {
    required bool free,
    required bool share,
    String? requestId,
  });
  Future<void> update(String caseId, CaseDraft draft);
  Future<void> advance(String caseId, CaseStage next);
  Future<void> postUpdate(String caseId, String body, {required bool visible});
  Future<void> markPaid(String caseId);
  Future<void> withdrawSharing(String caseId);
  Future<List<ActiveSharing>> activeSharing();
}
