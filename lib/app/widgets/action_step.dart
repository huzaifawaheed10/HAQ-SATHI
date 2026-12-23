/// Where an action stands that counts only once the server has confirmed it.
/// The report and case actions share these steps; each screen has its own
/// words for them.
enum ActionStep {
  /// Nothing has been sent.
  ready,
  sending,

  /// Refused, or not sent. Nothing changed; it can be tried again.
  notDone,

  /// Sent without an answer. What the server holds has to be checked first.
  unconfirmed,
  checking,

  /// The check had no answer either.
  checkFailed,

  /// The check found that nothing changed, so it can be tried again.
  checkedNotDone,

  /// Something else changed the record first. There is nothing left to do.
  overtaken;

  bool get isWaiting => this == sending || this == checking;
  bool get mustCheck => this == unconfirmed || this == checkFailed;

  /// Whether the action can be prepared and sent.
  bool get isOpen => !isWaiting && !mustCheck && this != overtaken;
}
