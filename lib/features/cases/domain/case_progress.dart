/// The stages of a case, in the server's order. A case only moves to the next
/// one, and never back.
enum CaseStage {
  filed,
  hearing,
  evidence,
  arguments,
  judgment,
  closed;

  /// The stage the server calls [name], or null for one the app does not know.
  static CaseStage? parse(Object? name) => values.asNameMap()[name];

  /// Null once the case is closed.
  CaseStage? get next => this == closed ? null : values[index + 1];

  /// How far the case is, by its stage alone: 0 for filed, 100 for closed. The
  /// same as case_stage_progress on the server, whose figure the client sees.
  int get progressPercent => index * 100 ~/ (values.length - 1);
}

/// Whether the client can follow a case.
enum CaseSharing {
  /// Never shared. A case can only be shared while it is being created.
  private,
  shared,

  /// Sharing was stopped. The client keeps what was shared before.
  stopped,
}

const caseUpdateMaxLength = 4000;

/// Same rule as the server: 1 to 4000 characters after trimming.
bool isValidCaseUpdate(String body) {
  final length = body.trim().runes.length;
  return length >= 1 && length <= caseUpdateMaxLength;
}

/// Why an action on a case did not go through, so the screen can say what to
/// do next.
enum CaseActionProblem {
  /// The server refused it, or it was never sent. Nothing was changed.
  notDone,

  /// Refused because one of the two blocked the other. Nothing was changed.
  blocked,

  /// It was sent but no answer came back, so it may have been done.
  unconfirmed,

  /// The case is no longer at the stage the list showed. Nothing was changed
  /// by this action.
  outdated,
}

final class CaseActionFailure implements Exception {
  const CaseActionFailure(this.problem);
  final CaseActionProblem problem;

  @override
  String toString() => 'CaseActionFailure(${problem.name})';
}

/// An update to a case, ready to send.
final class CaseUpdate {
  const CaseUpdate({
    required this.caseId,
    required this.body,
    required this.earlier,
    this.visible = false,
  });

  final String caseId;
  final String body;

  /// Ids of the newest updates the case had before this one was sent. A check
  /// uses them to tell this update from an older one with the same text.
  final Set<String> earlier;

  /// Whether the client sees it too. Only on a shared case.
  final bool visible;
}

/// An update the server holds.
final class SavedCaseUpdate {
  const SavedCaseUpdate({
    required this.body,
    required this.postedAt,
    this.visible = false,
  });

  final String body;
  final DateTime postedAt;

  /// Whether the client sees it too.
  final bool visible;
}

/// The most updates that are read for the list of a case.
const listedCaseUpdates = 100;

/// What a lawyer can do with a saved case. A stage move on a shared case also
/// reaches its client.
abstract interface class CaseProgressRepository {
  /// Moves the case from [from] to the next stage. Throws [CaseActionFailure].
  Future<void> moveToNextStage(String lawyerId, String caseId, CaseStage from);

  /// The stage the server holds, read after an unconfirmed move. Throws
  /// [CaseActionFailure] when it cannot tell.
  Future<CaseStage> stageOf(String lawyerId, String caseId);

  /// Reads what a later check needs. Nothing is saved yet. Throws
  /// [CaseActionFailure].
  Future<CaseUpdate> prepareUpdate(
    String lawyerId,
    String caseId,
    String body, {
    bool visible = false,
  });

  /// Saves [update]. Throws [CaseActionFailure].
  Future<void> postUpdate(String lawyerId, CaseUpdate update);

  /// Whether [update] was saved, read after an unconfirmed post. Throws
  /// [CaseActionFailure] when it cannot tell.
  Future<bool> isPosted(String lawyerId, CaseUpdate update);

  /// The newest [listedCaseUpdates] updates of the case, newest first. Throws
  /// [CaseActionFailure] when they cannot be read.
  Future<List<SavedCaseUpdate>> savedUpdates(String lawyerId, String caseId);

  /// Records that the unpaid fee of the case was received. It cannot be taken
  /// back. Throws [CaseActionFailure].
  Future<void> markPaid(String lawyerId, String caseId);

  /// Whether the server holds the fee as paid, read after an unconfirmed
  /// [markPaid]. Throws [CaseActionFailure] when it cannot tell.
  Future<bool> isPaid(String lawyerId, String caseId);

  /// Stops sharing the case. The client keeps what was shared before. Throws
  /// [CaseActionFailure].
  Future<void> stopSharing(String lawyerId, String caseId);

  /// Whether the client still follows the case, read after an unconfirmed
  /// [stopSharing]. Throws [CaseActionFailure] when it cannot tell.
  Future<bool> isShared(String lawyerId, String caseId);

  /// Sets the reminder of the hearing, or takes it away with null. Doing it
  /// twice changes nothing more. Throws [CaseActionFailure].
  Future<void> setReminder(String lawyerId, String caseId, int? minutes);
}
