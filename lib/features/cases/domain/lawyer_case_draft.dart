enum CaseType { criminal, family, property, labour, civil }

enum CasePayment {
  unpaid,

  /// The server creates the case as unpaid. Then the payment is recorded.
  paid,
  free;

  /// What a new case is created with.
  CasePayment get atFirst => this == paid ? unpaid : this;
}

enum CaseField {
  title,
  clientName,
  caseType,
  court,
  hearingDate,
  hearingTime,
  fee,
  notes,
}

enum CaseFieldError {
  required,
  tooLong,
  pastDate,
  invalidFee,
  feeMustBePositive,
}

const caseTitleMaxLength = 200;
const caseCourtMaxLength = 160;
const caseClientNameMaxLength = 120;
const caseNotesMaxLength = 1000;

/// Reminder presets in minutes before the hearing. Null means no reminder.
const caseReminderOneDayBefore = 1440;

final class NewCaseDraft {
  const NewCaseDraft({
    required this.title,
    required this.clientName,
    required this.caseType,
    required this.court,
    required this.hearingAt,
    required this.reminderMinutes,
    required this.feePaisa,
    required this.payment,
    required this.notes,
    this.requestId,
    this.share = false,
  }) : assert(!share || requestId != null);

  final String title;
  final String clientName;
  final CaseType caseType;
  final String court;
  final DateTime hearingAt;
  final int? reminderMinutes;
  final int feePaisa;
  final CasePayment payment;
  final String notes;

  /// The accepted request this case comes from.
  final String? requestId;

  /// Whether the citizen of that request can follow the case.
  final bool share;
}

/// Parses whole rupees typed by the lawyer. Returns null when the text is not digits.
int? parseFeeRupees(String text) {
  final trimmed = text.trim();
  if (trimmed.isEmpty || !RegExp(r'^\d+$').hasMatch(trimmed)) return null;
  return int.tryParse(trimmed);
}

/// Returns one error per invalid field. Callers translate the codes into copy.
/// The fee of a free case is not checked: it always stores zero.
Map<CaseField, CaseFieldError> validateNewCase({
  required String title,
  required String clientName,
  required CaseType? caseType,
  required String court,
  required DateTime? hearingDate,
  required bool hasHearingTime,
  required DateTime? hearingAt,
  required CasePayment payment,
  required String feeText,
  required String notes,
  required DateTime now,
}) {
  final errors = <CaseField, CaseFieldError>{};
  final titleText = title.trim();
  if (titleText.isEmpty) {
    errors[CaseField.title] = CaseFieldError.required;
  } else if (titleText.runes.length > caseTitleMaxLength) {
    errors[CaseField.title] = CaseFieldError.tooLong;
  }
  final name = clientName.trim();
  if (name.isEmpty) {
    errors[CaseField.clientName] = CaseFieldError.required;
  } else if (name.runes.length > caseClientNameMaxLength) {
    errors[CaseField.clientName] = CaseFieldError.tooLong;
  }
  if (caseType == null) errors[CaseField.caseType] = CaseFieldError.required;
  final courtText = court.trim();
  if (courtText.isEmpty) {
    errors[CaseField.court] = CaseFieldError.required;
  } else if (courtText.runes.length > caseCourtMaxLength) {
    errors[CaseField.court] = CaseFieldError.tooLong;
  }
  if (hearingDate == null) {
    errors[CaseField.hearingDate] = CaseFieldError.required;
  }
  if (!hasHearingTime) {
    errors[CaseField.hearingTime] = CaseFieldError.required;
  }
  if (hearingDate != null && hasHearingTime && hearingAt != null) {
    if (hearingAt.isBefore(now)) {
      errors[CaseField.hearingDate] = CaseFieldError.pastDate;
    }
  }
  if (payment != CasePayment.free) {
    final fee = parseFeeRupees(feeText);
    if (feeText.trim().isEmpty) {
      errors[CaseField.fee] = CaseFieldError.required;
    } else if (fee == null) {
      errors[CaseField.fee] = CaseFieldError.invalidFee;
    } else if (fee <= 0) {
      errors[CaseField.fee] = CaseFieldError.feeMustBePositive;
    }
  }
  if (notes.trim().runes.length > caseNotesMaxLength) {
    errors[CaseField.notes] = CaseFieldError.tooLong;
  }
  return errors;
}

/// Why a new case did not go through, so the form can say what to do next.
enum CaseSaveProblem {
  /// The server refused the case, or it was never sent. Nothing was saved.
  notSaved,

  /// Refused because one of the two blocked the other. Nothing was saved.
  blocked,

  /// The case was sent but no answer came back, so it may have been saved.
  unconfirmed,
}

final class CaseSaveFailure implements Exception {
  const CaseSaveFailure(this.problem);
  final CaseSaveProblem problem;

  @override
  String toString() => 'CaseSaveFailure(${problem.name})';
}

abstract interface class LawyerCaseRepository {
  /// Saves [draft] as a new case for [lawyerId] and gives its id. Throws
  /// [CaseSaveFailure].
  Future<String> create(String lawyerId, NewCaseDraft draft);

  /// The id of a case with exactly these details that is already saved, or
  /// null. The form asks after an unconfirmed save, so saving again cannot create the case
  /// twice. Throws [CaseSaveFailure] when it cannot tell.
  Future<String?> findSaved(String lawyerId, NewCaseDraft draft);
}
