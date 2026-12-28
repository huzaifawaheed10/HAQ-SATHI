/// Whether the other person of an accepted request or a case can be reached
/// in the app.
enum ContactState {
  active,

  /// The account was suspended or deleted. The server does not say which.
  gone,

  /// As [gone], and the accepted request between the two can be ended.
  goneCanEnd;

  bool get isGone => this != active;
}
