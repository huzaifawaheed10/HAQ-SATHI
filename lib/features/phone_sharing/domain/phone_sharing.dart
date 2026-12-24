/// Phone sharing on one consultation request, as the signed-in participant
/// may see it.
final class PhoneSharing {
  const PhoneSharing({
    required this.canShare,
    required this.hasPhone,
    required this.sharesPhone,
    this.otherPhone,
    this.canEnd = false,
  });

  /// The request is accepted and has not ended, and both accounts are active.
  final bool canShare;

  /// The signed-in person has saved a number that could be shared.
  final bool hasPhone;

  /// The signed-in person shares their own number on this request.
  final bool sharesPhone;

  /// The other person's number, only while that person shares it. It is kept
  /// in memory only, and never logged.
  final String? otherPhone;

  /// The signed-in person can end the request: it is accepted and has no case.
  final bool canEnd;
}

abstract interface class PhoneSharingRepository {
  /// Null when the server cannot share phone numbers yet.
  Future<PhoneSharing?> load(String userId, String requestId);

  /// Switches the user's own number on or off for this request. After an error
  /// the result is unknown: [load] tells what the server holds.
  Future<void> setSharing(
    String userId,
    String requestId, {
    required bool share,
  });

  /// Ends an accepted request that has no case, and with it phone sharing.
  /// After an error the result is unknown, as with [setSharing].
  Future<void> end(String userId, String requestId);
}
